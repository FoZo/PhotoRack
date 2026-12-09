package api

import (
	"fmt"
	"io"
	"net/http"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"
)

func TestSharesToUsersAndGroups(t *testing.T) {
	e := newEnv(t)
	alice, bob := e.login("alice"), e.login("bob")
	carol := e.addUser("carol")
	bobID, carolID := e.userID("bob"), e.userID("carol")
	alice.mustJSON("POST", "/fs/mkdir", map[string]any{"path": "/personal/Trip"}, 201)
	e.uploadID(alice, "/personal/Trip", "t.jpg")
	// Validation.
	for _, body := range []map[string]any{
		{"path": "/personal/Trip", "username": "bob", "rights": []string{"read", "share"}},
		{"path": "/personal/Trip", "username": "bob", "rights": []string{}},
		{"path": "/personal/Trip", "username": "bob", "rights": []string{"create"}[:0]},
		{"path": "/personal/Trip", "username": "bob", "groupId": 1, "rights": []string{"read"}},
		{"path": "/personal/Trip", "rights": []string{"read"}},
		{"path": "/personal/Trip", "username": "alice", "rights": []string{"read"}},
		{"path": "/personal/Trip", "groupId": 99, "rights": []string{"read"}},
	} {
		if code, _ := alice.do("POST", "/shares", body, nil); code != 400 {
			t.Errorf("invalid share accepted: %v (%d)", body, code)
		}
	}
	// A user share and a group share (Everyone), the owner never receives her own share.
	us := alice.mustJSON("POST", "/shares", map[string]any{"path": "/personal/Trip", "username": "bob", "rights": []string{"read", "create"}}, 201)
	if us["granteeType"] != "user" || us["granteeGroup"] != nil || us["grantee"].(map[string]any)["username"] != "bob" {
		t.Fatalf("share: %v", us)
	}
	gs := alice.mustJSON("POST", "/shares", map[string]any{"path": "/personal/Trip", "groupId": 1, "rights": []string{"read"}}, 201)
	if gs["granteeType"] != "group" || gs["grantee"] != nil || gs["granteeGroup"].(map[string]any)["name"] != "Everyone" {
		t.Fatalf("group share: %v", gs)
	}
	_, b := alice.do("GET", "/shares/received", nil, nil)
	if strings.TrimSpace(string(b)) != "[]" {
		t.Fatalf("owner received her own share: %s", b)
	}
	var recv []any
	_, b = carol.do("GET", "/shares/received", nil, nil)
	recv = jmList(b)
	if len(recv) != 1 || recv[0].(map[string]any)["viaGroup"].(map[string]any)["name"] != "Everyone" || recv[0].(map[string]any)["permission"] != "read" {
		t.Fatalf("carol received: %s", b)
	}
	_, b = bob.do("GET", "/shares/received", nil, nil)
	if len(jmList(b)) != 2 {
		t.Fatalf("bob receives user and group share: %s", b)
	}
	// Rights are enforced per share.
	gid := int64(gs["id"].(float64))
	uid := int64(us["id"].(float64))
	_ = gid
	if code, _ := carol.do("POST", "/fs/mkdir", map[string]any{"path": fmt.Sprintf("/with-me/%d/sub", gid)}, nil); code != 403 {
		t.Fatalf("read-only group member mkdir = %d", code)
	}
	if code, _ := bob.do("POST", "/fs/mkdir", map[string]any{"path": fmt.Sprintf("/with-me/%d/sub", uid)}, nil); code != 201 {
		t.Fatalf("create share mkdir = %d", code)
	}
	if code, _ := bob.do("POST", "/fs/delete", map[string]any{"paths": []string{fmt.Sprintf("/with-me/%d/t.jpg", uid)}}, nil); code != 403 {
		t.Fatalf("delete without right = %d", code)
	}
	// Patch rights; recipients cannot create public links of someone else's folder.
	alice.mustJSON("PATCH", fmt.Sprintf("/shares/%d", uid), map[string]any{"rights": []string{"read", "create", "edit", "move", "delete"}}, 200)
	if code, _ := bob.do("POST", "/links", map[string]any{"path": fmt.Sprintf("/with-me/%d/t.jpg", uid)}, nil); code != 403 {
		t.Fatalf("link on received folder = %d", code)
	}
	if code, b := alice.do("PATCH", fmt.Sprintf("/shares/%d", uid), map[string]any{"rights": []string{"read", "share"}}, nil); code != 400 {
		t.Fatalf("patch with share right = %d %s", code, b)
	}
	// Group shares follow current membership.
	g := alice.mustJSON("POST", "/admin/groups", map[string]any{"name": "Team"}, 201)
	tid := int64(g["id"].(float64))
	alice.mustJSON("POST", "/shares", map[string]any{"path": "/personal/Trip", "groupId": tid, "rights": []string{"read", "move"}}, 201)
	n := func(c *client) int { _, b := c.do("GET", "/shares/received", nil, nil); return len(jmList(b)) }
	before := n(carol)
	alice.mustJSON("PATCH", fmt.Sprintf("/admin/groups/%d", tid), map[string]any{"memberIds": []int64{carolID}}, 200)
	if n(carol) != before+1 {
		t.Fatal("new member did not receive group share")
	}
	alice.mustJSON("PATCH", fmt.Sprintf("/admin/groups/%d", tid), map[string]any{"memberIds": []int64{bobID}}, 200)
	if n(carol) != before {
		t.Fatal("removed member kept group share")
	}
	// Owner in the group: still no self-share.
	alice.mustJSON("PATCH", fmt.Sprintf("/admin/groups/%d", tid), map[string]any{"memberIds": []int64{1}}, 200)
	if n(alice) != 0 {
		t.Fatal("owner received own group share")
	}
	if code, _ := alice.do("DELETE", fmt.Sprintf("/shares/%d", uid), nil, nil); code != 204 {
		t.Fatal("delete share")
	}
	// Shares list.
	_, b = alice.do("GET", "/shares", nil, nil)
	if len(jmList(b)) != 2 {
		t.Fatalf("shares list: %s", b)
	}
}

