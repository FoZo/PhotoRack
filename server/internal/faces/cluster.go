// Package faces implements the optional face feature: an ML service client, the background
// detection job, per-user incremental clustering into people and face crop thumbnails.
package faces

import (
	"encoding/binary"
	"math"
	"runtime"
	"sort"
	"sync"
)

// EmbeddingDim is the size of the SFace embedding (see Models for the others).
const EmbeddingDim = 128

// Vec is an L2-normalized embedding.
type Vec []float32

// Dot is the cosine similarity of two normalized vectors.
func Dot(a, b Vec) float32 {
	n := min(len(a), len(b))
	a, b = a[:n], b[:n]
	// Four independent sums: about three times faster than one (this is where clustering spends
	// its time).
	var s0, s1, s2, s3 float32
	i := 0
	for ; i+4 <= n; i += 4 {
		s0 += a[i] * b[i]
		s1 += a[i+1] * b[i+1]
		s2 += a[i+2] * b[i+2]
		s3 += a[i+3] * b[i+3]
	}
	for ; i < n; i++ {
		s0 += a[i] * b[i]
	}
	return (s0 + s1) + (s2 + s3)
}

func normalize(v []float32) Vec {
	var s float64
	for _, x := range v {
		s += float64(x) * float64(x)
	}
	if s == 0 {
		return Vec(v)
	}
	inv := float32(1 / math.Sqrt(s))
	out := make(Vec, len(v))
	for i, x := range v {
		out[i] = x * inv
	}
	return out
}

// EncodeVec serializes floats as little endian float32.
func EncodeVec(v []float32) []byte {
	b := make([]byte, 4*len(v))
	for i, x := range v {
		binary.LittleEndian.PutUint32(b[4*i:], math.Float32bits(x))
	}
	return b
}

// DecodeVec is the inverse of EncodeVec; it returns nil for malformed input.
func DecodeVec(b []byte) Vec {
	if len(b)%4 != 0 || len(b) == 0 {
		return nil
	}
	v := make(Vec, len(b)/4)
	for i := range v {
		v[i] = math.Float32frombits(binary.LittleEndian.Uint32(b[4*i:]))
	}
	return v
}

// AmbiguityMargin: a face that fits two people almost equally well (their similarities differ
// by less than this) is given to neither: brothers and sisters look alike, and leaving a face
// unnamed is better than naming it wrong.
const AmbiguityMargin = 0.05

// ClusterFace is a face the user can access.
type ClusterFace struct {
	ID    int64
	Vec   Vec
	Score float32
	// MediaID is the photo the face is in: two faces of one photo are never the same person.
	// 0 = unknown.
	MediaID int64
	// Px is the size of the face in the original image (square root of its area in pixels);
	// 0 = unknown, treated as large enough.
	Px float32
	// Taken is when the photo was taken (Unix seconds); 0 = unknown.
	Taken int64
}

// Assignment is a face's current per-user assignment.
type Assignment struct {
	PersonID int64 // 0 = none (only meaningful with Manual)
	Manual   bool
}

// ClusterInput is the state before an incremental clustering pass.
type ClusterInput struct {
	Faces      []ClusterFace        // faces on media the user can access
	Assigned   map[int64]Assignment // face id -> assignment (any face, accessible or not)
	Persons    map[int64]struct{}   // ids of the user's existing people
	Threshold  float32              // cosine similarity needed to join a person
	MinCluster int                  // faces needed to create a person automatically
	// MinPx and MinScore: smaller or less certain faces are never grouped automatically, their
	// embeddings are too unreliable; they can still be assigned by hand. 0 = no limit.
	MinPx    float32
	MinScore float32
	// Rebuild groups all faces again instead of keeping the automatic assignments that still
	// fit (after the recognition model changed): see Cluster.
	Rebuild bool
}

// ClusterResult lists the changes to persist.
type ClusterResult struct {
	// Join maps a face id to an existing person (automatic assignment).
	Join map[int64]int64
	// NewPeople holds the face ids of each person to create.
	NewPeople [][]int64
	// DropAuto lists faces whose automatic assignment must be removed: no longer accessible, too
	// small or uncertain, or no longer similar enough to the person.
	DropAuto []int64
}

