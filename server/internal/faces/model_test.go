package faces

import (
	"math/rand"
	"sort"
	"testing"
	"time"
)

const month = 30 * 24 * 3600

var jan2019 = time.Date(2019, 1, 1, 12, 0, 0, 0, time.UTC).Unix()

// blend returns the normalized sum of w[i]*v[i] plus noise.
func blend(r *rand.Rand, noise float64, w []float32, v ...Vec) Vec {
	out := make(Vec, len(v[0]))
	for i := range out {
		for k := range v {
			out[i] += w[k] * v[k][i]
		}
		out[i] += float32(r.NormFloat64() * noise)
	}
	return normalize(out)
}

func idsOf(fs []ClusterFace) []int64 {
	var ids []int64
	for _, f := range fs {
		ids = append(ids, f.ID)
	}
	sort.Slice(ids, func(i, j int) bool { return ids[i] < ids[j] })
	return ids
}

func sameIDs(a, b []int64) bool {
	if len(a) != len(b) {
		return false
	}
	for i := range a {
		if a[i] != b[i] {
			return false
		}
	}
	return true
}

// Two children born three years apart: the younger one's baby photos look like the older one's
// baby photos, but not like the older child in the same year. They must not become one person.
func TestClusterSiblingsGrowingUp(t *testing.T) {
	r := rand.New(rand.NewSource(11))
	baby, grown, idA, idB := randCenter(r), randCenter(r), randCenter(r), randCenter(r)
	var faces, a, b []ClusterFace
	id := int64(0)
	for i := 0; i < 48; i++ { // the older child, monthly from 2019 to 2022
		s := float32(i) / 47
		id++
		f := ClusterFace{ID: id, MediaID: id, Score: 0.9, Taken: jan2019 + int64(i)*month,
			Vec: blend(r, 0.02, []float32{0.8 * (1 - s), 0.8 * s, 0.5}, baby, grown, idA)}
		faces, a = append(faces, f), append(a, f)
	}
	for i := 0; i < 12; i++ { // the younger one's first year, 2022
		id++
		f := ClusterFace{ID: id, MediaID: id, Score: 0.9, Taken: jan2019 + int64(36+i)*month,
			Vec: blend(r, 0.02, []float32{0.8, 0.5}, baby, idB)}
		faces, b = append(faces, f), append(b, f)
	}
	if s := Dot(a[0].Vec, b[0].Vec); s < 0.6 {
		t.Fatalf("test setup: the babies should look alike, similarity %.2f", s)
	}
	res := Cluster(ClusterInput{Faces: faces, Threshold: 0.5, MinCluster: 3})
	if len(res.NewPeople) != 2 || !sameIDs(res.NewPeople[0], idsOf(a)) || !sameIDs(res.NewPeople[1], idsOf(b)) {
		t.Fatalf("want the two children apart, got %d people: %v", len(res.NewPeople), res.NewPeople)
	}
	// A new baby photo of the younger child joins it, not the older one.
	people := map[int64]struct{}{1: {}, 2: {}}
	assigned := map[int64]Assignment{}
	for _, f := range a {
		assigned[f.ID] = Assignment{PersonID: 1}
	}
	for _, f := range b {
		assigned[f.ID] = Assignment{PersonID: 2}
	}
	nb := ClusterFace{ID: 1000, MediaID: 1000, Score: 0.9, Taken: jan2019 + 47*month, Vec: blend(r, 0.02, []float32{0.8, 0.5}, baby, idB)}
	res = Cluster(ClusterInput{Faces: append(faces, nb), Assigned: assigned, Persons: people, Threshold: 0.5, MinCluster: 3})
	if res.Join[1000] != 2 || len(res.DropAuto) != 0 {
		t.Fatalf("join=%v drop=%v", res.Join, res.DropAuto)
	}
}