func jmList(b []byte) []any {
	var l []any
	jsonUnmarshalBytes(b, &l)
	return l
}

func TestPublicLinkOwnerRecheck(t *testing.T) {
	e := newEnv(t)
	admin := e.login("alice")
	bob := e.login("bob")
	bobID := e.userID("bob")
	e.mkShared(admin, "/shared/L")
	id := e.uploadID(admin, "/shared/L", "l.jpg")
	admin.putRules(rule("/shared/L", "user", bobID, "read", "share"))
	lk := bob.mustJSON("POST", "/links", map[string]any{"path": "/shared/L"}, 201)
	token := lk["token"].(string)
	get := func() int {
		c, _ := (&client{e: e}).do("GET", "/public/"+token, nil, nil)
		return c
	}
	orig := func() int {
		c, _ := (&client{e: e}).do("GET", fmt.Sprintf("/public/%s/media/%d/original", token, id), nil, nil)
		return c
	}
	if get() != 200 || orig() != 200 {
		t.Fatalf("link must work: %d %d", get(), orig())
	}
	// Share right removed -> 404 at every access.
	admin.putRules(rule("/shared/L", "user", bobID, "read"))
	if get() != 404 || orig() != 404 {
		t.Fatalf("link after share right removed: %d %d", get(), orig())
	}
	admin.putRules(rule("/shared/L", "user", bobID, "read", "share"))
	if get() != 200 {
		t.Fatal("link should work again")
	}
	// Owner disabled -> 404.
	admin.mustJSON("PATCH", fmt.Sprintf("/admin/users/%d", bobID), map[string]any{"disabled": true}, 200)
	if get() != 404 {
		t.Fatalf("link of disabled owner = %d", get())
	}
	admin.mustJSON("PATCH", fmt.Sprintf("/admin/users/%d", bobID), map[string]any{"disabled": false}, 200)
	if get() != 200 {
		t.Fatal("link after re-enable")
	}
	// Owner deleted -> link gone.
	admin.do("DELETE", fmt.Sprintf("/admin/users/%d", bobID), nil, nil)
	if get() != 404 {
		t.Fatalf("link of deleted owner = %d", get())
	}
	// Personal links keep working (owner holds all rights on personal space).
	admin.mustJSON("POST", "/fs/mkdir", map[string]any{"path": "/personal/P"}, 201)
	pl := admin.mustJSON("POST", "/links", map[string]any{"path": "/personal/P"}, 201)
	if c, _ := (&client{e: e}).do("GET", "/public/"+pl["token"].(string), nil, nil); c != 200 {
		t.Fatalf("personal link = %d", c)
	}
}

