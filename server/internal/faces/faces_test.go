package faces

import (
	"context"
	"encoding/json"
	"fmt"
	"io"
	"log/slog"
	"math"
	"math/rand"
	"net/http"
	"net/http/httptest"
	"path/filepath"
	"sync/atomic"
	"testing"
	"time"

	"photorack/internal/db"
)

func unit(r *rand.Rand, center Vec, noise float64) Vec {
	v := make([]float32, EmbeddingDim)
	for i := range v {
		v[i] = center[i] + float32(r.NormFloat64()*noise)
	}
	return normalize(v)
}

func randCenter(r *rand.Rand) Vec {
	v := make([]float32, EmbeddingDim)
	for i := range v {
		v[i] = float32(r.NormFloat64())
	}
	return normalize(v)
}

func TestClusterCreatesPeopleAndJoins(t *testing.T) {
	r := rand.New(rand.NewSource(7))
	a, b, c := randCenter(r), randCenter(r), randCenter(r)
	var faces []ClusterFace
	id := int64(0)
	add := func(center Vec, n int) {
		for i := 0; i < n; i++ {
			id++
			faces = append(faces, ClusterFace{ID: id, Vec: unit(r, center, 0.03), Score: 0.9})
		}
	}
	add(a, 5)
	add(b, 4)
	add(c, 2) // below MinCluster: stays unassigned
	res := Cluster(ClusterInput{Faces: faces, Assigned: map[int64]Assignment{}, Persons: map[int64]struct{}{}, Threshold: 0.4, MinCluster: 3})
	if len(res.NewPeople) != 2 || len(res.Join) != 0 {
		t.Fatalf("new=%v join=%v", res.NewPeople, res.Join)
	}
	if len(res.NewPeople[0]) != 5 || len(res.NewPeople[1]) != 4 {
		t.Fatalf("sizes %d %d", len(res.NewPeople[0]), len(res.NewPeople[1]))
	}

	// Incremental: person 10 exists with the first five faces; new faces of a join it, c's two stay out.
	assigned := map[int64]Assignment{}
	for i := int64(1); i <= 5; i++ {
		assigned[i] = Assignment{PersonID: 10}
	}
	add(a, 2)
	res = Cluster(ClusterInput{Faces: faces[:5], Assigned: assigned, Persons: map[int64]struct{}{10: {}}, Threshold: 0.4, MinCluster: 3})
	if len(res.NewPeople) != 0 || len(res.Join) != 0 {
		t.Fatal("nothing to do expected")
	}
	res = Cluster(ClusterInput{Faces: faces, Assigned: assigned, Persons: map[int64]struct{}{10: {}}, Threshold: 0.4, MinCluster: 3})
	joined := 0
	for fid, pid := range res.Join {
		if pid != 10 || fid <= 11 {
			t.Fatalf("unexpected join %d->%d", fid, pid)
		}
		joined++
	}
	if joined != 2 || len(res.NewPeople) != 1 || len(res.NewPeople[0]) != 4 {
		t.Fatalf("joined=%d new=%v", joined, res.NewPeople)
	}
}

func TestClusterManualNeverOverridden(t *testing.T) {
	r := rand.New(rand.NewSource(3))
	a := randCenter(r)
	var faces []ClusterFace
	for i := int64(1); i <= 6; i++ {
		faces = append(faces, ClusterFace{ID: i, Vec: unit(r, a, 0.02)})
	}
	assigned := map[int64]Assignment{
		1: {PersonID: 5},                 // person 5 holds a face
		2: {PersonID: 0, Manual: true},   // explicitly none: must not join anyone
		3: {PersonID: 99, Manual: true},  // manual to another person
		4: {PersonID: 77, Manual: false}, // auto assignment to a face now inaccessible below
	}
	res := Cluster(ClusterInput{Faces: faces[:3], Assigned: assigned, Persons: map[int64]struct{}{5: {}, 99: {}}, Threshold: 0.4, MinCluster: 3})
	for _, fid := range []int64{2, 3} {
		if _, ok := res.Join[fid]; ok {
			t.Fatalf("manual face %d was touched", fid)
		}
	}
	if len(res.DropAuto) != 1 || res.DropAuto[0] != 4 {
		t.Fatalf("drop auto: %v", res.DropAuto)
	}
}