// After a model change the automatic people are made again: a person whose faces turn out to be
// two people keeps its id (and so its name) for the larger part, the rest becomes a new person.
// Confirmed people and unchanged faces stay as they are.
func TestClusterRebuildKeepsNamesAndSplits(t *testing.T) {
	r := rand.New(rand.NewSource(5))
	baby, idA, idB, idC := randCenter(r), randCenter(r), randCenter(r), randCenter(r)
	var faces []ClusterFace
	assigned := map[int64]Assignment{}
	var a, b []int64
	id := int64(0)
	add := func(v Vec, taken int64, as Assignment) int64 {
		id++
		faces = append(faces, ClusterFace{ID: id, MediaID: id, Score: 0.9, Taken: taken, Vec: v})
		if as.PersonID != 0 || as.Manual {
			assigned[id] = as
		}
		return id
	}
	for i := 0; i < 10; i++ {
		a = append(a, add(blend(r, 0.02, []float32{0.5, 0.8}, baby, idA), jan2019+int64(i)*month, Assignment{PersonID: 1}))
	}
	for i := 0; i < 6; i++ {
		b = append(b, add(blend(r, 0.02, []float32{0.5, 0.8}, baby, idB), jan2019+int64(36+i)*month, Assignment{PersonID: 1}))
	}
	for i := 0; i < 3; i++ {
		add(blend(r, 0.02, []float32{1}, idC), jan2019, Assignment{PersonID: 2, Manual: true})
	}
	cAuto := add(blend(r, 0.02, []float32{1}, idC), jan2019, Assignment{PersonID: 2})
	cNew := add(blend(r, 0.02, []float32{1}, idC), jan2019, Assignment{})
	people := map[int64]struct{}{1: {}, 2: {}}

	res := Cluster(ClusterInput{Faces: faces, Assigned: assigned, Persons: people, Threshold: 0.5, MinCluster: 3, Rebuild: true})
	if len(res.NewPeople) != 1 || !sameIDs(res.NewPeople[0], b) {
		t.Fatalf("want the second child as a new person, got %v", res.NewPeople)
	}
	if !sameIDs(res.DropAuto, b) {
		t.Fatalf("only the second child's faces leave person 1, dropped %v", res.DropAuto)
	}
	if len(res.Join) != 1 || res.Join[cNew] != 2 {
		t.Fatalf("join %v: the new face joins the confirmed person, nothing else changes (auto face %d stays)", res.Join, cAuto)
	}

	// Without Rebuild the mixed person would stay as it is (each face has look-alikes in it).
	res = Cluster(ClusterInput{Faces: faces, Assigned: assigned, Persons: people, Threshold: 0.5, MinCluster: 3})
	if len(res.NewPeople) != 0 {
		t.Fatalf("incremental pass: %v", res.NewPeople)
	}
}

// A face is compared with the person's faces from around the same date.
func TestGroupNear(t *testing.T) {
	var fs []ClusterFace
	for i := int64(1); i <= 20; i++ {
		fs = append(fs, ClusterFace{ID: i, Taken: jan2019 + i*month, Vec: Vec{float32(i)}})
	}
	fs = append(fs, ClusterFace{ID: 99, Vec: Vec{99}}) // undated
	g := newGroup(fs)
	refs, gap := g.near(jan2019+10*month, 10)
	if gap || len(refs) != Nearby {
		t.Fatalf("refs=%v gap=%v", refs, gap)
	}
	got := map[float32]bool{}
	for _, v := range refs {
		got[v[0]] = true
	}
	for _, want := range []float32{6, 7, 8, 9, 11, 12, 13, 14} {
		if !got[want] {
			t.Fatalf("want the faces nearest in time, got %v", refs)
		}
	}
	if _, gap := g.near(jan2019+40*month, 0); !gap {
		t.Fatal("two years after the last face is a gap")
	}
	if refs, _ := g.near(0, 0); len(refs) != 21 {
		t.Fatalf("an undated face is compared with all, got %d", len(refs))
	}
}

