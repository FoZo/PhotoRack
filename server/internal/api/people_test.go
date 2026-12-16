package api

import (
	"encoding/json"
	"fmt"
	"io"
	"log/slog"
	"math"
	"math/rand"
	"path/filepath"
	"strings"
	"testing"

	"photorack/internal/faces"
)

func randUnit(r *rand.Rand, center []float32, noise float64) []float32 {
	v := make([]float32, faces.EmbeddingDim)
	var n float64
	for i := range v {
		c := float64(0)
		if center != nil {
			c = float64(center[i])
		}
		x := c + r.NormFloat64()*noise
		v[i] = float32(x)
		n += x * x
	}
	for i := range v {
		v[i] = float32(float64(v[i]) / math.Sqrt(n))
	}
	return v
}

// insertMedia adds an indexed image row (metadata done) and returns its id.
func (e *env) insertMedia(rel string, lat, lon *float64) int64 {
	e.t.Helper()
	dir := filepath.ToSlash(filepath.Dir(rel))
	name := filepath.Base(rel)
	r, err := e.srv.DB.W.Exec(`INSERT INTO media(path,dir,name,stem,ext,category,size,mtime_ns,fp,taken_at,lat,lon,meta_state,thumb_state,created_at)
		VALUES(?,?,?,?,?,?,1,1,?,?,?,?,1,1,1)`, rel, dir, name, strings.ToLower(strings.TrimSuffix(name, ".jpg")), "jpg", "image", fmt.Sprintf("%x%x", len(rel), rel), 1000+int64(len(rel)), lat, lon)
	if err != nil {
		e.t.Fatal(err)
	}
	id, _ := r.LastInsertId()
	return id
}

func (e *env) insertFace(mediaID int64, emb []float32) int64 {
	e.t.Helper()
	var fp string
	e.srv.DB.R.QueryRow(`SELECT fp FROM media WHERE id=?`, mediaID).Scan(&fp)
	r, err := e.srv.DB.W.Exec(`INSERT INTO faces(media_id,fp,x,y,w,h,score,embedding) VALUES(?,?,0.2,0.2,0.3,0.3,0.9,?)`, mediaID, fp, faces.EncodeVec(emb))
	if err != nil {
		e.t.Fatal(err)
	}
	id, _ := r.LastInsertId()
	return id
}

func jsonOf(t *testing.T, b []byte) map[string]any {
	t.Helper()
	var m map[string]any
	if err := json.Unmarshal(b, &m); err != nil {
		t.Fatalf("bad json %s: %v", b, err)
	}
	return m
}

func TestFacesDisabledReturns404(t *testing.T) {
	e := newEnv(t)
	alice := e.login("alice")
	for _, req := range [][2]string{{"GET", "/people"}, {"GET", "/people/1"}, {"GET", "/people/1/thumb"}, {"PATCH", "/people/1"}, {"POST", "/people/1/merge"},
		{"GET", "/media/1/faces"}, {"PATCH", "/faces/1"}, {"POST", "/admin/faces/reindex"}, {"GET", "/search?personId=1"}} {
		if code, b := alice.do(req[0], req[1], map[string]any{}, nil); code != 404 {
			t.Fatalf("%s %s: %d %s", req[0], req[1], code, b)
		}
	}
	_, b := alice.do("GET", "/meta/info", nil, nil)
	if f := jsonOf(t, b)["features"].(map[string]any); f["faces"] != false {
		t.Fatalf("features %v", f)
	}
	_, b = alice.do("GET", "/admin/status", nil, nil)
	if f := jsonOf(t, b)["faces"].(map[string]any); f["enabled"] != false || f["queue"] != float64(0) {
		t.Fatalf("status faces %v", f)
	}
	id := e.insertMedia("users/alice/a.jpg", nil, nil)
	_, b = alice.do("GET", fmt.Sprintf("/media/%d", id), nil, nil)
	if d := jsonOf(t, b); d["faces"] == nil || len(d["faces"].([]any)) != 0 {
		t.Fatalf("detail faces must be []: %s", b)
	}
}