// mix returns a*x + b*y + noise, normalized: a face of identity y wearing accessory x.
func mix(r *rand.Rand, a float32, x Vec, b float32, y Vec, noise float64) Vec {
	v := make(Vec, EmbeddingDim)
	for i := range v {
		v[i] = a*x[i] + b*y[i] + float32(r.NormFloat64()*noise)
	}
	return normalize(v)
}

func TestClusterSunglassesDoNotMakeAPerson(t *testing.T) {
	r := rand.New(rand.NewSource(11))
	glasses := randCenter(r)
	var faces []ClusterFace
	assigned := map[int64]Assignment{}
	// An old pass put sunglasses faces of six different people into person 10: they resemble each
	// other only through the glasses (similarity about 0.4).
	for i := int64(1); i <= 6; i++ {
		faces = append(faces, ClusterFace{ID: i, Vec: mix(r, 0.65, glasses, 0.75, randCenter(r), 0.01), Score: 0.95})
		assigned[i] = Assignment{PersonID: 10}
	}
	// Real person: five clear faces of one identity, one of them with sunglasses.
	anna := randCenter(r)
	for i := int64(11); i <= 14; i++ {
		faces = append(faces, ClusterFace{ID: i, Vec: unit(r, anna, 0.03), Score: 0.95})
	}
	res := Cluster(ClusterInput{Faces: faces, Assigned: assigned, Persons: map[int64]struct{}{10: {}}, Threshold: 0.5, MinCluster: 3})
	if len(res.DropAuto) != 6 {
		t.Fatalf("the mixed sunglasses person kept faces: drop=%v", res.DropAuto)
	}
	if len(res.NewPeople) != 1 || len(res.NewPeople[0]) != 4 || len(res.Join) != 0 {
		t.Fatalf("expected only Anna as a new person: new=%v join=%v", res.NewPeople, res.Join)
	}
	// With the old rules (threshold 0.4, average only) the glasses faces would form a person.
	for _, g := range res.NewPeople {
		for _, id := range g {
			if id <= 6 {
				t.Fatalf("sunglasses face %d grouped", id)
			}
		}
	}
}

func TestClusterIgnoresSmallAndUncertainFaces(t *testing.T) {
	r := rand.New(rand.NewSource(5))
	a := randCenter(r)
	var faces []ClusterFace
	for i := int64(1); i <= 6; i++ {
		f := ClusterFace{ID: i, Vec: unit(r, a, 0.03), Score: 0.95, Px: 200}
		switch i {
		case 1, 2:
			f.Px = 30 // tiny
		case 3:
			f.Score = 0.6 // uncertain
		}
		faces = append(faces, f)
	}
	assigned := map[int64]Assignment{1: {PersonID: 7}} // an old automatic assignment of a tiny face
	res := Cluster(ClusterInput{Faces: faces, Assigned: assigned, Persons: map[int64]struct{}{7: {}}, Threshold: 0.5, MinCluster: 3, MinPx: 60, MinScore: 0.85})
	if len(res.DropAuto) != 1 || res.DropAuto[0] != 1 {
		t.Fatalf("tiny face kept its person: %v", res.DropAuto)
	}
	if len(res.NewPeople) != 1 || len(res.NewPeople[0]) != 3 {
		t.Fatalf("only the three good faces form a person: %v", res.NewPeople)
	}
}

func TestVecRoundTrip(t *testing.T) {
	v := []float32{0.5, -1, 3.25}
	got := DecodeVec(EncodeVec(v))
	for i := range v {
		if got[i] != v[i] {
			t.Fatal("mismatch")
		}
	}
	if DecodeVec([]byte{1, 2, 3}) != nil {
		t.Fatal("malformed must be nil")
	}
}

