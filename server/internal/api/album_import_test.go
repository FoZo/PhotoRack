package api

import (
	"encoding/json"
	"fmt"
	"strings"
	"testing"
)

func synoLine(album int64, name string, item int64, major bool, folder, file string, size int) string {
	b, _ := json.Marshal(map[string]any{"album": album, "name": name, "owner": "joro", "created": 1700000000, "item": item, "major": major, "folder": folder, "file": file, "size": size})
	return string(b)
}

func TestAlbumsImportSynology(t *testing.T) {
	e := newEnv(t)
	alice, bob := e.login("alice"), e.login("bob")
	for _, p := range []string{"/personal/ImpTrips", "/personal/ImpTrips/Rome", "/personal/ImpOther"} {
		alice.mustJSON("POST", "/fs/mkdir", map[string]any{"path": p}, 201)
	}
	size := func(name string) int { return len(jpegBytes()) + len(name) }
	rome := e.uploadID(alice, "/personal/ImpTrips/Rome", "IMG_1.jpg")
	other := e.uploadID(alice, "/personal/ImpOther", "IMG_1.jpg")
	edited := e.uploadID(alice, "/personal/ImpTrips/Rome", "edited.jpg")
	moved := e.uploadID(alice, "/personal/ImpOther", "moved.jpg")
	e.uploadID(bob, "/personal", "bobs.jpg")

	export := strings.Join([]string{
		synoLine(7, "Rome \"2024\"", 1, true, "/ImpTrips/Rome", "IMG_1.JPG", size("IMG_1.jpg")), // two of that name and size: the folder decides
		synoLine(7, "Rome \"2024\"", 1, false, "/ImpTrips/Rome", "IMG_1.mov", 5),                // the second file of a live photo is no photo of its own
		synoLine(7, "Rome \"2024\"", 2, true, "/ImpTrips/Rome", "edited.jpg", 1),                // other size, same folder
		synoLine(7, "Rome \"2024\"", 3, true, "/Old/Place", "moved.jpg", size("moved.jpg")),     // other folder, same size
		synoLine(7, "Rome \"2024\"", 4, true, "/", "bobs.jpg", size("bobs.jpg")),                // not alice's
		synoLine(7, "Rome \"2024\"", 5, true, "/Old", "edited.jpg", 1),                          // neither folder nor size
		synoLine(9, "Rome \"2024\"", 6, true, "/ImpOther", "moved.jpg", 1),                      // another album of the same name
		synoLine(12, "Gone", 8, true, "/", "gone.jpg", 9),
		"",
	}, "\n")
	post := func(c *client, q, body string, want int) []any {
		t.Helper()
		code, b := c.do("POST", "/albums/import"+q, []byte(body), nil)
		if code != want {
			t.Fatalf("import%s = %d: %s", q, code, b)
		}
		l, _ := jm(b)["albums"].([]any)
		return l
	}
	row := func(l []any, i int) string {
		m := l[i].(map[string]any)
		return strings.TrimSpace(fmt.Sprintln(m["id"], m["name"], m["items"], m["found"], m["exists"], m["added"], m["missing"]))
	}
	check := func(l []any, want ...string) {
		t.Helper()
		if len(l) != len(want) {
			t.Fatalf("%d albums: %v", len(l), l)
		}
		for i := range want {
			if g := row(l, i); g != want[i] {
				t.Errorf("album %d:\n got %s\nwant %s", i, g, want[i])
			}
		}
	}
	check(post(alice, "", export, 200),
		`7 Rome "2024" 5 3 false 0 [/bobs.jpg /Old/edited.jpg]`,
		`9 Rome "2024" (2) 1 1 false 0 []`,
		`12 Gone 1 0 false 0 [/gone.jpg]`)
	if _, b := alice.do("GET", "/albums", nil, nil); string(b) != "[]\n" && string(b) != "[]" {
		t.Fatalf("the preview created something: %s", b)
	}

	res := post(alice, "?albums=7,12", export, 200)
	check(res, `7 Rome "2024" 5 3 false 3 [/bobs.jpg /Old/edited.jpg]`, `12 Gone 1 0 false 0 [/gone.jpg]`)
	id := int64(res[0].(map[string]any)["albumId"].(float64))
	got := map[int64]bool{}
	alb := alice.mustJSON("GET", fmt.Sprintf("/albums/%d", id), nil, 200)
	for _, m := range alb["media"].([]any) {
		got[int64(m.(map[string]any)["id"].(float64))] = true
	}
	if len(got) != 3 || !got[rome] || !got[edited] || !got[moved] || got[other] {
		t.Fatalf("media %v, want %d %d %d", got, rome, edited, moved)
	}
	if c := alb["album"].(map[string]any)["createdAt"].(string); !strings.HasPrefix(c, "2023-11-14") {
		t.Errorf("created %s", c)
	}

	// Again: nothing twice, and an empty album is not made.
	check(post(alice, "?albums=7,12", export, 200), `7 Rome "2024" 5 3 true 0 [/bobs.jpg /Old/edited.jpg]`, `12 Gone 1 0 false 0 [/gone.jpg]`)
	// Another user finds only their own files.
	check(post(bob, "?albums=7", export, 200), `7 Rome "2024" 5 1 false 1 [/ImpTrips/Rome/IMG_1.JPG /ImpTrips/Rome/edited.jpg /Old/Place/moved.jpg /Old/edited.jpg]`)

	for _, bad := range []string{"", "hello", `{"album":1}`, `[1]`} {
		post(alice, "", bad, 400)
	}
	post(alice, "?albums=x", export, 400)
}