func TestPeopleEndpointsAccessControl(t *testing.T) {
	e := newEnv(t)
	fs := &faces.Service{DB: e.srv.DB, Client: faces.NewClient("http://127.0.0.1:1", "0123456789abcdef"), Log: slog.New(slog.NewTextHandler(io.Discard, nil)),
		StateDir: e.srv.Cfg.StateDir, Threshold: 0.4, MinCluster: 3, Workers: 1, Access: e.srv.FacesAccess}
	fs.Init()
	e.srv.Faces = fs
	alice, bob := e.login("alice"), e.login("bob")
	r := rand.New(rand.NewSource(21))
	ca, cb, cs := randUnit(r, nil, 1), randUnit(r, nil, 1), randUnit(r, nil, 1)

	var aliceMedia, aliceFaces, bobMedia, bobFaces, sharedMedia []int64
	for i := 0; i < 4; i++ {
		m := e.insertMedia(fmt.Sprintf("users/alice/a%d.jpg", i), nil, nil)
		aliceMedia = append(aliceMedia, m)
		aliceFaces = append(aliceFaces, e.insertFace(m, randUnit(r, ca, 0.02)))
	}
	for i := 0; i < 3; i++ {
		m := e.insertMedia(fmt.Sprintf("users/bob/b%d.jpg", i), nil, nil)
		bobMedia = append(bobMedia, m)
		bobFaces = append(bobFaces, e.insertFace(m, randUnit(r, cb, 0.02)))
	}
	for i := 0; i < 3; i++ {
		m := e.insertMedia(fmt.Sprintf("shared/Family/s%d.jpg", i), nil, nil)
		sharedMedia = append(sharedMedia, m)
		e.insertFace(m, randUnit(r, cs, 0.02))
	}

	people := func(c *client) []any {
		code, b := c.do("GET", "/people?hidden=true", nil, nil)
		if code != 200 {
			t.Fatalf("people: %d %s", code, b)
		}
		return jsonOf(t, b)["people"].([]any)
	}
	// Alice is admin: personal group + the shared one. Bob: only his own (closed shared space).
	ap, bp := people(alice), people(bob)
	if len(ap) != 2 || len(bp) != 1 {
		t.Fatalf("alice %d bob %d people: %v / %v", len(ap), len(bp), ap, bp)
	}
	bobPerson := bp[0].(map[string]any)
	if bobPerson["faceCount"] != float64(3) {
		t.Fatalf("bob person %v", bobPerson)
	}
	var alicePerson map[string]any
	for _, p := range ap {
		if p.(map[string]any)["faceCount"] == float64(4) {
			alicePerson = p.(map[string]any)
		}
	}
	if alicePerson == nil {
		t.Fatalf("alice people %v", ap)
	}
	aid := fmt.Sprint(int64(alicePerson["id"].(float64)))
	bid := fmt.Sprint(int64(bobPerson["id"].(float64)))

	// Bob can never reach Alice's person, faces or media, in any way.
	for _, req := range [][3]string{
		{"GET", "/people/" + aid, ""}, {"GET", "/people/" + aid + "/thumb", ""}, {"PATCH", "/people/" + aid, `{"name":"x"}`},
		{"POST", "/people/" + bid + "/merge", `{"sourceIds":[` + aid + `]}`},
		{"GET", fmt.Sprintf("/media/%d/faces", aliceMedia[0]), ""},
		{"PATCH", fmt.Sprintf("/faces/%d", aliceFaces[0]), `{"newPersonName":"Hacked"}`},
		{"PATCH", fmt.Sprintf("/faces/%d", aliceFaces[0]), `{"personId":` + bid + `}`},
		{"GET", "/search?personId=" + aid, ""},
		{"GET", fmt.Sprintf("/media/%d/faces", sharedMedia[0]), ""},
	} {
		var body any
		if req[2] != "" {
			body = json.RawMessage(req[2])
		}
		if code, b := bob.do(req[0], req[1], body, nil); code != 404 {
			t.Fatalf("bob %s %s: %d %s (want 404)", req[0], req[1], code, b)
		}
	}
	// Bob cannot assign his own person to Alice's face either (face media inaccessible): done above (404).
	// Bob's detail of his own media shows only his faces.
	_, b := bob.do("GET", fmt.Sprintf("/media/%d", bobMedia[0]), nil, nil)
	fl := jsonOf(t, b)["faces"].([]any)
	if len(fl) != 1 || fl[0].(map[string]any)["personId"] != bobPerson["id"] {
		t.Fatalf("bob detail faces: %s", b)
	}
	_ = bobFaces

	// Alice: rename, hide, search by person, person media, merge.
	if code, b := alice.do("PATCH", "/people/"+aid, map[string]any{"name": "Maria"}, nil); code != 200 || jsonOf(t, b)["name"] != "Maria" {
		t.Fatalf("rename: %d %s", code, b)
	}
	code, b := alice.do("GET", "/search?personId="+aid, nil, nil)
	if code != 200 || jsonOf(t, b)["total"] != float64(4) {
		t.Fatalf("search personId: %d %s", code, b)
	}
	code, b = alice.do("GET", "/people/"+aid, nil, nil)
	if code != 200 || len(jsonOf(t, b)["media"].([]any)) != 4 {
		t.Fatalf("person media: %d %s", code, b)
	}
	// Order and albums: oldest first is the reverse of the default; with albums=1 every item lists
	// the albums it is in.
	ids := func(q string) []float64 {
		code, b := alice.do("GET", "/people/"+aid+q, nil, nil)
		if code != 200 {
			t.Fatalf("person %s: %d %s", q, code, b)
		}
		var out []float64
		for _, m := range jsonOf(t, b)["media"].([]any) {
			out = append(out, m.(map[string]any)["id"].(float64))
		}
		return out
	}
	desc, asc := ids(""), ids("?order=asc")
	for i := range desc {
		if desc[i] != asc[len(asc)-1-i] {
			t.Fatalf("order: desc %v asc %v", desc, asc)
		}
	}
	if code, _ := alice.do("GET", "/people/"+aid+"?order=random", nil, nil); code != 400 {
		t.Fatalf("bad order: %d", code)
	}
	if code, b := alice.do("POST", "/albums", map[string]any{"name": "Summer", "mediaIds": []int64{aliceMedia[2]}}, nil); code != 201 {
		t.Fatalf("album: %d %s", code, b)
	}
	code, b = alice.do("GET", "/people/"+aid+"?albums=1", nil, nil)
	al, _ := jsonOf(t, b)["albums"].(map[string]any)
	if code != 200 || len(al) != 4 {
		t.Fatalf("albums: %d %s", code, b)
	}
	if in := al[fmt.Sprint(aliceMedia[2])].([]any); len(in) != 1 || in[0].(map[string]any)["name"] != "Summer" {
		t.Fatalf("albums of the item: %s", b)
	}
	if in := al[fmt.Sprint(aliceMedia[1])].([]any); len(in) != 0 {
		t.Fatalf("an item in no album: %s", b)
	}
	code, b = alice.do("GET", fmt.Sprintf("/media/%d", aliceMedia[1]), nil, nil)
	d := jsonOf(t, b)
	if f := d["faces"].([]any)[0].(map[string]any); f["personName"] != "Maria" {
		t.Fatalf("detail faces: %s", b)
	}
	code, b = alice.do("GET", fmt.Sprintf("/media/%d/faces", aliceMedia[1]), nil, nil)
	if code != 200 || !strings.Contains(string(b), `"personName":"Maria"`) {
		t.Fatalf("media faces: %d %s", code, b)
	}
	// Single face to a new person, then merge back.
	code, b = alice.do("PATCH", fmt.Sprintf("/faces/%d", aliceFaces[0]), map[string]any{"newPersonName": "Ivan"}, nil)
	if code != 200 || jsonOf(t, b)["personName"] != "Ivan" {
		t.Fatalf("new person from face: %d %s", code, b)
	}
	ivanID := int64(jsonOf(t, b)["personId"].(float64))
	ap = people(alice)
	if len(ap) != 3 {
		t.Fatalf("want 3 people, got %v", ap)
	}
	code, b = alice.do("POST", "/people/"+aid+"/merge", map[string]any{"sourceIds": []int64{ivanID}}, nil)
	if code != 200 || jsonOf(t, b)["faceCount"] != float64(4) {
		t.Fatalf("merge: %d %s", code, b)
	}
	// Unassign a face.
	code, b = alice.do("PATCH", fmt.Sprintf("/faces/%d", aliceFaces[1]), json.RawMessage(`{"personId":null}`), nil)
	if code != 200 || jsonOf(t, b)["personId"] != nil {
		t.Fatalf("unassign: %d %s", code, b)
	}
	// Validation.
	for _, body := range []string{`{"name":"\u0001"}`, `{"name":5}`, `{"coverFaceId":0}`, `{"hidden":"yes"}`} {
		if code, _ := alice.do("PATCH", "/people/"+aid, json.RawMessage(body), nil); code != 400 {
			t.Fatalf("patch %s: %d", body, code)
		}
	}
	if code, _ := alice.do("PATCH", fmt.Sprintf("/faces/%d", aliceFaces[0]), json.RawMessage(`{}`), nil); code != 400 {
		t.Fatalf("empty face patch: %d", code)
	}
	if code, _ := alice.do("POST", "/admin/faces/reindex", nil, nil); code != 202 {
		t.Fatalf("reindex: %d", code)
	}
	if code, _ := bob.do("POST", "/admin/faces/reindex", nil, nil); code != 403 {
		t.Fatalf("reindex by non-admin: %d", code)
	}
	_, b = alice.do("GET", "/admin/status", nil, nil)
	if f := jsonOf(t, b)["faces"].(map[string]any); f["enabled"] != true {
		t.Fatalf("status %v", f)
	}
	_, b = alice.do("GET", "/meta/info", nil, nil)
	if f := jsonOf(t, b)["features"].(map[string]any); f["faces"] != true {
		t.Fatalf("features %v", f)
	}

	// Granting Bob read on the shared folder makes the shared person appear for him lazily,
	// without any explicit notification (the access signature changed).
	e.srv.DB.W.Exec(`INSERT INTO shared_rules(path,subject_type,subject_id,rights) VALUES('shared','user',?,1)`, 2)
	e.srv.invalidateACL()
	if bp = people(bob); len(bp) != 2 {
		t.Fatalf("bob after grant: %v", bp)
	}
	// Revoking removes it again from the listing immediately.
	e.srv.DB.W.Exec(`DELETE FROM shared_rules`)
	e.srv.invalidateACL()
	if bp = people(bob); len(bp) != 1 {
		t.Fatalf("bob after revoke: %v", bp)
	}
}