func TestCropSquareClamped(t *testing.T) {
	l, tp, s := cropSquare(0.0, 0.0, 0.1, 0.1, 1000, 500)
	if l != 0 || tp != 0 || s < 100 {
		t.Fatalf("%d %d %d", l, tp, s)
	}
	l, tp, s = cropSquare(0.95, 0.9, 0.1, 0.2, 1000, 500)
	if l+s > 1000 || tp+s > 500 || l < 0 || tp < 0 {
		t.Fatalf("out of bounds %d %d %d", l, tp, s)
	}
}

func mlServer(t *testing.T, token string, handler func(w http.ResponseWriter, r *http.Request, n int32)) (*Client, *int32) {
	var n int32
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.Header.Get("X-PhotoRack-ML-Token") != token {
			w.WriteHeader(401)
			return
		}
		handler(w, r, atomic.AddInt32(&n, 1))
	}))
	t.Cleanup(srv.Close)
	c := NewClient(srv.URL, token)
	c.Backoff = time.Millisecond
	return c, &n
}

func faceJSON() []byte {
	e := make([]float32, EmbeddingDim)
	e[0] = 2
	b, _ := json.Marshal(map[string]any{"faces": []DetectedFace{{Box: [4]float64{0.1, 0.1, 0.2, 0.2}, Score: 0.9, Embedding: e}, {Box: [4]float64{0.1, 0.1, 0.2, 0.2}, Embedding: []float32{1}}}})
	return b
}

func TestClientRetriesAndNormalizes(t *testing.T) {
	c, n := mlServer(t, "tok", func(w http.ResponseWriter, r *http.Request, i int32) {
		if i < 3 {
			w.WriteHeader(503)
			return
		}
		w.Write(faceJSON())
	})
	got, model, err := c.Detect(context.Background(), []byte("img"))
	if err != nil || len(got) != 1 || *n != 3 || model != "sface" {
		t.Fatalf("err=%v got=%d calls=%d model=%q", err, len(got), *n, model)
	}
	if math.Abs(float64(got[0].Embedding[0])-1) > 1e-6 {
		t.Fatal("embedding must be normalized")
	}
}

func TestClientPermanentAndAuth(t *testing.T) {
	c, n := mlServer(t, "tok", func(w http.ResponseWriter, r *http.Request, i int32) {
		w.WriteHeader(422)
		io.WriteString(w, `{"error":"cannot decode image"}`)
	})
	_, _, err := c.Detect(context.Background(), []byte("x"))
	if _, ok := err.(*PermanentError); !ok || *n != 1 {
		t.Fatalf("want permanent without retry: %v calls=%d", err, *n)
	}
	c.Token = "wrong"
	if _, _, err := c.Detect(context.Background(), []byte("x")); err == nil {
		t.Fatal("token rejection must fail")
	} else if _, ok := err.(*PermanentError); ok {
		t.Fatal("auth failure is not a per-image error")
	}
}

func TestClientCircuitBreaker(t *testing.T) {
	c, n := mlServer(t, "tok", func(w http.ResponseWriter, r *http.Request, i int32) { w.WriteHeader(500) })
	c.Retries = 0
	for i := 0; i < breakerThreshold; i++ {
		c.Detect(context.Background(), []byte("x"))
	}
	before := *n
	if _, _, err := c.Detect(context.Background(), []byte("x")); err != ErrCircuitOpen {
		t.Fatalf("want circuit open, got %v", err)
	}
	if *n != before || !c.Open() {
		t.Fatal("open circuit must not call the service")
	}
	// Half-open after the window; a success closes it.
	c.mu.Lock()
	c.openUntil = time.Now().Add(-time.Second)
	c.mu.Unlock()
	c.record(true)
	if c.Open() {
		t.Fatal("must be closed after success")
	}
}

// ---- service with a real database ----

type env struct {
	svc  *Service
	d    *db.DB
	ctx  context.Context
	user [3]int64
}

