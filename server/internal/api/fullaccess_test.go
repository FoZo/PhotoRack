package api

import (
	"fmt"
	"io"
	"log/slog"
	"math/rand"
	"strings"
	"testing"
	"time"

	"photorack/internal/faces"
)

// setFull sets the flag and the TOTP state of a user directly in the database.
func (e *env) setFull(name string, flag, totp bool) {
	e.t.Helper()
	b := func(v bool) int {
		if v {
			return 1
		}
		return 0
	}
	if _, err := e.srv.DB.W.Exec(`UPDATE users SET full_access=?, totp_enabled=? WHERE username=?`, b(flag), b(totp), name); err != nil {
		e.t.Fatal(err)
	}
}

func (e *env) auditCount(action, target string) int {
	var n int
	e.srv.DB.R.QueryRow(`SELECT COUNT(*) FROM audit WHERE action=? AND target=?`, action, target).Scan(&n)
	return n
}

func folderPaths(m map[string]any) []string {
	var out []string
	for _, f := range m["folders"].([]any) {
		out = append(out, f.(map[string]any)["path"].(string))
	}
	return out
}

func contains(l []string, s string) bool {
	for _, x := range l {
		if x == s {
			return true
		}
	}
	return false
}

func TestFullAccessDormantWithoutTOTP(t *testing.T) {
	e := newEnv(t)
	alice := e.login("alice")
	e.setFull("alice", true, false)
	me := alice.mustJSON("GET", "/auth/me", nil, 200)
	u := me["user"].(map[string]any)
	if u["fullAccess"] != true || u["fullAccessActive"] != false {
		t.Fatalf("me: %v", u)
	}
	if code, _ := alice.do("GET", "/browse?path=/users", nil, nil); code != 404 {
		t.Fatalf("/users while dormant: %d", code)
	}
	if code, _ := alice.do("GET", "/browse?path=/users/bob", nil, nil); code != 404 {
		t.Fatalf("/users/bob while dormant: %d", code)
	}
	root := alice.mustJSON("GET", "/browse?path=/", nil, 200)
	if contains(folderPaths(root), "/users") {
		t.Fatal("root must not list /users while dormant")
	}
	if code, _ := alice.do("GET", "/timeline/buckets?scope=library", nil, nil); code != 403 {
		t.Fatalf("scope=library while dormant: %d", code)
	}
	e.setFull("alice", true, true)
	alice.mustJSON("GET", "/browse?path=/users", nil, 200)
	if u = alice.mustJSON("GET", "/auth/me", nil, 200)["user"].(map[string]any); u["fullAccessActive"] != true {
		t.Fatalf("me: %v", u)
	}
	// A TOTP-enabled user without the flag is not full access either.
	e.setFull("alice", false, true)
	if code, _ := alice.do("GET", "/browse?path=/users", nil, nil); code != 404 {
		t.Fatalf("/users without flag: %d", code)
	}
}