func TestPathMaintenance(t *testing.T) {
	e := newEnv(t)
	admin := e.login("alice")
	bob := e.login("bob")
	bobID := e.userID("bob")
	e.mkShared(admin, "/shared/Old")
	e.mkShared(admin, "/shared/Old/Sub")
	e.mkShared(admin, "/shared/Dest")
	e.uploadID(admin, "/shared/Old/Sub", "s.jpg")
	admin.putRules(rule("/shared/Old", "user", bobID, "read"), rule("/shared/Old/Sub", "user", bobID, "read", "delete"))
	lk := admin.mustJSON("POST", "/links", map[string]any{"path": "/shared/Old/Sub"}, 201)
	admin.mustJSON("POST", "/fs/rename", map[string]any{"path": "/shared/Old", "newName": "New"}, 200)
	paths := func() string {
		var sb strings.Builder
		for _, x := range e.currentRules(admin) {
			sb.WriteString(x["path"].(string) + ";")
		}
		return sb.String()
	}
	if got := paths(); got != "/shared/New;/shared/New/Sub;" {
		t.Fatalf("rules after rename: %s", got)
	}
	var lp string
	e.srv.DB.R.QueryRow(`SELECT path FROM links WHERE id=?`, lk["id"]).Scan(&lp)
	if lp != "shared/New/Sub" {
		t.Fatalf("link path after rename: %s", lp)
	}
	if code, _ := bob.do("GET", "/browse?path=/shared/New/Sub", nil, nil); code != 200 {
		t.Fatalf("bob access after rename = %d", code)
	}
	// Move within the shared space keeps rules, ids and media rows.
	var idBefore int64
	e.srv.DB.R.QueryRow(`SELECT id FROM media WHERE name='s.jpg'`).Scan(&idBefore)
	admin.mustJSON("POST", "/fs/move", map[string]any{"paths": []string{"/shared/New"}, "destination": "/shared/Dest"}, 200)
	if got := paths(); got != "/shared/Dest/New;/shared/Dest/New/Sub;" {
		t.Fatalf("rules after move: %s", got)
	}
	var idAfter int64
	e.srv.DB.R.QueryRow(`SELECT id FROM media WHERE name='s.jpg'`).Scan(&idAfter)
	if idAfter != idBefore || idAfter == 0 {
		t.Fatalf("media id changed by move: %d -> %d", idBefore, idAfter)
	}
	// Personal share paths follow a rename.
	admin.mustJSON("POST", "/fs/mkdir", map[string]any{"path": "/personal/A"}, 201)
	admin.mustJSON("POST", "/shares", map[string]any{"path": "/personal/A", "username": "bob", "rights": []string{"read"}}, 201)
	admin.mustJSON("POST", "/fs/rename", map[string]any{"path": "/personal/A", "newName": "B"}, 200)
	var sp string
	e.srv.DB.R.QueryRow(`SELECT path FROM shares`).Scan(&sp)
	if sp != "users/alice/B" {
		t.Fatalf("share path after rename: %s", sp)
	}
	// Moving a shared folder out of the shared space drops its rules.
	admin.mustJSON("POST", "/fs/move", map[string]any{"paths": []string{"/shared/Dest/New"}, "destination": "/personal"}, 200)
	if got := paths(); got != "" {
		t.Fatalf("rules after leaving the shared space: %q", got)
	}
}

