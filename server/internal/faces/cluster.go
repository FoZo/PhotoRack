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

// ClusterFace is a face the user can access.
type ClusterFace struct {
	ID    int64
	Vec   Vec
	Score float32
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
}

// ClusterResult lists the changes to persist.
type ClusterResult struct {
	// Join maps a face id to an existing person (automatic assignment).
	Join map[int64]int64
	// NewPeople holds the face ids of each person to create.
	NewPeople [][]int64
	// DropAuto lists faces whose automatic assignment must be removed (no longer accessible).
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

// Cluster performs one incremental pass:
//  1. centroids of existing people come from their accessible faces (manual and automatic);
//  2. unassigned faces join the most similar person when similarity >= Threshold;
//  3. the remaining unassigned faces are grouped greedily and every group of at least
//     MinCluster faces becomes a new person.
//
// Manual assignments are never changed; automatic assignments are kept (stable) unless the
// face is no longer accessible.
func Cluster(in ClusterInput) ClusterResult {
	res := ClusterResult{Join: map[int64]int64{}}
	accessible := make(map[int64]bool, len(in.Faces))
	cents := map[int64]*centroid{}
	for id := range in.Persons {
		cents[id] = &centroid{}
	}
	var pool []ClusterFace
	for _, f := range in.Faces {
		if len(f.Vec) == 0 {
			continue
		}
		accessible[f.ID] = true
		a, ok := in.Assigned[f.ID]
		switch {
		case ok && a.PersonID != 0:
			if c := cents[a.PersonID]; c != nil {
				c.add(f.Vec)
			}
		case ok && a.Manual: // explicitly "no person"
		default:
			pool = append(pool, f)
		}
	}
	for id, a := range in.Assigned {
		if !a.Manual && !accessible[id] {
			res.DropAuto = append(res.DropAuto, id)
		}
	}
	sort.Slice(res.DropAuto, func(i, j int) bool { return res.DropAuto[i] < res.DropAuto[j] })
	sort.Slice(pool, func(i, j int) bool { return pool[i].ID < pool[j].ID })

	// Step 2: join existing people.
	units := map[int64]Vec{}
	for id, c := range cents {
		if c.n > 0 {
			units[id] = c.unit()
		}
	}
	ids := make([]int64, 0, len(units))
	for id := range units {
		ids = append(ids, id)
	}
	sort.Slice(ids, func(i, j int) bool { return ids[i] < ids[j] })
	var rest []ClusterFace
	for _, f := range pool {
		best, bestSim := int64(0), float32(-2)
		for _, id := range ids {
			if s := Dot(f.Vec, units[id]); s > bestSim {
				best, bestSim = id, s
			}
		}
		if best != 0 && bestSim >= in.Threshold {
			res.Join[f.ID] = best
			c := cents[best]
			c.add(f.Vec)
			units[best] = c.unit()
		} else {
			rest = append(rest, f)
		}
	}

	// Step 3: group the rest. Greedy leader pass, then one refinement pass that reassigns
	// every face to its nearest final group so the result depends less on the order.
	if in.MinCluster < 1 {
		in.MinCluster = 1
	}
	if len(rest) < in.MinCluster {
		return res
	}
	var groups []*centroid
	var gunits []Vec
	for _, f := range rest {
		bi, bs := -1, in.Threshold
		for i, u := range gunits {
			if s := Dot(f.Vec, u); s >= bs {
				bi, bs = i, s
			}
		}
		if bi < 0 {
			g := &centroid{}
			g.add(f.Vec)
			groups = append(groups, g)
			gunits = append(gunits, g.unit())
		} else {
			groups[bi].add(f.Vec)
			gunits[bi] = groups[bi].unit()
		}
	}
	members := make([][]int64, len(groups))
	for _, f := range rest {
		bi, bs := -1, in.Threshold
		for i, u := range gunits {
			if s := Dot(f.Vec, u); s >= bs {
				bi, bs = i, s
			}
		}
		if bi >= 0 {
			members[bi] = append(members[bi], f.ID)
		}
	}
	for _, m := range members {
		if len(m) >= in.MinCluster {
			res.NewPeople = append(res.NewPeople, m)
		}
	}
	sort.Slice(res.NewPeople, func(i, j int) bool { return res.NewPeople[i][0] < res.NewPeople[j][0] })
	return res
}