// A face is compared with how a person looked around the date of its photo, not with the
// person's average over all years: children change fast, and a baby resembles the baby photos
// of an older brother or sister more than that child as they looked in the same year.
const (
	// Nearby is how many of a person's faces, the closest in time, a face is compared with.
	Nearby = 8
	// Gap: when even the closest of them is further away in time than this, the similarity
	// needed rises by GapMargin. Across a long gap there is nothing to compare with that shows
	// the person at the same age, and that is where a brother or sister can take their place.
	Gap       = 18 * 30 * 24 * 3600
	GapMargin = 0.05
	// prefilter: a face less similar than threshold-prefilter to a person's overall average is
	// not compared any further (it cannot pass; this only saves time).
	prefilter = 0.25
)

type centroid struct {
	sum Vec
	n   int
}

func (c *centroid) add(v Vec) {
	if c.sum == nil {
		c.sum = make(Vec, len(v))
	}
	for i, x := range v {
		c.sum[i] += x
	}
	c.n++
}

func (c *centroid) unit() Vec { return normalize(c.sum) }

func average(vecs []Vec) Vec {
	c := &centroid{}
	for _, v := range vecs {
		c.add(v)
	}
	return c.unit()
}

// group is the faces of one person or candidate person.
type group struct {
	dated   []ClusterFace // ordered by date
	undated []ClusterFace
	sum     centroid
	unit    Vec // average of all faces
}

func newGroup(fs []ClusterFace) *group {
	g := &group{}
	for _, f := range fs {
		if f.Taken > 0 {
			g.dated = append(g.dated, f)
		} else {
			g.undated = append(g.undated, f)
		}
		g.sum.add(f.Vec)
	}
	sort.SliceStable(g.dated, func(i, j int) bool { return g.dated[i].Taken < g.dated[j].Taken })
	g.unit = g.sum.unit()
	return g
}

func (g *group) size() int { return len(g.dated) + len(g.undated) }

// add appends a face; faces must be added in date order (undated ones at any time).
func (g *group) add(f ClusterFace) {
	if f.Taken > 0 {
		g.dated = append(g.dated, f)
	} else {
		g.undated = append(g.undated, f)
	}
	g.sum.add(f.Vec)
	g.unit = g.sum.unit()
}

// near returns the faces of g that a face taken at t is compared with (never the face skip
// itself): the Nearby closest in time, or all of them when t or every date is unknown; gap
// reports that even the closest is more than Gap away.
func (g *group) near(t, skip int64) (refs []Vec, gap bool) {
	if t <= 0 || len(g.dated) == 0 {
		for _, f := range g.dated {
			if f.ID != skip {
				refs = append(refs, f.Vec)
			}
		}
		for _, f := range g.undated {
			if f.ID != skip {
				refs = append(refs, f.Vec)
			}
		}
		return refs, false
	}
	hi := sort.Search(len(g.dated), func(i int) bool { return g.dated[i].Taken >= t })
	lo := hi - 1
	closest := int64(-1)
	for len(refs) < Nearby && (lo >= 0 || hi < len(g.dated)) {
		var f ClusterFace
		if hi >= len(g.dated) || (lo >= 0 && t-g.dated[lo].Taken <= g.dated[hi].Taken-t) {
			f = g.dated[lo]
			lo--
		} else {
			f = g.dated[hi]
			hi++
		}
		if f.ID == skip {
			continue
		}
		if closest < 0 {
			closest = abs(f.Taken - t)
		}
		refs = append(refs, f.Vec)
	}
	for _, f := range g.undated {
		if len(refs) >= Nearby {
			break
		}
		if f.ID != skip {
			refs = append(refs, f.Vec)
		}
	}
	return refs, closest > Gap
}

// match compares v (taken at t) with the faces of g near that date: the similarity to their
// average, and whether v belongs to g: similar enough to that average and to enough of those
// faces (see needed). skip excludes one face of g (the face being checked itself).
func (g *group) match(v Vec, t, skip int64, threshold float32) (sim float32, ok bool) {
	if g.size() == 0 || Dot(v, g.unit) < threshold-prefilter {
		return -1, false
	}
	refs, gap := g.near(t, skip)
	if len(refs) == 0 {
		return -1, false
	}
	if gap {
		threshold += GapMargin
	}
	sim = Dot(v, average(refs))
	if sim < threshold {
		return sim, false
	}
	n := 0
	for _, w := range refs {
		if Dot(v, w) >= threshold {
			n++
		}
	}
	return sim, n >= needed(len(refs))
}