func TestAlbums(t *testing.T) {
	e := newEnv(t)
	alice, bob := e.login("alice"), e.login("bob")
	carol := e.addUser("carol")
	bobID := e.userID("bob")
	m1 := e.uploadID(alice, "/personal", "one.jpg")
	m2 := e.uploadID(alice, "/personal", "two.jpg")
	bobOwn := e.uploadID(bob, "/personal", "bobs.jpg")

	alb := alice.mustJSON("POST", "/albums", map[string]any{"name": "Best", "mediaIds": []int64{m1, m2, 99999, bobOwn}}, 201)
	aid := int64(alb["id"].(float64))
	if alb["itemCount"].(float64) != 2 || alb["permission"] != "owner" || alb["coverId"] == nil || alb["startDate"] == nil || alb["shared"] != false {
		t.Fatalf("album: %v", alb)
	}
	ap := fmt.Sprintf("/albums/%d", aid)
	if code, _ := bob.do("GET", ap, nil, nil); code != 404 {
		t.Fatalf("stranger album = %d", code)
	}
	// Before sharing bob cannot reach the media.
	if code, _ := bob.do("GET", fmt.Sprintf("/media/%d", m1), nil, nil); code != 404 {
		t.Fatalf("media before album share = %d", code)
	}
	if code, _ := alice.do("POST", ap+"/shares", map[string]any{"username": "bob", "permission": "admin"}, nil); code != 400 {
		t.Fatalf("bad album permission = %d", code)
	}
	sh := alice.mustJSON("POST", ap+"/shares", map[string]any{"username": "bob", "permission": "read"}, 201)
	shid := int64(sh["id"].(float64))
	// Read access to exactly the album media, path null, no folder operations.
	d := bob.mustJSON("GET", fmt.Sprintf("/media/%d", m1), nil, 200)
	if d["path"] != nil || d["folderPath"] != nil || d["permission"] != "read" || len(d["albums"].([]any)) != 1 {
		t.Fatalf("album-only detail: %v", d)
	}
	for _, p := range []string{"/original", "/playback"} {
		code, _ := bob.do("GET", fmt.Sprintf("/media/%d%s", m1, p), nil, nil)
		if code == 404 || code == 403 {
			t.Fatalf("album-only %s = %d", p, code)
		}
	}
	if code, _ := bob.do("GET", fmt.Sprintf("/media/%d/thumb/sm", m1), nil, nil); code == 404 || code == 403 {
		t.Fatalf("album-only thumb = %d", code)
	}
	if code, _ := bob.do("PUT", fmt.Sprintf("/media/%d/favorite", m1), nil, nil); code != 204 {
		t.Fatalf("album-only favorite = %d", code)
	}
	if code, _ := bob.do("PATCH", fmt.Sprintf("/media/%d", m1), map[string]any{"takenAt": "2020-01-01T00:00:00Z"}, nil); code != 404 {
		t.Fatalf("album-only patch = %d", code)
	}
	if code, _ := bob.do("POST", fmt.Sprintf("/media/%d/edit", m1), map[string]any{"saveMode": "copy", "ops": []any{map[string]any{"op": "rotate", "degrees": 90}}}, nil); code != 403 {
		t.Fatalf("album-only edit = %d", code)
	}
	for _, p := range []string{"/personal/one.jpg", "/with-me/1"} {
		if code, _ := bob.do("POST", "/fs/download", map[string]any{"paths": []string{p}}, nil); code == 200 {
			t.Fatalf("folder op through album: %s", p)
		}
	}
	if _, b := bob.do("GET", "/search?q=one", nil, nil); strings.Contains(string(b), "one.jpg") {
		t.Fatalf("album media leaked into search: %s", b)
	}
	res := bob.mustJSON("GET", ap, nil, 200)
	if res["total"].(float64) != 2 || res["media"].([]any)[0].(map[string]any)["path"] != nil || res["album"].(map[string]any)["permission"] != "read" {
		t.Fatalf("album view: %v", res)
	}
	// Read-only grantee cannot modify.
	if code, _ := bob.do("POST", ap+"/items", map[string]any{"mediaIds": []int64{bobOwn}}, nil); code != 403 {
		t.Fatalf("read grantee add = %d", code)
	}
	if code, _ := bob.do("PATCH", ap, map[string]any{"name": "x"}, nil); code != 403 {
		t.Fatalf("read grantee rename = %d", code)
	}
	if code, _ := bob.do("DELETE", ap, nil, nil); code != 403 {
		t.Fatalf("grantee delete = %d", code)
	}
	if code, _ := bob.do("GET", ap+"/shares", nil, nil); code != 403 {
		t.Fatalf("grantee list shares = %d", code)
	}
	// Download as zip.
	code, dl := bob.do("POST", "/fs/download", map[string]any{"albumId": aid}, nil)
	if code != 200 || !strings.Contains(bob.fetchRaw(jm(dl)["url"].(string)), "one.jpg") {
		t.Fatalf("album zip: %d %s", code, dl)
	}
	// Write grantee: add own media, remove items, rename.
	alice.mustJSON("PATCH", fmt.Sprintf("%s/shares/%d", ap, shid), map[string]any{"permission": "write"}, 200)
	// The album owner cannot read bob's personal file, so adding it is refused.
	if r := bob.mustJSON("POST", ap+"/items", map[string]any{"mediaIds": []int64{bobOwn, m1}}, 200); r["added"].(float64) != 0 {
		t.Fatalf("added: %v", r)
	}
	// A file both can read can be added.
	e.mkShared(alice, "/shared/S")
	shID := e.uploadID(alice, "/shared/S", "sh.jpg")
	alice.putRules(rule("/shared/S", "user", bobID, "read"))
	if r := bob.mustJSON("POST", ap+"/items", map[string]any{"mediaIds": []int64{shID}}, 200); r["added"].(float64) != 1 {
		t.Fatalf("added shared: %v", r)
	}
	if r := bob.mustJSON("GET", ap, nil, 200); r["total"].(float64) != 3 {
		t.Fatalf("total after add: %v", r)
	}
	bob.mustJSON("PATCH", ap, map[string]any{"name": "Renamed", "coverId": m2}, 200)
	a2 := alice.mustJSON("GET", ap, nil, 200)["album"].(map[string]any)
	if a2["name"] != "Renamed" || int64(a2["coverId"].(float64)) != m2 || a2["shared"] != true {
		t.Fatalf("album after patch: %v", a2)
	}
	if code, _ := bob.do("PATCH", ap, map[string]any{"coverId": 123456}, nil); code != 400 {
		t.Fatalf("cover not in album = %d", code)
	}
	if r := bob.mustJSON("POST", ap+"/items/remove", map[string]any{"mediaIds": []int64{shID}}, 200); r["removed"].(float64) != 1 {
		t.Fatalf("removed: %v", r)
	}
	// Group share, lists.
	alice.mustJSON("POST", ap+"/shares", map[string]any{"groupId": 1, "permission": "read"}, 201)
	if _, b := carol.do("GET", "/albums?scope=shared", nil, nil); !strings.Contains(string(b), "Renamed") {
		t.Fatalf("group album not listed: %s", b)
	}
	if _, b := carol.do("GET", "/albums?scope=mine", nil, nil); strings.TrimSpace(string(b)) != "[]" {
		t.Fatalf("mine scope: %s", b)
	}
	if code, _ := carol.do("GET", fmt.Sprintf("/media/%d", m2), nil, nil); code != 200 {
		t.Fatalf("group member media = %d", code)
	}
	if code, _ := alice.do("DELETE", fmt.Sprintf("%s/shares/%d", ap, shid), nil, nil); code != 204 {
		t.Fatal("delete album share")
	}

	// Public album link.
	lk := alice.mustJSON("POST", "/links", map[string]any{"albumId": aid}, 201)
	if lk["albumId"].(float64) != float64(aid) || lk["path"] != nil {
		t.Fatalf("album link: %v", lk)
	}
	if code, _ := bob.do("POST", "/links", map[string]any{"albumId": aid}, nil); code != 404 {
		t.Fatalf("non-owner album link = %d", code)
	}
	if code, _ := alice.do("POST", "/links", map[string]any{"albumId": aid, "path": "/personal"}, nil); code != 400 {
		t.Fatalf("both path and albumId = %d", code)
	}
	tok := lk["token"].(string)
	anon := &client{e: e}
	info := anon.mustJSON("GET", "/public/"+tok, nil, 200)
	br := info["browse"].(map[string]any)
	if info["isAlbum"] != true || len(br["media"].([]any)) != 2 || len(br["folders"].([]any)) != 0 || br["media"].([]any)[0].(map[string]any)["path"] != nil {
		t.Fatalf("public album: %v", info)
	}
	anon.mustJSON("GET", "/public/"+tok+"/browse?path=/", nil, 200)
	if code, _ := anon.do("GET", "/public/"+tok+"/browse?path=/x", nil, nil); code != 404 {
		t.Fatalf("album sub path = %d", code)
	}
	if code, _ := anon.do("GET", fmt.Sprintf("/public/%s/media/%d/original", tok, m1), nil, nil); code != 200 {
		t.Fatalf("public album original = %d", code)
	}
	if code, _ := anon.do("GET", fmt.Sprintf("/public/%s/media/%d/original", tok, bobOwn), nil, nil); code != 404 {
		t.Fatalf("media outside album via link = %d", code)
	}
	if code, _ := anon.do("POST", "/public/"+tok+"/download", map[string]any{"paths": []string{}}, nil); code != 200 {
		t.Fatalf("public album download = %d", code)
	}
	// Owner gone -> link dead.
	e.srv.DB.W.Exec(`UPDATE users SET disabled=1 WHERE username='alice'`)
	if code, _ := anon.do("GET", "/public/"+tok, nil, nil); code != 404 {
		t.Fatalf("album link of disabled owner = %d", code)
	}
	e.srv.DB.W.Exec(`UPDATE users SET disabled=0 WHERE username='alice'`)

	// A file removed from disk (through the API) disappears from the album; ids survive moves.
	alice.mustJSON("POST", "/fs/mkdir", map[string]any{"path": "/personal/Moved"}, 201)
	alice.mustJSON("POST", "/fs/move", map[string]any{"paths": []string{"/personal/one.jpg"}, "destination": "/personal/Moved"}, 200)
	alice.mustJSON("POST", "/fs/rename", map[string]any{"path": "/personal/Moved/one.jpg", "newName": "uno.jpg"}, 200)
	res = alice.mustJSON("GET", ap, nil, 200)
	if res["total"].(float64) != 2 {
		t.Fatalf("album lost items after move/rename: %v", res)
	}
	alice.mustJSON("POST", "/fs/delete", map[string]any{"paths": []string{"/personal/two.jpg"}}, 200)
	res = alice.mustJSON("GET", ap, nil, 200)
	if res["total"].(float64) != 1 || res["album"].(map[string]any)["itemCount"].(float64) != 1 {
		t.Fatalf("album kept deleted media: %v", res)
	}
	e.srv.Jobs.Maintain(t.Context())
	var n int
	e.srv.DB.R.QueryRow(`SELECT COUNT(*) FROM album_items WHERE media_id=?`, m2).Scan(&n)
	if n != 0 {
		t.Fatal("orphan album item not purged")
	}
	// Deleting the album keeps files; its links go away.
	alice.do("DELETE", ap, nil, nil)
	if code, _ := anon.do("GET", "/public/"+tok, nil, nil); code != 404 {
		t.Fatalf("link of deleted album = %d", code)
	}
	if _, err := os.Stat(filepath.Join(e.root, "users/alice/Moved/uno.jpg")); err != nil {
		t.Fatal("album delete touched files")
	}
}