func TestFullAccessBrowseUsers(t *testing.T) {
	e := newEnv(t)
	alice, bob := e.login("alice"), e.login("bob")
	e.setFull("alice", true, true)
	e.uploadID(bob, "/personal", "b1.jpg")
	e.uploadID(alice, "/personal", "a1.jpg")

	root := alice.mustJSON("GET", "/browse?path=/", nil, 200)
	if !contains(folderPaths(root), "/users") || !contains(folderPaths(root), "/personal") {
		t.Fatalf("root folders: %v", folderPaths(root))
	}
	list := alice.mustJSON("GET", "/browse?path=/users", nil, 200)
	if p := folderPaths(list); !contains(p, "/users/alice") || !contains(p, "/users/bob") {
		t.Fatalf("users: %v", p)
	}
	b := alice.mustJSON("GET", "/browse?path=/users/bob", nil, 200)
	media := b["media"].([]any)
	if len(media) != 1 || media[0].(map[string]any)["path"] != "/users/bob/b1.jpg" {
		t.Fatalf("bob listing: %v", b)
	}
	if media[0].(map[string]any)["permission"] != "write" || b["permission"] != "write" {
		t.Fatalf("rights: %v", b)
	}
	// Own space stays /personal.
	own := alice.mustJSON("GET", "/browse?path=/personal", nil, 200)
	if own["media"].([]any)[0].(map[string]any)["path"] != "/personal/a1.jpg" {
		t.Fatalf("personal: %v", own)
	}
	// Everyone else gets 404 for /users.
	for _, c := range []*client{bob, e.addUser("carol")} {
		if code, _ := c.do("GET", "/browse?path=/users", nil, nil); code != 404 {
			t.Fatalf("/users for plain user: %d", code)
		}
		if code, _ := c.do("GET", "/browse?path=/users/alice", nil, nil); code != 404 {
			t.Fatalf("/users/alice for plain user: %d", code)
		}
	}
	// Filesystem operations in another user's space.
	alice.mustJSON("POST", "/fs/mkdir", map[string]any{"path": "/users/bob/Made"}, 201)
	if code, _ := alice.do("POST", "/fs/rename", map[string]any{"path": "/users/bob", "newName": "x"}, nil); code != 403 {
		t.Fatalf("renaming a user root: %d", code)
	}
	code, out := alice.upload("/users/bob/Made", "up.jpg", jpegBytes(), nil)
	if code != 200 || out["status"] != "done" || out["media"].(map[string]any)["path"] != "/users/bob/Made/up.jpg" {
		t.Fatalf("upload into other space: %d %v", code, out)
	}
	if _, err := e.srv.Res.Abs("users/bob/Made/up.jpg", "users/bob"); err != nil {
		t.Fatal(err)
	}
}

func TestFullAccessCrossUserMedia(t *testing.T) {
	e := newEnv(t)
	alice, bob := e.login("alice"), e.login("bob")
	id := e.uploadID(bob, "/personal", "secret.jpg")
	path := func(c *client, suffix string) int {
		code, _ := c.do("GET", fmt.Sprintf("/media/%d%s", id, suffix), nil, nil)
		return code
	}
	// Alice is a plain admin first (flag without TOTP is dormant too).
	e.setFull("alice", true, false)
	for _, s := range []string{"", "/original", "/thumb/sm", "/faces"} {
		if code := path(alice, s); code != 404 {
			t.Fatalf("dormant %q: %d", s, code)
		}
	}
	if code, _ := alice.do("PUT", fmt.Sprintf("/media/%d/favorite", id), nil, nil); code != 404 {
		t.Fatalf("dormant favorite: %d", code)
	}
	e.setFull("alice", true, true)
	d := alice.mustJSON("GET", fmt.Sprintf("/media/%d", id), nil, 200)
	if d["path"] != "/users/bob/secret.jpg" || d["permission"] != "write" {
		t.Fatalf("detail: %v", d)
	}
	if code := path(alice, "/original"); code != 200 {
		t.Fatalf("original: %d", code)
	}
	if code, _ := alice.do("PUT", fmt.Sprintf("/media/%d/favorite", id), nil, nil); code != 200 && code != 204 {
		t.Fatalf("favorite: %d", code)
	}
	if code, _ := alice.do("PATCH", fmt.Sprintf("/media/%d", id), map[string]any{"takenAt": "2020-01-02T03:04:05Z"}, nil); denied(code) { // 415 = no exiftool here
		t.Fatalf("patch: %d", code)
	}
	// Another plain user stays locked out.
	carol := e.addUser("carol")
	if code := path(carol, "/original"); code != 404 {
		t.Fatalf("carol: %d", code)
	}
	// Albums: a full-access owner can add foreign media.
	alb := alice.mustJSON("POST", "/albums", map[string]any{"name": "mix"}, 201)
	aid := int64(alb["id"].(float64))
	alice.mustJSON("POST", fmt.Sprintf("/albums/%d/items", aid), map[string]any{"mediaIds": []int64{id}}, 200)
	got := alice.mustJSON("GET", fmt.Sprintf("/albums/%d", aid), nil, 200)
	if got["album"].(map[string]any)["itemCount"] != float64(1) {
		t.Fatalf("album: %v", got)
	}
	// Trash: deleting through /users and seeing/restoring other users' trash.
	alice.mustJSON("POST", "/fs/delete", map[string]any{"paths": []string{"/users/bob/secret.jpg"}}, 200)
	tr := alice.mustJSON("GET", "/trash", nil, 200)["items"].([]any)
	if len(tr) != 1 || tr[0].(map[string]any)["originalPath"] != "/users/bob/secret.jpg" {
		t.Fatalf("alice trash: %v", tr)
	}
	if b := bob.mustJSON("GET", "/trash", nil, 200)["items"].([]any); len(b) != 1 {
		t.Fatalf("owner sees own trash: %v", b)
	}
	if c := carol.mustJSON("GET", "/trash", nil, 200)["items"].([]any); len(c) != 0 {
		t.Fatalf("carol trash: %v", c)
	}
	alice.mustJSON("POST", "/trash/restore", map[string]any{"ids": []string{tr[0].(map[string]any)["id"].(string)}}, 200)
	if b := bob.mustJSON("GET", "/browse?path=/personal", nil, 200)["media"].([]any); len(b) != 1 {
		t.Fatalf("restored file missing for owner: %v", b)
	}
}