// needed is how many faces of a group of n must agree before another face joins it: comparing
// with the average alone lets a group drift, and faces that share only an accessory (sunglasses,
// a mask) resemble an average of several people more than they resemble any one of them.
func needed(n int) int {
	if n <= 1 {
		return n
	}
	return min(n, max(2, (n+1)/2), 5) // half of a small person, five of a large one
}

// Cluster performs one incremental pass:
//  1. automatic assignments are checked again: faces that are no longer accessible, too small or
//     uncertain, or not similar enough to the rest of their person lose them;
//  2. unassigned faces join the person they fit best (see group.match);
//  3. the remaining faces are grouped and every group of at least MinCluster faces that all
//     resemble each other becomes a new person.
//
// Faces are compared with the faces of a person from around the same date (see Nearby). Two
// faces of the same photo never go to the same person, and a face that fits two people almost
// equally well (AmbiguityMargin) goes to neither.
//
// Manual assignments are never changed. The people are fixed during a pass, so the order of
// the faces does not let a person drift towards faces it should not take.
//
// With Rebuild every automatic assignment is made again from scratch (after a change of the
// recognition model): the people a user named keep their names, as each new group takes over the
// person most of its faces belonged to.
func Cluster(in ClusterInput) ClusterResult {
	res := ClusterResult{Join: map[int64]int64{}}
	good := func(f ClusterFace) bool {
		return (in.MinPx == 0 || f.Px == 0 || f.Px >= in.MinPx) && (in.MinScore == 0 || f.Score >= in.MinScore)
	}
	accessible := make(map[int64]bool, len(in.Faces))
	type member struct {
		f      ClusterFace
		manual bool
	}
	members := map[int64][]member{}
	before := map[int64]int64{} // Rebuild: face -> the person it was given to automatically
	var pool []ClusterFace
	for _, f := range in.Faces {
		if len(f.Vec) == 0 {
			continue
		}
		accessible[f.ID] = true
		a, ok := in.Assigned[f.ID]
		switch {
		case ok && a.Manual && a.PersonID != 0:
			if _, exists := in.Persons[a.PersonID]; exists {
				members[a.PersonID] = append(members[a.PersonID], member{f, true})
			}
		case ok && a.Manual: // explicitly "no person"
		case ok && a.PersonID != 0:
			if _, exists := in.Persons[a.PersonID]; !exists {
				pool = append(pool, f)
			} else if !good(f) {
				res.DropAuto = append(res.DropAuto, f.ID)
			} else if in.Rebuild {
				before[f.ID] = a.PersonID
				res.DropAuto = append(res.DropAuto, f.ID)
				pool = append(pool, f)
			} else {
				members[a.PersonID] = append(members[a.PersonID], member{f, false})
			}
		default:
			pool = append(pool, f)
		}
	}
	for id, a := range in.Assigned {
		if !a.Manual && a.PersonID != 0 && !accessible[id] {
			res.DropAuto = append(res.DropAuto, id)
		}
	}

	// Step 1: every automatic face must still fit the rest of its person. Manual faces decide
	// when there are any: they are what the user confirmed.
	persons := map[int64]*group{}
	for pid, ms := range members {
		var manual, all []ClusterFace
		for _, m := range ms {
			all = append(all, m.f)
			if m.manual {
				manual = append(manual, m.f)
			}
		}
		ref := newGroup(all)
		if len(manual) > 0 {
			ref = newGroup(manual)
		}
		var kept []ClusterFace
		for _, m := range ms {
			if m.manual {
				kept = append(kept, m.f)
				continue
			}
			if ref.size() == 1 && len(manual) == 0 {
				kept = append(kept, m.f) // the only face of its person
				continue
			}
			if _, ok := ref.match(m.f.Vec, m.f.Taken, m.f.ID, in.Threshold); ok {
				kept = append(kept, m.f)
			} else {
				res.DropAuto = append(res.DropAuto, m.f.ID)
				pool = append(pool, m.f)
			}
		}
		if len(kept) > 0 {
			persons[pid] = newGroup(kept)
		}
	}
	// An automatic face must also be clearly closer to its person than to anybody else, and its
	// person may have only one face in a photo (a confirmed one wins, else the closest).
	dropped := map[int64]bool{}
	for _, id := range res.DropAuto {
		dropped[id] = true
	}
	for pid, ms := range members {
		g := persons[pid]
		if g == nil {
			continue
		}
		own := map[int64]float32{}
		for _, m := range ms {
			if m.manual || dropped[m.f.ID] {
				continue
			}
			own[m.f.ID], _ = g.match(m.f.Vec, m.f.Taken, m.f.ID, in.Threshold)
			for qid, q := range persons {
				// A person of a single face is not enough evidence to take faces away from another
				// (moving one face out of a person must not empty it).
				if qid == pid || q.size() < 2 {
					continue
				}
				if sim, ok := q.match(m.f.Vec, m.f.Taken, 0, in.Threshold); ok && sim > own[m.f.ID]-AmbiguityMargin {
					dropped[m.f.ID] = true
					break
				}
			}
		}
		inPhoto := map[int64]member{}
		for _, m := range ms {
			if m.f.MediaID == 0 || dropped[m.f.ID] {
				continue
			}
			o, ok := inPhoto[m.f.MediaID]
			if !ok {
				inPhoto[m.f.MediaID] = m
				continue
			}
			loser := m
			if !o.manual && (m.manual || own[m.f.ID] > own[o.f.ID]) {
				loser, inPhoto[m.f.MediaID] = o, m
			}
			if !loser.manual {
				dropped[loser.f.ID] = true
			}
		}
	}
	for _, ms := range members {
		for _, m := range ms {
			if dropped[m.f.ID] && !m.manual && !contains(res.DropAuto, m.f.ID) {
				res.DropAuto = append(res.DropAuto, m.f.ID)
				pool = append(pool, m.f)
			}
		}
	}
	// The photos each person already has a face in.
	personIn := map[int64]map[int64]bool{}
	for pid, ms := range members {
		for _, m := range ms {
			if m.f.MediaID != 0 && !dropped[m.f.ID] {
				if personIn[m.f.MediaID] == nil {
					personIn[m.f.MediaID] = map[int64]bool{}
				}
				personIn[m.f.MediaID][pid] = true
			}
		}
	}
	sort.Slice(pool, func(i, j int) bool { return pool[i].ID < pool[j].ID })

	// Step 2: join existing people.
	ids := make([]int64, 0, len(persons))
	for id := range persons {
		ids = append(ids, id)
	}
	sort.Slice(ids, func(i, j int) bool { return ids[i] < ids[j] })
	// The closest matches are placed first, so that of two faces of one photo that fit the same
	// person, the closer one gets it.
	type cand struct {
		f      ClusterFace
		people []int64 // accepting people, closest first
		sims   []float32
	}
	var rest []ClusterFace
	var cands []cand
	for _, f := range pool {
		if !good(f) {
			continue
		}
		c := cand{f: f}
		for _, id := range ids {
			if sim, ok := persons[id].match(f.Vec, f.Taken, 0, in.Threshold); ok {
				c.people = append(c.people, id)
				c.sims = append(c.sims, sim)
			}
		}
		if len(c.people) == 0 {
			rest = append(rest, f)
			continue
		}
		sort.Sort(bySim{c.people, c.sims})
		if len(c.people) > 1 && c.sims[0]-c.sims[1] < AmbiguityMargin {
			continue // looks like two people: left unnamed
		}
		cands = append(cands, c)
	}
	sort.SliceStable(cands, func(i, j int) bool { return cands[i].sims[0] > cands[j].sims[0] })
	for _, c := range cands {
		pid := c.people[0]
		if c.f.MediaID != 0 && personIn[c.f.MediaID][pid] {
			continue // the person is already in this photo
		}
		res.Join[c.f.ID] = pid
		if c.f.MediaID != 0 {
			if personIn[c.f.MediaID] == nil {
				personIn[c.f.MediaID] = map[int64]bool{}
			}
			personIn[c.f.MediaID][pid] = true
		}
	}

	// Step 3: group the rest. One pass in date order: a face joins the group it resembles most
	// as that group looked around the same date (see group.match), so a group follows a child
	// growing up and a younger sibling's baby photos start a group of their own. Then every face
	// must resemble enough of its group's other faces.
	if in.MinCluster < 1 {
		in.MinCluster = 1
	}
	if len(rest) >= in.MinCluster {
		res.NewPeople = newPeople(rest, in.Threshold, in.MinCluster)
	}
	if in.Rebuild {
		inherit(&res, before, in.Persons, persons)
	}
	sort.Slice(res.DropAuto, func(i, j int) bool { return res.DropAuto[i] < res.DropAuto[j] })
	return res
}