func TestAlbumLosesAccessWhenOwnerLosesFolder(t *testing.T) {
	e := newEnv(t)
	admin := e.login("alice")
	bob := e.addUser("bobby")
	carol := e.addUser("carol")
	bobID := e.userID("bobby")
	e.mkShared(admin, "/shared/Pics")
	id := e.uploadID(admin, "/shared/Pics", "p.jpg")
	admin.putRules(rule("/shared/Pics", "user", bobID, "read", "share"))
	alb := bob.mustJSON("POST", "/albums", map[string]any{"name": "mine", "mediaIds": []int64{id}}, 201)
	bob.mustJSON("POST", fmt.Sprintf("/albums/%v/shares", alb["id"]), map[string]any{"username": "carol", "permission": "read"}, 201)
	if code, _ := carol.do("GET", fmt.Sprintf("/media/%d", id), nil, nil); code != 200 {
		t.Fatalf("grantee access = %d", code)
	}
	admin.putRules() // admin revokes bob's folder access
	if code, _ := carol.do("GET", fmt.Sprintf("/media/%d", id), nil, nil); code != 404 {
		t.Fatalf("grantee keeps access after the owner lost the folder: %d", code)
	}
	if r := bob.mustJSON("GET", fmt.Sprintf("/albums/%v", alb["id"]), nil, 200); r["total"].(float64) != 0 {
		t.Fatalf("owner still sees revoked media: %v", r)
	}
}