// When the ML service starts using another model, the people stay as they are while the faces
// are recognized again; then they are grouped again once, and the named person keeps its name.
func TestServiceModelChange(t *testing.T) {
	e := newEnv(t)
	uid := e.user[1]
	r := rand.New(rand.NewSource(3))
	old := randCenter(r)
	type item struct {
		media int64
		fp    string
		face  int64
	}
	var items []item
	for i := 0; i < 7; i++ { // one person with the old model
		m, f := e.addMedia(t, "u1", unit(r, old, 0.01))
		var fp string
		if err := e.d.R.QueryRow(`SELECT fp FROM media WHERE id=?`, m).Scan(&fp); err != nil {
			t.Fatal(err)
		}
		if _, err := e.d.W.Exec(`UPDATE media SET meta_state=1, taken_at=? WHERE id=?`, jan2019+int64(i)*month, m); err != nil {
			t.Fatal(err)
		}
		if _, err := e.d.W.Exec(`INSERT INTO face_scans(media_id,fp,state,face_count,scanned_at) VALUES(?,?,1,1,1)`, m, fp); err != nil {
			t.Fatal(err)
		}
		items = append(items, item{m, fp, f})
	}
	if err := e.svc.EnsureClustered(e.ctx, uid); err != nil {
		t.Fatal(err)
	}
	p := e.people(t, uid)
	if len(p) != 1 || p[0].FaceCount != 7 {
		t.Fatalf("people before: %+v", p)
	}
	if err := e.svc.PatchPerson(e.ctx, uid, p[0].ID, ptr("Maria"), nil, nil); err != nil {
		t.Fatal(err)
	}

	e.svc.setModel("arcface")
	if q := e.svc.Queue(e.ctx); q != 7 {
		t.Fatalf("every image with faces is scanned again, queue %d", q)
	}
	// The new model tells two children apart: four faces of one, three of the other.
	r2 := rand.New(rand.NewSource(4))
	a, b := make(Vec, 512), make(Vec, 512)
	for i := range a {
		a[i], b[i] = float32(r2.NormFloat64()), float32(r2.NormFloat64())
	}
	a, b = normalize(a), normalize(b)
	for i, it := range items {
		c := a
		if i >= 4 {
			c = b
		}
		v := make([]float32, 512)
		for k := range v {
			v[k] = c[k] + float32(r2.NormFloat64()*0.01)
		}
		ref := MediaRef{ID: it.media, FP: it.fp}
		if err := e.svc.storeFaces(e.ctx, ref, []DetectedFace{{Box: [4]float64{0.1, 0.1, 0.2, 0.2}, Score: 0.9, Embedding: normalize(v)}}, nil, "arcface"); err != nil {
			t.Fatal(err)
		}
		if i == 2 { // half way: nothing changes yet
			if !e.svc.recognizing(e.ctx, "arcface") {
				t.Fatal("recognizing must be true half way")
			}
			if err := e.svc.EnsureClustered(e.ctx, uid); err != nil {
				t.Fatal(err)
			}
			if p := e.people(t, uid); len(p) != 1 || p[0].FaceCount != 7 {
				t.Fatalf("people while recognizing: %+v", p)
			}
		}
	}
	if q := e.svc.Queue(e.ctx); q != 0 {
		t.Fatalf("queue after: %d", q)
	}
	if e.svc.recognizing(e.ctx, "arcface") {
		t.Fatal("recognizing after every face has the new model")
	}
	var faceIDs int
	e.d.R.QueryRow(`SELECT COUNT(*) FROM faces WHERE model='arcface'`).Scan(&faceIDs)
	if faceIDs != 7 {
		t.Fatalf("faces keep their ids and get the new model: %d", faceIDs)
	}
	if err := e.svc.EnsureClustered(e.ctx, uid); err != nil {
		t.Fatal(err)
	}
	p = e.people(t, uid)
	sort.Slice(p, func(i, j int) bool { return p[i].FaceCount > p[j].FaceCount })
	if len(p) != 2 || p[0].Name != "Maria" || p[0].FaceCount != 4 || p[1].Name != "" || p[1].FaceCount != 3 {
		t.Fatalf("people after: %+v", p)
	}
	var m string
	e.d.R.QueryRow(`SELECT model FROM face_user_state WHERE user_id=?`, uid).Scan(&m)
	if m != "arcface" {
		t.Fatalf("user state model %q", m)
	}
}