func newEnv(t *testing.T) *env {
	d, err := db.Open(filepath.Join(t.TempDir(), "t.db"))
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { d.Close() })
	e := &env{d: d, ctx: context.Background()}
	for i := 1; i <= 2; i++ {
		r, err := d.W.Exec(`INSERT INTO users(username,password_hash,created_at) VALUES(?,?,1)`, fmt.Sprintf("u%d", i), "x")
		if err != nil {
			t.Fatal(err)
		}
		e.user[i], _ = r.LastInsertId()
	}
	e.svc = &Service{DB: d, Log: slog.New(slog.NewTextHandler(io.Discard, nil)), StateDir: t.TempDir(), Threshold: 0.4, MinCluster: 3,
		Access: func(ctx context.Context, uid int64) (string, []any, error) {
			// Test access rule: user N sees media whose dir is "u<N>" or "pub".
			return `m.dir IN (?, 'pub')`, []any{fmt.Sprintf("u%d", map[int64]int{e.user[1]: 1, e.user[2]: 2}[uid])}, nil
		}}
	e.svc.Init()
	return e
}

func (e *env) addMedia(t *testing.T, dir string, vec Vec) (media, face int64) {
	name := fmt.Sprintf("%s-%d.jpg", dir, rand.Int())
	r, err := e.d.W.Exec(`INSERT INTO media(path,dir,name,stem,ext,category,size,mtime_ns,fp,taken_at,created_at) VALUES(?,?,?,?,?,?,1,1,?,100,1)`,
		dir+"/"+name, dir, name, name, "jpg", "image", name+"fp")
	if err != nil {
		t.Fatal(err)
	}
	media, _ = r.LastInsertId()
	r, err = e.d.W.Exec(`INSERT INTO faces(media_id,fp,x,y,w,h,score,embedding) VALUES(?,?,0.1,0.1,0.2,0.2,0.9,?)`, media, name+"fp", EncodeVec(vec))
	if err != nil {
		t.Fatal(err)
	}
	face, _ = r.LastInsertId()
	return
}

func (e *env) people(t *testing.T, uid int64) []Person {
	cond, args, _ := e.svc.Access(e.ctx, uid)
	p, err := e.svc.ListPeople(e.ctx, uid, cond, args, true, false)
	if err != nil {
		t.Fatal(err)
	}
	return p
}