// Album shares and public album links only expose items whose folder the album owner may
// share (share right); read-only content in the owner's private album stays private.
func TestAlbumSharingRequiresShareRight(t *testing.T) {
	e := newEnv(t)
	admin := e.login("alice")
	bob := e.addUser("bobby")
	carol := e.addUser("carol")
	anon := &client{e: e}
	bobID := e.userID("bobby")
	e.mkShared(admin, "/shared/Pics")
	id := e.uploadID(admin, "/shared/Pics", "p.jpg")
	admin.putRules(rule("/shared/Pics", "user", bobID, "read"))
	alb := bob.mustJSON("POST", "/albums", map[string]any{"name": "mine", "mediaIds": []int64{id}}, 201)
	ap := fmt.Sprintf("/albums/%v", alb["id"])
	if r := bob.mustJSON("GET", ap, nil, 200); r["total"].(float64) != 1 {
		t.Fatalf("owner should see the item: %v", r)
	}
	bob.mustJSON("POST", ap+"/shares", map[string]any{"username": "carol", "permission": "read"}, 201)
	if code, _ := carol.do("GET", fmt.Sprintf("/media/%d", id), nil, nil); code != 404 {
		t.Fatalf("grantee reaches a read-only item through an album: %d", code)
	}
	if r := carol.mustJSON("GET", ap, nil, 200); r["total"].(float64) != 0 {
		t.Fatalf("grantee sees read-only item: %v", r)
	}
	link := bob.mustJSON("POST", "/links", map[string]any{"albumId": alb["id"]}, 201)
	tok := link["token"].(string)
	if tok == "" {
		tok = link["url"].(string)
	}
	_, b := anon.do("GET", "/public/"+tok, nil, nil)
	if strings.Contains(string(b), "p.jpg") {
		t.Fatalf("public album link exposes read-only item: %s", b)
	}
	if code, _ := anon.do("GET", fmt.Sprintf("/public/%s/media/%d/original", tok, id), nil, nil); code != 404 {
		t.Fatalf("public original of read-only item = %d", code)
	}
	admin.putRules(rule("/shared/Pics", "user", bobID, "read", "share"))
	if r := carol.mustJSON("GET", ap, nil, 200); r["total"].(float64) != 1 {
		t.Fatalf("grantee should see the item once the owner may share it: %v", r)
	}
}