func TestPeopleListPagesAndNamed(t *testing.T) {
	e := newEnv(t)
	fs := &faces.Service{DB: e.srv.DB, Client: faces.NewClient("http://127.0.0.1:1", "0123456789abcdef"), Log: slog.New(slog.NewTextHandler(io.Discard, nil)),
		StateDir: e.srv.Cfg.StateDir, Threshold: 0.4, MinCluster: 3, Workers: 1, Access: e.srv.FacesAccess}
	fs.Init()
	e.srv.Faces = fs
	alice := e.login("alice")
	r := rand.New(rand.NewSource(5))
	// three people with 5, 4 and 3 photos
	for p, n := range []int{5, 4, 3} {
		c := randUnit(r, nil, 1)
		for i := 0; i < n; i++ {
			m := e.insertMedia(fmt.Sprintf("users/alice/p%d-%d.jpg", p, i), nil, nil)
			e.insertFace(m, randUnit(r, c, 0.02))
		}
	}
	list := func(q string) (map[string]any, []map[string]any) {
		code, b := alice.do("GET", "/people"+q, nil, nil)
		if code != 200 {
			t.Fatalf("%s: %d %s", q, code, b)
		}
		d := jsonOf(t, b)
		var out []map[string]any
		for _, p := range d["people"].([]any) {
			out = append(out, p.(map[string]any))
		}
		return d, out
	}
	d, all := list("")
	if len(all) != 3 || d["total"] != float64(3) || d["unnamed"] != float64(3) {
		t.Fatalf("all: %v", d)
	}
	// name the smallest one: named people come first
	smallest := all[2]["id"].(float64)
	if code, b := alice.do("PATCH", fmt.Sprintf("/people/%d", int64(smallest)), map[string]any{"name": "Zoe"}, nil); code != 200 {
		t.Fatalf("rename: %d %s", code, b)
	}
	d, named := list("?named=true")
	if len(named) != 1 || named[0]["name"] != "Zoe" || d["total"] != float64(1) || d["unnamed"] != float64(2) {
		t.Fatalf("named: %v", d)
	}
	d, page := list("?limit=1&offset=1")
	if len(page) != 1 || page[0]["faceCount"] != float64(5) || d["total"] != float64(3) {
		t.Fatalf("page 2: %v", d)
	}
	if _, page = list("?limit=2&offset=5"); len(page) != 0 {
		t.Fatalf("past the end: %v", page)
	}
}