func TestFullAccessLibraryScope(t *testing.T) {
	e := newEnv(t)
	alice, bob := e.login("alice"), e.login("bob")
	e.setFull("alice", true, true)
	e.insertMedia("users/alice/a.jpg", nil, nil)
	lat, lon := 42.7, 23.3
	e.insertMedia("users/bob/b.jpg", &lat, &lon)
	e.insertMedia("shared/Family/s.jpg", nil, nil)
	count := func(c *client, path string) (int, int) {
		code, b := c.do("GET", path, nil, nil)
		if code != 200 {
			return code, 0
		}
		m := jm(b)
		if v, ok := m["media"]; ok {
			return code, len(v.([]any))
		}
		if v, ok := m["points"]; ok {
			return code, len(v.([]any))
		}
		if _, ok := m["countries"]; ok {
			return code, 0
		}
		n := 0
		for _, x := range m["buckets"].([]any) {
			n += int(x.(map[string]any)["count"].(float64))
		}
		return code, n
	}
	// Admin sees shared space in "all"; the library adds bob's space.
	if _, n := count(alice, "/search"); n != 2 {
		t.Fatalf("all: %d", n)
	}
	if code, n := count(alice, "/search?scope=library"); code != 200 || n != 3 {
		t.Fatalf("library search: %d %d", code, n)
	}
	if _, n := count(alice, "/timeline/buckets?scope=library"); n != 3 {
		t.Fatalf("library buckets: %d", n)
	}
	if _, n := count(alice, "/map?scope=library"); n != 1 {
		t.Fatalf("library map: %d", n)
	}
	if _, n := count(alice, "/map"); n != 0 {
		t.Fatalf("all map: %d", n)
	}
	for _, p := range []string{"/search", "/timeline/buckets", "/map", "/places", "/timeline?month=1970-01"} {
		sep := "?"
		if strings.Contains(p, "?") {
			sep = "&"
		}
		if code, _ := count(bob, p+sep+"scope=library"); code != 403 {
			t.Fatalf("%s as plain user: %d", p, code)
		}
		if code, _ := count(alice, p+sep+"scope=library"); code != 200 {
			t.Fatalf("%s as full access: %d", p, code)
		}
	}
	if code, _ := alice.do("GET", "/people?scope=library", nil, nil); code != 404 { // ML service not configured
		t.Fatalf("people library without faces: %d", code)
	}
}