func TestAppDownload(t *testing.T) {
	e := newEnv(t)
	dir := t.TempDir()
	e.srv.Cfg.AppDir = dir
	e.srv.Cfg.IOSAppURL = "https://testflight.apple.com/join/x"
	anon := &client{e: e}
	info := anon.mustJSON("GET", "/meta/app", nil, 200)
	if info["android"].(map[string]any)["available"] != false || info["ios"].(map[string]any)["url"] != "https://testflight.apple.com/join/x" {
		t.Fatalf("no apk: %v", info)
	}
	// The pre-rename download URL redirects to the new one.
	noFollow := &http.Client{CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse }}
	if resp, err := noFollow.Get(e.ts.URL + "/download/photofolder.apk"); err != nil || resp.StatusCode != 301 || resp.Header.Get("Location") != "/download/photorack.apk" {
		t.Fatalf("legacy apk route: %v %v", resp, err)
	}
	get := func(hdr map[string]string) (*http.Response, []byte) {
		req, _ := http.NewRequest("GET", e.ts.URL+"/download/photorack.apk", nil)
		for k, v := range hdr {
			req.Header.Set(k, v)
		}
		resp, err := http.DefaultClient.Do(req)
		if err != nil {
			t.Fatal(err)
		}
		defer resp.Body.Close()
		b, _ := io.ReadAll(resp.Body)
		return resp, b
	}
	if resp, _ := get(nil); resp.StatusCode != 404 {
		t.Fatalf("missing apk = %d", resp.StatusCode)
	}
	apk := []byte("PK-fake-apk-0123456789")
	os.WriteFile(filepath.Join(dir, "photorack.apk"), apk, 0o644)
	os.WriteFile(filepath.Join(dir, "photorack.apk.json"), []byte(`{"version":"1.2.0","versionCode":12}`), 0o644)
	a := anon.mustJSON("GET", "/meta/app", nil, 200)["android"].(map[string]any)
	sha1 := a["sha256"].(string)
	if a["available"] != true || a["version"] != "1.2.0" || a["versionCode"].(float64) != 12 || a["size"].(float64) != float64(len(apk)) || len(sha1) != 64 || a["url"] != "/download/photorack.apk" {
		t.Fatalf("apk info: %v", a)
	}
	resp, body := get(nil)
	if resp.StatusCode != 200 || string(body) != string(apk) || resp.Header.Get("Content-Type") != "application/vnd.android.package-archive" || !strings.HasPrefix(resp.Header.Get("Content-Disposition"), "attachment") {
		t.Fatalf("download: %d %q %v", resp.StatusCode, body, resp.Header)
	}
	resp, body = get(map[string]string{"Range": "bytes=3-6"})
	if resp.StatusCode != 206 || string(body) != string(apk[3:7]) {
		t.Fatalf("range: %d %q", resp.StatusCode, body)
	}
	// File changes -> hash recomputed.
	os.WriteFile(filepath.Join(dir, "photorack.apk"), append(apk, 'x'), 0o644)
	future := time.Now().Add(time.Minute)
	os.Chtimes(filepath.Join(dir, "photorack.apk"), future, future)
	a = anon.mustJSON("GET", "/meta/app", nil, 200)["android"].(map[string]any)
	if a["sha256"].(string) == sha1 || a["size"].(float64) != float64(len(apk)+1) {
		t.Fatalf("hash not refreshed: %v", a)
	}
	// Broken version file does not break the endpoint.
	os.WriteFile(filepath.Join(dir, "photorack.apk.json"), []byte(`{nope`), 0o644)
	a = anon.mustJSON("GET", "/meta/app", nil, 200)["android"].(map[string]any)
	if a["available"] != true || a["version"] != nil {
		t.Fatalf("broken version file: %v", a)
	}
	if i := anon.mustJSON("GET", "/meta/info", nil, 200); i["features"] == nil {
		t.Fatalf("features missing: %v", i)
	}
}