func newPeople(rest []ClusterFace, threshold float32, minCluster int) [][]int64 {
	sort.SliceStable(rest, func(i, j int) bool {
		a, b := rest[i], rest[j]
		if (a.Taken > 0) != (b.Taken > 0) {
			return a.Taken > 0 // dated first, so that a group's dates only grow
		}
		if a.Taken != b.Taken {
			return a.Taken < b.Taken
		}
		return a.ID < b.ID
	})
	var groups []*group
	var units []Vec // groups[i].unit
	var faces [][]ClusterFace
	floor := threshold - prefilter
	// The faces are compared with the groups as they were at the start of a batch all at once
	// (candidates); groups that changed or appeared during the batch are compared one by one.
	const batch = 64
	for start := 0; start < len(rest); start += batch {
		part := rest[start:min(start+batch, len(rest))]
		known := len(units)
		cand := candidates(units, part, floor)
		changed := map[int]bool{}
		for j, f := range part {
			bi, bs := -1, float32(-2)
			try := func(i int) {
				if sim, ok := groups[i].matchLeader(f, threshold); ok && sim > bs {
					bi, bs = i, sim
				}
			}
			for _, i := range cand[j] {
				if !changed[i] {
					try(i)
				}
			}
			for i := range changed {
				if Dot(f.Vec, units[i]) >= floor {
					try(i)
				}
			}
			for i := known; i < len(units); i++ {
				if Dot(f.Vec, units[i]) >= floor {
					try(i)
				}
			}
			if bi < 0 {
				g := newGroup([]ClusterFace{f})
				groups, units = append(groups, g), append(units, g.unit)
				faces = append(faces, []ClusterFace{f})
				continue
			}
			groups[bi].add(f)
			units[bi] = groups[bi].unit
			faces[bi] = append(faces[bi], f)
			if bi < known {
				changed[bi] = true
			}
		}
	}
	var out [][]int64
	for _, g := range faces {
		if len(g) < minCluster {
			continue
		}
		// One face per photo: the one closest to the group.
		if hasPhotoTwice(g) {
			u := newGroup(g)
			sort.SliceStable(g, func(i, j int) bool {
				si, _ := u.match(g[i].Vec, g[i].Taken, g[i].ID, threshold)
				sj, _ := u.match(g[j].Vec, g[j].Taken, g[j].ID, threshold)
				return si > sj
			})
			seen := map[int64]bool{}
			var one []ClusterFace
			for _, f := range g {
				if f.MediaID != 0 && seen[f.MediaID] {
					continue
				}
				seen[f.MediaID] = true
				one = append(one, f)
			}
			g = one
			if len(g) < minCluster {
				continue
			}
		}
		all := newGroup(g)
		var kept []int64
		for _, f := range g {
			if _, ok := all.match(f.Vec, f.Taken, f.ID, threshold); ok {
				kept = append(kept, f.ID)
			}
		}
		if len(kept) >= minCluster {
			sort.Slice(kept, func(i, j int) bool { return kept[i] < kept[j] })
			out = append(out, kept)
		}
	}
	sort.Slice(out, func(i, j int) bool { return out[i][0] < out[j][0] })
	return out
}