func TestServicePeopleAccessAndManualOps(t *testing.T) {
	e := newEnv(t)
	r := rand.New(rand.NewSource(11))
	a, b := randCenter(r), randCenter(r)
	var aFaces, bFaces []int64
	for i := 0; i < 4; i++ {
		_, f := e.addMedia(t, "u1", unit(r, a, 0.02))
		aFaces = append(aFaces, f)
	}
	for i := 0; i < 3; i++ {
		_, f := e.addMedia(t, "u2", unit(r, b, 0.02)) // only user 2 may see these
		bFaces = append(bFaces, f)
	}
	for _, uid := range []int64{e.user[1], e.user[2]} {
		if err := e.svc.EnsureClustered(e.ctx, uid); err != nil {
			t.Fatal(err)
		}
	}
	p1, p2 := e.people(t, e.user[1]), e.people(t, e.user[2])
	if len(p1) != 1 || p1[0].FaceCount != 4 {
		t.Fatalf("user1 people: %+v", p1)
	}
	if len(p2) != 1 || p2[0].FaceCount != 3 {
		t.Fatalf("user2 people: %+v", p2)
	}
	// User 1 never sees user 2's person, not even by id.
	cond, args, _ := e.svc.Access(e.ctx, e.user[1])
	if pp, err := e.svc.GetPerson(e.ctx, e.user[1], p2[0].ID, cond, args); err != ErrNotFound {
		t.Fatalf("foreign person visible: %+v %v", pp, err)
	}
	if err := e.svc.PatchPerson(e.ctx, e.user[1], p2[0].ID, ptr("hack"), nil, nil); err != ErrNotFound {
		t.Fatalf("foreign patch allowed: %v", err)
	}
	// Faces on media user 1 cannot access are never reported through the user's person counts.
	views, _ := e.svc.FacesForMedia(e.ctx, e.user[1], func() int64 { m, _ := e.svc.FaceMedia(e.ctx, bFaces[0]); return m }())
	if len(views) != 1 || views[0].PersonID != nil {
		t.Fatalf("user1 has no assignment for that face: %+v", views)
	}

	// Rename (no merge on equal names), hide, cover.
	if err := e.svc.PatchPerson(e.ctx, e.user[1], p1[0].ID, ptr("Maria"), ptr(true), &aFaces[2]); err != nil {
		t.Fatal(err)
	}
	if err := e.svc.PatchPerson(e.ctx, e.user[1], p1[0].ID, nil, nil, &bFaces[0]); err != ErrNotFound {
		t.Fatalf("cover must be one of the person's faces: %v", err)
	}
	got := e.people(t, e.user[1])[0]
	if got.Name != "Maria" || !got.Hidden || got.CoverFaceID != aFaces[2] {
		t.Fatalf("%+v", got)
	}
	// Hidden people are excluded unless asked.
	if l, _ := e.svc.ListPeople(e.ctx, e.user[1], cond, args, false, false); len(l) != 0 {
		t.Fatal("hidden person listed")
	}

	// Reassign a single face to a new person, then merge back; manual survives reclustering.
	pid, err := e.svc.AssignFace(e.ctx, e.user[1], aFaces[0], 0, "Ivan", true)
	if err != nil || pid == 0 {
		t.Fatal(err)
	}
	e.svc.EnsureClustered(e.ctx, e.user[1])
	list := e.people(t, e.user[1])
	if len(list) != 2 {
		t.Fatalf("want 2 people, got %+v", list)
	}
	var maria, ivan Person
	for _, p := range list {
		if p.Name == "Maria" {
			maria = p
		} else {
			ivan = p
		}
	}
	if maria.FaceCount != 3 || ivan.FaceCount != 1 || ivan.Name != "Ivan" {
		t.Fatalf("%+v %+v", maria, ivan)
	}
	// Unassign (null person) is manual too and sticks.
	if _, err := e.svc.AssignFace(e.ctx, e.user[1], aFaces[1], 0, "", false); err != nil {
		t.Fatal(err)
	}
	e.svc.EnsureClustered(e.ctx, e.user[1])
	for _, p := range e.people(t, e.user[1]) {
		if p.Name == "Maria" && p.FaceCount != 2 {
			t.Fatalf("unassigned face must not rejoin: %+v", p)
		}
	}
	if err := e.svc.MergePeople(e.ctx, e.user[1], maria.ID, []int64{ivan.ID, p2[0].ID}); err != ErrNotFound {
		t.Fatalf("foreign merge source: %v", err)
	}
	if err := e.svc.MergePeople(e.ctx, e.user[1], maria.ID, []int64{ivan.ID}); err != nil {
		t.Fatal(err)
	}
	list = e.people(t, e.user[1])
	if len(list) != 1 || list[0].FaceCount != 3 || list[0].Name != "Maria" {
		t.Fatalf("after merge: %+v", list)
	}
}

func TestServiceAccessChangeAndDirty(t *testing.T) {
	e := newEnv(t)
	r := rand.New(rand.NewSource(5))
	a := randCenter(r)
	for i := 0; i < 3; i++ {
		e.addMedia(t, "u1", unit(r, a, 0.02))
	}
	e.svc.EnsureClustered(e.ctx, e.user[2])
	if len(e.people(t, e.user[2])) != 0 {
		t.Fatal("user 2 cannot see u1 media")
	}
	// Access widens (simulated by changing the rule): the signature changes and clustering reruns lazily.
	e.svc.Access = func(ctx context.Context, uid int64) (string, []any, error) {
		return `m.dir IN ('u1','u2')`, nil, nil
	}
	if err := e.svc.EnsureClustered(e.ctx, e.user[2]); err != nil {
		t.Fatal(err)
	}
	if p := e.people(t, e.user[2]); len(p) != 1 || p[0].FaceCount != 3 {
		t.Fatalf("after access change: %+v", p)
	}
	// Access shrinks again: person disappears from the listing at once (query-time check)
	// and the automatic person is cleaned on the next clustering.
	e.svc.Access = func(ctx context.Context, uid int64) (string, []any, error) { return `m.dir='none'`, nil, nil }
	if len(e.people(t, e.user[2])) != 0 {
		t.Fatal("person must vanish when access is lost")
	}
	e.svc.MarkUserDirty(e.ctx, e.user[2])
	e.svc.EnsureClustered(e.ctx, e.user[2])
	var n int
	e.d.R.QueryRow(`SELECT COUNT(*) FROM face_assign WHERE user_id=?`, e.user[2]).Scan(&n)
	if n != 0 {
		t.Fatalf("automatic assignments of inaccessible faces must be dropped, got %d", n)
	}
}