func TestSessionsOrderAndErrorCodes(t *testing.T) {
	e := newEnv(t)
	a1 := e.login("alice")
	time.Sleep(10 * time.Millisecond)
	a2 := e.login("alice")
	_ = a1
	_, b := a1.do("GET", "/auth/sessions", nil, nil)
	l := jmList(b)
	if len(l) != 2 || l[0].(map[string]any)["current"] != true {
		t.Fatalf("current session must come first: %s", b)
	}
	_, b = a2.do("GET", "/auth/sessions", nil, nil)
	if jmList(b)[0].(map[string]any)["current"] != true {
		t.Fatalf("current first for second client: %s", b)
	}
	// Expired sessions are hidden and purged.
	e.srv.DB.W.Exec(`UPDATE sessions SET expires_at=1 WHERE id=?`, l[1].(map[string]any)["id"])
	_, b = a1.do("GET", "/auth/sessions", nil, nil)
	if len(jmList(b)) != 1 {
		t.Fatalf("expired session listed: %s", b)
	}
	e.srv.Jobs.Maintain(t.Context())
	var n int
	e.srv.DB.R.QueryRow(`SELECT COUNT(*) FROM sessions WHERE expires_at=1`).Scan(&n)
	if n != 0 {
		t.Fatal("expired session not purged")
	}
	// Every error body has a code.
	for _, c := range []struct {
		method, path string
		body         any
	}{
		{"GET", "/nope", nil}, {"DELETE", "/browse", nil}, {"GET", "/browse?path=/personal/..", nil},
		{"GET", "/media/abc", nil}, {"POST", "/fs/mkdir", []byte("{")}, {"GET", "/admin/users", nil},
	} {
		cl := e.login("bob")
		code, b := cl.do(c.method, c.path, c.body, nil)
		if code < 400 {
			t.Fatalf("%s %s = %d", c.method, c.path, code)
		}
		if em, ok := jm(b)["error"].(map[string]any); !ok || em["code"] == nil || em["code"] == "" {
			t.Fatalf("%s %s error without code: %s", c.method, c.path, b)
		}
	}
	if code, b := (&client{e: e}).do("GET", "/browse", nil, nil); code != 401 || !strings.Contains(string(b), `"code":"unauthorized"`) {
		t.Fatalf("anonymous: %d %s", code, b)
	}
}