func TestAlbumsImportForAnotherUser(t *testing.T) {
	e := newEnv(t)
	alice, bob := e.login("alice"), e.login("bob")
	id := e.uploadID(bob, "/personal", "forbob.jpg")
	e.uploadID(alice, "/personal", "notbobs.jpg")
	bobID := int64(bob.mustJSON("GET", "/auth/me", nil, 200)["user"].(map[string]any)["id"].(float64))
	export := synoLine(3, "Bobs", 1, true, "/", "forbob.jpg", len(jpegBytes())+len("forbob.jpg")) + "\n" +
		synoLine(3, "Bobs", 2, true, "/", "notbobs.jpg", len(jpegBytes())+len("notbobs.jpg"))
	q := fmt.Sprintf("?albums=3&user=%d", bobID)

	// The flag alone is not enough, it has to be effective.
	for _, on := range []bool{false, true} {
		e.setFull("alice", on, false)
		if code, b := alice.do("POST", "/albums/import"+q, []byte(export), nil); code != 403 {
			t.Fatalf("flag %v: %d %s", on, code, b)
		}
	}
	e.setFull("alice", true, true)
	if code, _ := alice.do("POST", "/albums/import?user=99999", []byte(export), nil); code != 404 {
		t.Fatalf("unknown user: %d", code)
	}
	code, b := alice.do("POST", "/albums/import"+q, []byte(export), nil)
	if code != 200 {
		t.Fatalf("import: %d %s", code, b)
	}
	r := jm(b)["albums"].([]any)[0].(map[string]any)
	// Only what bob can open goes in, although alice can open both.
	if r["found"] != 1.0 || r["added"] != 1.0 {
		t.Fatalf("result %v", r)
	}
	alb := bob.mustJSON("GET", fmt.Sprintf("/albums/%d", int64(r["albumId"].(float64))), nil, 200)
	if m := alb["media"].([]any); len(m) != 1 || int64(m[0].(map[string]any)["id"].(float64)) != id {
		t.Fatalf("bob's album: %v", alb)
	}
	if _, b := alice.do("GET", "/albums", nil, nil); strings.Contains(string(b), "Bobs") {
		t.Fatalf("the album is alice's: %s", b)
	}
	var detail string
	if err := e.srv.DB.R.QueryRow(`SELECT details FROM audit WHERE action='album_create' ORDER BY id DESC LIMIT 1`).Scan(&detail); err != nil || detail != "Bobs (for bob)" {
		t.Fatalf("audit %q %v", detail, err)
	}
}