func TestFullAccessPatchRules(t *testing.T) {
	e := newEnv(t)
	alice, bob := e.login("alice"), e.login("bob")
	e.srv.DB.W.Exec(`UPDATE users SET is_admin=1 WHERE username='bob'`)
	bobID, aliceID := e.userID("bob"), e.userID("alice")
	patch := func(c *client, id int64, v bool) (int, map[string]any) {
		code, b := c.do("PATCH", fmt.Sprintf("/admin/users/%d", id), map[string]any{"fullAccess": v}, nil)
		return code, jm(b)
	}
	// Nobody has the flag, or a dormant holder: 403.
	if code, _ := patch(alice, bobID, true); code != 403 {
		t.Fatalf("no flag: %d", code)
	}
	e.setFull("alice", true, false)
	if code, _ := patch(alice, bobID, true); code != 403 {
		t.Fatalf("dormant caller: %d", code)
	}
	e.setFull("alice", true, true)
	code, u := patch(alice, bobID, true)
	if code != 200 || u["fullAccess"] != true || u["fullAccessActive"] != false {
		t.Fatalf("grant: %d %v", code, u)
	}
	if e.auditCount("full_access_granted", "bob") != 1 {
		t.Fatal("grant not audited")
	}
	// Bob is dormant (no TOTP) and cannot change it.
	if code, _ := patch(bob, aliceID, false); code != 403 {
		t.Fatalf("dormant bob: %d", code)
	}
	// Other fields work without the flag being involved.
	if code, _ := bob.do("PATCH", fmt.Sprintf("/admin/users/%d", aliceID), map[string]any{"displayName": "Al"}, nil); code != 200 {
		t.Fatalf("plain patch: %d", code)
	}
	// Alice removes herself (bob still has it), then bob (effective) cannot remove the last one.
	if code, _ := patch(alice, aliceID, false); code != 200 {
		t.Fatalf("revoke self: %d", code)
	}
	if e.auditCount("full_access_revoked", "alice") != 1 {
		t.Fatal("revoke not audited")
	}
	e.setFull("bob", true, true)
	if code, _ := patch(bob, bobID, false); code != 409 {
		t.Fatalf("last account: %d", code)
	}
	if code, _ := bob.do("DELETE", fmt.Sprintf("/admin/users/%d", bobID), nil, nil); code != 409 {
		t.Fatalf("delete self: %d", code)
	}
	if code, _ := bob.do("PATCH", fmt.Sprintf("/admin/users/%d", bobID), map[string]any{"disabled": true}, nil); code != 409 {
		t.Fatalf("disable last: %d", code)
	}
	// Invalid value.
	if code, _ := bob.do("PATCH", fmt.Sprintf("/admin/users/%d", aliceID), map[string]any{"fullAccess": "yes"}, nil); code != 400 {
		t.Fatalf("bad value: %d", code)
	}
}

func TestFullAccessPrivacyEndpoint(t *testing.T) {
	e := newEnv(t)
	e.setFull("alice", true, false)
	bob := e.login("bob")
	check := func(active bool) {
		l := bob.mustJSON("GET", "/meta/privacy", nil, 200)["fullAccessUsers"].([]any)
		if len(l) != 1 {
			t.Fatalf("list: %v", l)
		}
		u := l[0].(map[string]any)
		if u["username"] != "alice" || u["active"] != active {
			t.Fatalf("entry: %v", u)
		}
	}
	check(false)
	e.setFull("alice", true, true)
	check(true)
	if code, _ := (&client{e: e}).do("GET", "/meta/privacy", nil, nil); code != 401 {
		t.Fatalf("anonymous: %d", code)
	}
}

func TestPrivateSpaceAuditThrottle(t *testing.T) {
	e := newEnv(t)
	now := time.Unix(1_800_000_000, 0)
	e.srv.now = func() time.Time { return now }
	bob := e.login("bob")
	id := e.uploadID(bob, "/personal", "x.jpg")
	alice, alice2 := e.login("alice"), e.login("alice")
	e.setFull("alice", true, true)
	alice.mustJSON("GET", "/browse?path=/users/bob", nil, 200)
	alice.mustJSON("GET", "/browse?path=/users/bob", nil, 200)
	alice.do("GET", fmt.Sprintf("/media/%d/original", id), nil, nil)
	if n := e.auditCount("private_space_access", "bob"); n != 1 {
		t.Fatalf("expected one entry within the hour, got %d", n)
	}
	// Browsing the own space or the shared space is not logged.
	alice.mustJSON("GET", "/browse?path=/users/alice", nil, 200)
	alice.mustJSON("GET", "/browse?path=/personal", nil, 200)
	if n := e.auditCount("private_space_access", "alice"); n != 0 {
		t.Fatalf("own space logged: %d", n)
	}
	// A second session counts separately.
	alice2.mustJSON("GET", "/browse?path=/users/bob", nil, 200)
	if n := e.auditCount("private_space_access", "bob"); n != 2 {
		t.Fatalf("second session: %d", n)
	}
	now = now.Add(61 * time.Minute)
	alice.do("GET", fmt.Sprintf("/media/%d/original", id), nil, nil)
	alice.mustJSON("GET", "/browse?path=/users/bob", nil, 200)
	if n := e.auditCount("private_space_access", "bob"); n != 3 {
		t.Fatalf("after the window: %d", n)
	}
}