// candidates returns, for each face, the indexes of the averages at least floor similar to it.
// Most faces left to group are strangers, each a group of its own, so every face is compared with
// thousands of groups: each group is read once for a whole batch of faces, and the groups are
// spread over the CPUs.
func candidates(units []Vec, fs []ClusterFace, floor float32) [][]int {
	n := len(units)
	workers := runtime.GOMAXPROCS(0)
	if n < 256 {
		workers = 1
	}
	parts := make([][][]int, workers)
	chunk := (n + workers - 1) / workers
	var wg sync.WaitGroup
	for k := 0; k < workers; k++ {
		lo, hi := k*chunk, min((k+1)*chunk, n)
		parts[k] = make([][]int, len(fs))
		if lo >= hi {
			continue
		}
		wg.Add(1)
		go func() {
			defer wg.Done()
			for i := lo; i < hi; i++ {
				u := units[i]
				for j, f := range fs {
					if Dot(f.Vec, u) >= floor {
						parts[k][j] = append(parts[k][j], i)
					}
				}
			}
		}()
	}
	wg.Wait()
	out := make([][]int, len(fs))
	for _, p := range parts {
		for j := range fs {
			out[j] = append(out[j], p[j]...)
		}
	}
	return out
}

// matchLeader: during grouping only the similarity to the faces near the date counts (the
// support of single faces is checked once the groups are complete). The caller has already
// compared f with the group's overall average (candidates).
func (g *group) matchLeader(f ClusterFace, threshold float32) (float32, bool) {
	refs, gap := g.near(f.Taken, 0)
	if gap {
		threshold += GapMargin
	}
	sim := Dot(f.Vec, average(refs))
	return sim, sim >= threshold
}