func TestStoreFacesKeepsIdsOnRedetect(t *testing.T) {
	e := newEnv(t)
	mid, fid := e.addMedia(t, "u1", randCenter(rand.New(rand.NewSource(1))))
	ref := MediaRef{ID: mid, FP: ""}
	e.d.R.QueryRow(`SELECT fp FROM media WHERE id=?`, mid).Scan(&ref.FP)
	emb := make([]float32, EmbeddingDim)
	emb[1] = 1
	same := DetectedFace{Box: [4]float64{0.11, 0.1, 0.2, 0.2}, Score: 0.95, Embedding: emb}
	other := DetectedFace{Box: [4]float64{0.7, 0.7, 0.2, 0.2}, Score: 0.9, Embedding: emb}
	if err := e.svc.storeFaces(e.ctx, ref, []DetectedFace{same, other}, nil, "sface"); err != nil {
		t.Fatal(err)
	}
	var n int
	var firstID int64
	e.d.R.QueryRow(`SELECT COUNT(*), MIN(id) FROM faces WHERE media_id=?`, mid).Scan(&n, &firstID)
	if n != 2 || firstID != fid {
		t.Fatalf("n=%d first=%d want kept id %d", n, firstID, fid)
	}
	// Dropping a face removes it; the scan row records the fingerprint.
	if err := e.svc.storeFaces(e.ctx, ref, []DetectedFace{same}, nil, "sface"); err != nil {
		t.Fatal(err)
	}
	e.d.R.QueryRow(`SELECT COUNT(*) FROM faces WHERE media_id=?`, mid).Scan(&n)
	var scanFP string
	e.d.R.QueryRow(`SELECT fp FROM face_scans WHERE media_id=?`, mid).Scan(&scanFP)
	if n != 1 || scanFP != ref.FP {
		t.Fatalf("n=%d fp=%s", n, scanFP)
	}
	if q := e.svc.Queue(e.ctx); q != 0 {
		t.Fatalf("queue=%d", q)
	}
	// Content change makes it pending again.
	e.d.W.Exec(`UPDATE media SET fp='changed', meta_state=1 WHERE id=?`, mid)
	if q := e.svc.Queue(e.ctx); q != 1 {
		t.Fatalf("queue after change=%d", q)
	}
}

func ptr[T any](v T) *T { return &v }

// Brothers and sisters: a face that fits both about equally is left unnamed, and a person has
// only one face per photo.
func TestClusterSiblings(t *testing.T) {
	r := rand.New(rand.NewSource(21))
	family := randCenter(r)
	ownA, ownB := randCenter(r), randCenter(r)
	kid := func(own Vec) Vec { return mix(r, 0.75, family, 0.66, own, 0.02) }
	var faces []ClusterFace
	assigned := map[int64]Assignment{}
	id := int64(0)
	add := func(v Vec, media int64, pid int64, manual bool) int64 {
		id++
		faces = append(faces, ClusterFace{ID: id, Vec: v, Score: 0.95, MediaID: media})
		if pid != 0 {
			assigned[id] = Assignment{PersonID: pid, Manual: manual}
		}
		return id
	}
	for i := int64(0); i < 5; i++ {
		add(kid(ownA), 100+i, 1, true)
		add(kid(ownB), 200+i, 2, true)
	}
	if s := Dot(faces[0].Vec, faces[1].Vec); s < 0.4 {
		t.Fatalf("siblings should look alike: %.2f", s)
	}
	between := add(mix(r, 0.75, family, 0.47, normalize(addVecs(ownA, ownB)), 0.0), 300, 0, false)
	// Two faces of the same photo both look like A: only the closer one is A.
	a1 := add(kid(ownA), 400, 0, false)
	a2 := add(kid(ownA), 400, 0, false)
	plainA := add(kid(ownA), 401, 0, false)
	// B's automatic faces: two in one photo, the farther one loses B.
	b1 := add(kid(ownB), 500, 2, false)
	b2 := add(mix(r, 0.75, family, 0.5, ownB, 0.05), 500, 2, false)

	res := Cluster(ClusterInput{Faces: faces, Assigned: assigned, Persons: map[int64]struct{}{1: {}, 2: {}}, Threshold: 0.4, MinCluster: 3})
	if pid, ok := res.Join[between]; ok {
		t.Fatalf("the face between both siblings was given to %d", pid)
	}
	if res.Join[plainA] != 1 {
		t.Fatalf("plain face of A: %v", res.Join)
	}
	if (res.Join[a1] == 1) == (res.Join[a2] == 1) {
		t.Fatalf("exactly one of two faces in one photo must be A: %v", res.Join)
	}
	if contains(res.DropAuto, b1) || !contains(res.DropAuto, b2) {
		t.Fatalf("drop: %v (b1=%d b2=%d)", res.DropAuto, b1, b2)
	}
	if res.Join[b2] == 2 {
		t.Fatal("the dropped face came back to B in the same photo")
	}
}