func TestPeopleSimilarAndNotSame(t *testing.T) {
	e := newEnv(t)
	fs := &faces.Service{DB: e.srv.DB, Client: faces.NewClient("http://127.0.0.1:1", "0123456789abcdef"), Log: slog.New(slog.NewTextHandler(io.Discard, nil)),
		StateDir: e.srv.Cfg.StateDir, Threshold: 0.9, MinCluster: 3, Workers: 1, Access: e.srv.FacesAccess}
	fs.Init()
	e.srv.Faces = fs
	alice, bob := e.login("alice"), e.login("bob")
	r := rand.New(rand.NewSource(9))
	c1 := randUnit(r, nil, 1)
	c2 := randUnit(r, c1, 0.1) // about 0.65 similar to c1: kept apart at 0.9, suggested
	c3 := randUnit(r, nil, 1)  // unrelated
	for p, c := range [][]float32{c1, c2, c3} {
		for i := 0; i < 4; i++ {
			m := e.insertMedia(fmt.Sprintf("users/alice/s%d-%d.jpg", p, i), nil, nil)
			e.insertFace(m, randUnit(r, c, 0.005))
		}
	}
	code, b := alice.do("GET", "/people", nil, nil)
	if code != 200 {
		t.Fatalf("people: %d %s", code, b)
	}
	people := jsonOf(t, b)["people"].([]any)
	if len(people) != 3 {
		t.Fatalf("want 3 people, got %s", b)
	}
	// people of equal size: find who is who through the similar lists
	ids := []int64{}
	for _, p := range people {
		ids = append(ids, int64(p.(map[string]any)["id"].(float64)))
	}
	similar := func(id int64) []map[string]any {
		code, b := alice.do("GET", fmt.Sprintf("/people/%d/similar", id), nil, nil)
		if code != 200 {
			t.Fatalf("similar: %d %s", code, b)
		}
		var out []map[string]any
		for _, p := range jsonOf(t, b)["people"].([]any) {
			out = append(out, p.(map[string]any))
		}
		return out
	}
	pairs := 0
	var a, other int64
	for _, id := range ids {
		s := similar(id)
		if len(s) > 1 {
			t.Fatalf("person %d: only one suggestion expected: %v", id, s)
		}
		if len(s) == 1 {
			pairs++
			a, other = id, int64(s[0]["id"].(float64))
			if sim := s[0]["similarity"].(float64); sim < 0.5 || sim > 0.85 {
				t.Fatalf("similarity %v", sim)
			}
		}
	}
	if pairs != 2 {
		t.Fatalf("the two close people must suggest each other, got %d", pairs)
	}
	// bob cannot see alice's people
	if code, _ := bob.do("POST", fmt.Sprintf("/people/%d/not-same", a), map[string]any{"personId": other}, nil); code != 404 {
		t.Fatalf("bob not-same: %d", code)
	}
	if code, b := alice.do("POST", fmt.Sprintf("/people/%d/not-same", a), map[string]any{"personId": other}, nil); code != 204 {
		t.Fatalf("not-same: %d %s", code, b)
	}
	if s := similar(a); len(s) != 0 {
		t.Fatalf("still suggested after not-same: %v", s)
	}
	if s := similar(other); len(s) != 0 {
		t.Fatalf("still suggested the other way: %v", s)
	}
	if code, _ := alice.do("POST", fmt.Sprintf("/people/%d/not-same", a), map[string]any{"personId": a}, nil); code != 400 {
		t.Fatalf("self not-same: %d", code)
	}
}