// inherit gives the new groups of a rebuild the people their faces came from: largest group
// first, each to the person most of its faces belonged to (at least half of them), if that person
// still exists and has no confirmed faces (those were matched in step 2). Faces that end up with
// the person they had are left alone.
func inherit(res *ClusterResult, before map[int64]int64, exists map[int64]struct{}, confirmed map[int64]*group) {
	order := make([]int, len(res.NewPeople))
	for i := range order {
		order[i] = i
	}
	sort.SliceStable(order, func(a, b int) bool { return len(res.NewPeople[order[a]]) > len(res.NewPeople[order[b]]) })
	taken := map[int64]bool{}
	var keep [][]int64
	for _, i := range order {
		g := res.NewPeople[i]
		count := map[int64]int{}
		for _, id := range g {
			if pid := before[id]; pid != 0 {
				count[pid]++
			}
		}
		best, bn := int64(0), 0
		for pid, n := range count {
			if _, ok := exists[pid]; !ok || taken[pid] || confirmed[pid] != nil {
				continue
			}
			if n > bn || (n == bn && pid < best) {
				best, bn = pid, n
			}
		}
		if best == 0 || 2*bn < len(g) {
			keep = append(keep, g)
			continue
		}
		taken[best] = true
		for _, id := range g {
			res.Join[id] = best
		}
	}
	sort.Slice(keep, func(i, j int) bool { return keep[i][0] < keep[j][0] })
	res.NewPeople = keep
	// No change for faces that stay where they were.
	var drop []int64
	for _, id := range res.DropAuto {
		if pid, ok := res.Join[id]; ok && pid == before[id] {
			delete(res.Join, id)
			continue
		}
		drop = append(drop, id)
	}
	res.DropAuto = drop
}

func abs(x int64) int64 {
	if x < 0 {
		return -x
	}
	return x
}

func contains(ids []int64, id int64) bool {
	for _, x := range ids {
		if x == id {
			return true
		}
	}
	return false
}

// hasPhotoTwice reports whether two faces of g are in the same photo.
func hasPhotoTwice(g []ClusterFace) bool {
	seen := map[int64]bool{}
	for _, f := range g {
		if f.MediaID == 0 {
			continue
		}
		if seen[f.MediaID] {
			return true
		}
		seen[f.MediaID] = true
	}
	return false
}

// bySim sorts people by similarity, highest first.
type bySim struct {
	ids  []int64
	sims []float32
}

func (b bySim) Len() int           { return len(b.ids) }
func (b bySim) Less(i, j int) bool { return b.sims[i] > b.sims[j] }
func (b bySim) Swap(i, j int) {
	b.ids[i], b.ids[j] = b.ids[j], b.ids[i]
	b.sims[i], b.sims[j] = b.sims[j], b.sims[i]
}