func TestPublicLinkNeedsFullAccess(t *testing.T) {
	e := newEnv(t)
	alice, bob := e.login("alice"), e.login("bob")
	e.setFull("alice", true, true)
	e.uploadID(bob, "/personal", "pic.jpg")
	// A plain user cannot link someone else's folder.
	if code, _ := bob.do("POST", "/links", map[string]any{"path": "/users/alice"}, nil); code != 404 {
		t.Fatalf("plain user link: %d", code)
	}
	l := alice.mustJSON("POST", "/links", map[string]any{"path": "/users/bob"}, 201)
	if l["path"] != "/users/bob" {
		t.Fatalf("link: %v", l)
	}
	tok := l["token"].(string)
	anon := &client{e: e}
	if code, b := anon.do("GET", "/public/"+tok+"/browse", nil, nil); code != 200 || !strings.Contains(string(b), "pic.jpg") {
		t.Fatalf("public browse: %d %s", code, b)
	}
	// Losing 2FA (dormant) kills the link; regaining it revives it.
	e.setFull("alice", true, false)
	if code, _ := anon.do("GET", "/public/"+tok+"/browse", nil, nil); code != 404 {
		t.Fatalf("link after losing 2FA: %d", code)
	}
	e.setFull("alice", true, true)
	if code, _ := anon.do("GET", "/public/"+tok+"/browse", nil, nil); code != 200 {
		t.Fatalf("link after regaining: %d", code)
	}
	e.setFull("alice", false, true)
	if code, _ := anon.do("GET", "/public/"+tok+"/browse", nil, nil); code != 404 {
		t.Fatalf("link after revoke: %d", code)
	}
}

func TestFullAccessPeopleLibraryScope(t *testing.T) {
	e := newEnv(t)
	fs := &faces.Service{DB: e.srv.DB, Client: faces.NewClient("http://127.0.0.1:1", "0123456789abcdef"), Log: slog.New(slog.NewTextHandler(io.Discard, nil)),
		StateDir: e.srv.Cfg.StateDir, Threshold: 0.4, MinCluster: 3, Workers: 1, Access: e.srv.FacesAccess}
	fs.Init()
	e.srv.Faces = fs
	alice, bob := e.login("alice"), e.login("bob")
	e.setFull("alice", true, true)
	r := rand.New(rand.NewSource(5))
	cb := randUnit(r, nil, 1)
	for i := 0; i < 3; i++ {
		m := e.insertMedia(fmt.Sprintf("users/bob/b%d.jpg", i), nil, nil)
		e.insertFace(m, randUnit(r, cb, 0.02))
	}
	list := func(c *client, q string) (int, int) {
		code, b := c.do("GET", "/people"+q, nil, nil)
		if code != 200 {
			return code, 0
		}
		return code, len(jsonOf(t, b)["people"].([]any))
	}
	if code, n := list(alice, ""); code != 200 || n != 0 {
		t.Fatalf("default scope: %d %d", code, n)
	}
	code, n := list(alice, "?scope=library")
	if code != 200 || n != 1 {
		t.Fatalf("library scope: %d %d", code, n)
	}
	if code, _ := list(bob, "?scope=library"); code != 403 {
		t.Fatalf("plain user library scope: %d", code)
	}
	if code, n := list(bob, ""); code != 200 || n != 1 {
		t.Fatalf("bob own people: %d %d", code, n)
	}
	// The person found in the library stays reachable by id (thumb 404 only because no crop exists).
	_, b := alice.do("GET", "/people?scope=library", nil, nil)
	pid := int64(jsonOf(t, b)["people"].([]any)[0].(map[string]any)["id"].(float64))
	if code, _ := alice.do("PATCH", fmt.Sprintf("/people/%d", pid), map[string]any{"name": "Bobby"}, nil); code != 200 {
		t.Fatalf("rename: %d", code)
	}
}