// A new person never gets two faces of one photo.
func TestClusterNewPersonOneFacePerPhoto(t *testing.T) {
	r := rand.New(rand.NewSource(4))
	c := randCenter(r)
	var faces []ClusterFace
	for i := int64(1); i <= 4; i++ {
		faces = append(faces, ClusterFace{ID: i, Vec: unit(r, c, 0.02), Score: 0.95, MediaID: 10 + i})
	}
	faces = append(faces, ClusterFace{ID: 5, Vec: unit(r, c, 0.02), Score: 0.95, MediaID: 11})
	res := Cluster(ClusterInput{Faces: faces, Assigned: map[int64]Assignment{}, Persons: map[int64]struct{}{}, Threshold: 0.4, MinCluster: 3})
	if len(res.NewPeople) != 1 || len(res.NewPeople[0]) != 4 {
		t.Fatalf("new: %v", res.NewPeople)
	}
	seen := map[int64]bool{}
	for _, fid := range res.NewPeople[0] {
		m := faces[fid-1].MediaID
		if seen[m] {
			t.Fatalf("two faces of photo %d: %v", m, res.NewPeople[0])
		}
		seen[m] = true
	}
}

func addVecs(a, b Vec) Vec {
	out := make(Vec, len(a))
	for i := range a {
		out[i] = a[i] + b[i]
	}
	return out
}

// A merge of two different looking groups holds: the next clustering pass must not split the
// target's own faces off again, and a pass computed before a manual change writes nothing.
func TestServiceMergeSurvivesClustering(t *testing.T) {
	e := newEnv(t)
	r := rand.New(rand.NewSource(21))
	a, b := randCenter(r), randCenter(r)
	for i := 0; i < 3; i++ {
		e.addMedia(t, "u1", unit(r, a, 0.02))
		e.addMedia(t, "u1", unit(r, b, 0.02))
	}
	uid := e.user[1]
	if err := e.svc.EnsureClustered(e.ctx, uid); err != nil {
		t.Fatal(err)
	}
	list := e.people(t, uid)
	if len(list) != 2 {
		t.Fatalf("want 2 people, got %+v", list)
	}
	if err := e.svc.MergePeople(e.ctx, uid, list[0].ID, []int64{list[1].ID}); err != nil {
		t.Fatal(err)
	}
	for i := 0; i < 2; i++ {
		if err := e.svc.EnsureClustered(e.ctx, uid); err != nil {
			t.Fatal(err)
		}
		if got := e.people(t, uid); len(got) != 1 || got[0].FaceCount != 6 {
			t.Fatalf("pass %d after merge: %+v", i, got)
		}
	}

	// A pass that read the people before a manual change gives up.
	cond, args, _ := e.svc.Access(e.ctx, uid)
	before := e.svc.manualCount(uid).Load()
	if err := e.svc.bumpManual(uid); err != nil {
		t.Fatal(err)
	}
	if _, err := e.svc.recluster(e.ctx, uid, cond, args, "", "", before); err != errStale {
		t.Fatalf("stale pass: %v", err)
	}
}
