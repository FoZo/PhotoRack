// Package faces implements the optional face feature: an ML service client, the background
// detection job, per-user incremental clustering into people and face crop thumbnails.
package faces

import (
	"encoding/binary"
	"math"
	"sort"
)

// EmbeddingDim is the size of the SFace embedding.
const EmbeddingDim = 128

// Vec is an L2-normalized embedding.
type Vec []float32

// Dot is the cosine similarity of two normalized vectors.
func Dot(a, b Vec) float32 {
	var s float32
	n := len(a)
	if len(b) < n {
		n = len(b)
	}
	for i := 0; i < n; i++ {
		s += a[i] * b[i]
	}
	return s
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

// group is the faces of one person or candidate person.
type group struct {
	vecs []Vec
	unit Vec
}

func newGroup(vecs []Vec) *group {
	c := &centroid{}
	for _, v := range vecs {
		c.add(v)
	}
	return &group{vecs: vecs, unit: c.unit()}
}

// support counts the faces of g at least t similar to v.
func (g *group) support(v Vec, t float32) int {
	n := 0
	for _, w := range g.vecs {
		if Dot(v, w) >= t {
			n++
		}
	}
	return n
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

// accepts reports whether v belongs to g: similar to its average and to enough of its faces.
func (g *group) accepts(v Vec, t float32) bool {
	return len(g.vecs) > 0 && Dot(v, g.unit) >= t && g.support(v, t) >= needed(len(g.vecs))
}

// Cluster performs one incremental pass:
//  1. automatic assignments are checked again: faces that are no longer accessible, too small or
//     uncertain, or not similar enough to the rest of their person lose them;
//  2. unassigned faces join the person they fit best (see group.accepts);
//  3. the remaining faces are grouped and every group of at least MinCluster faces that all
//     resemble each other becomes a new person.
//
// Two faces of the same photo never go to the same person, and a face that fits two people
// almost equally well (AmbiguityMargin) goes to neither.
//
// Manual assignments are never changed. The people are fixed during a pass, so the order of
// the faces does not let a person drift towards faces it should not take.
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
		var manual, all []Vec
		for _, m := range ms {
			all = append(all, m.f.Vec)
			if m.manual {
				manual = append(manual, m.f.Vec)
			}
		}
		var kept []Vec
		for i, m := range ms {
			if m.manual {
				kept = append(kept, m.f.Vec)
				continue
			}
			ref := manual
			if len(ref) == 0 { // the others of the person, without this face
				ref = make([]Vec, 0, len(all)-1)
				ref = append(append(ref, all[:i]...), all[i+1:]...)
			}
			if len(ref) == 0 || newGroup(ref).accepts(m.f.Vec, in.Threshold) {
				kept = append(kept, m.f.Vec)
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
		inPhoto := map[int64]member{}
		for _, m := range ms {
			if m.manual || dropped[m.f.ID] {
				continue
			}
			own := Dot(m.f.Vec, g.unit)
			for qid, q := range persons {
				// A person of a single face is not enough evidence to take faces away from another
				// (moving one face out of a person must not empty it).
				if qid != pid && len(q.vecs) >= 2 && Dot(m.f.Vec, q.unit) > own-AmbiguityMargin && q.accepts(m.f.Vec, in.Threshold) {
					dropped[m.f.ID] = true
					break
				}
			}
		}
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
			if !o.manual && (m.manual || Dot(m.f.Vec, g.unit) > Dot(o.f.Vec, g.unit)) {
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
	sort.Slice(res.DropAuto, func(i, j int) bool { return res.DropAuto[i] < res.DropAuto[j] })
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
			if g := persons[id]; g.accepts(f.Vec, in.Threshold) {
				c.people = append(c.people, id)
				c.sims = append(c.sims, Dot(f.Vec, g.unit))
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

	// Step 3: group the rest. Greedy leader pass, a refinement pass that reassigns every face to
	// its nearest group, then every face must resemble enough of its group's other faces.
	if in.MinCluster < 1 {
		in.MinCluster = 1
	}
	if len(rest) < in.MinCluster {
		return res
	}
	var cents []*centroid
	var units []Vec
	for _, f := range rest {
		bi, bs := -1, in.Threshold
		for i, u := range units {
			if s := Dot(f.Vec, u); s >= bs {
				bi, bs = i, s
			}
		}
		if bi < 0 {
			c := &centroid{}
			c.add(f.Vec)
			cents = append(cents, c)
			units = append(units, c.unit())
		} else {
			cents[bi].add(f.Vec)
			units[bi] = cents[bi].unit()
		}
	}
	groups := make([][]ClusterFace, len(units))
	for _, f := range rest {
		bi, bs := -1, in.Threshold
		for i, u := range units {
			if s := Dot(f.Vec, u); s >= bs {
				bi, bs = i, s
			}
		}
		if bi >= 0 {
			groups[bi] = append(groups[bi], f)
		}
	}
	for _, g := range groups {
		if len(g) < in.MinCluster {
			continue
		}
		// One face per photo: the one closest to the group.
		if hasPhotoTwice(g) {
			var vecs []Vec
			for _, f := range g {
				vecs = append(vecs, f.Vec)
			}
			u := newGroup(vecs).unit
			sort.SliceStable(g, func(i, j int) bool { return Dot(g[i].Vec, u) > Dot(g[j].Vec, u) })
			seen := map[int64]bool{}
			var one []ClusterFace
			for _, f := range g {
				if f.MediaID != 0 && seen[f.MediaID] {
					continue
				}
				seen[f.MediaID] = true
				one = append(one, f)
			}
			sort.Slice(one, func(i, j int) bool { return one[i].ID < one[j].ID })
			g = one
			if len(g) < in.MinCluster {
				continue
			}
		}
		var kept []int64
		for i, f := range g {
			others := make([]Vec, 0, len(g)-1)
			for j, o := range g {
				if j != i {
					others = append(others, o.Vec)
				}
			}
			if newGroup(others).accepts(f.Vec, in.Threshold) {
				kept = append(kept, f.ID)
			}
		}
		if len(kept) >= in.MinCluster {
			res.NewPeople = append(res.NewPeople, kept)
		}
	}
	sort.Slice(res.NewPeople, func(i, j int) bool { return res.NewPeople[i][0] < res.NewPeople[j][0] })
	return res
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
