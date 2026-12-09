package api

import (
	"fmt"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func (c *client) mkdir(p string) {
	c.e.t.Helper()
	if code, b := c.do("POST", "/fs/mkdir", map[string]any{"path": p}, nil); code != 201 && code != 409 {
		c.e.t.Fatalf("mkdir %s: %d %s", p, code, b)
	}
}

func favFolderPaths(c *client) []string {
	c.e.t.Helper()
	var out []string
	for _, f := range c.mustJSON("GET", "/favorites", nil, 200)["folders"].([]any) {
		out = append(out, f.(map[string]any)["path"].(string))
	}
	return out
}

func hasStr(l []string, s string) bool {
	for _, x := range l {
		if x == s {
			return true
		}
	}
	return false
}

func browseFav(c *client, p, name string) bool {
	c.e.t.Helper()
	for _, f := range c.mustJSON("GET", "/browse?path="+p, nil, 200)["folders"].([]any) {
		m := f.(map[string]any)
		if m["name"] == name {
			return m["favorite"] == true
		}
	}
	c.e.t.Fatalf("folder %s not found in %s", name, p)
	return false
}

func TestFavoriteFoldersLifecycle(t *testing.T) {
	e := newEnv(t)
	alice := e.login("alice")
	alice.mkdir("/personal/Trips")
	alice.mkdir("/personal/Trips/Sub")
	e.uploadID(alice, "/personal/Trips/Sub", "s.jpg")
	fav := func(m, p string, want int) {
		t.Helper()
		if code, b := alice.do(m, "/folders/favorite", map[string]any{"path": p}, nil); code != want {
			t.Fatalf("%s %s = %d (want %d): %s", m, p, code, want, b)
		}
	}
	fav("PUT", "/personal/Trips", 204)
	fav("PUT", "/personal/Trips", 204) // idempotent
	fav("PUT", "/personal/Trips/Sub", 204)
	fav("PUT", "/", 400)
	fav("PUT", "/personal/Nope", 404)
	if !browseFav(alice, "/personal", "Trips") || !browseFav(alice, "/personal/Trips", "Sub") {
		t.Fatal("favorite flag missing in browse")
	}
	if got := favFolderPaths(alice); len(got) != 2 || !hasStr(got, "/personal/Trips") {
		t.Fatalf("favorites folders: %v", got)
	}
	// media/total of /favorites stay backward compatible.
	if r := alice.mustJSON("GET", "/favorites", nil, 200); r["total"].(float64) != 0 {
		t.Fatalf("favorites total: %v", r)
	}
	// Per user: bob has no favorites.
	bob := e.login("bob")
	if got := favFolderPaths(bob); len(got) != 0 {
		t.Fatalf("favorites leak between users: %v", got)
	}

	// Rename follows, descendants included.
	alice.mustJSON("POST", "/fs/rename", map[string]any{"path": "/personal/Trips", "newName": "Voyages"}, 200)
	if got := favFolderPaths(alice); !hasStr(got, "/personal/Voyages") || !hasStr(got, "/personal/Voyages/Sub") || len(got) != 2 {
		t.Fatalf("after rename: %v", got)
	}
	// Move follows.
	alice.mkdir("/personal/Archive")
	alice.mustJSON("POST", "/fs/move", map[string]any{"paths": []string{"/personal/Voyages"}, "destination": "/personal/Archive"}, 200)
	if got := favFolderPaths(alice); !hasStr(got, "/personal/Archive/Voyages") || !hasStr(got, "/personal/Archive/Voyages/Sub") {
		t.Fatalf("after move: %v", got)
	}
	// Unfavorite (body and query forms).
	fav("DELETE", "/personal/Archive/Voyages/Sub", 204)
	if got := favFolderPaths(alice); len(got) != 1 {
		t.Fatalf("after unfavorite: %v", got)
	}
	if code, _ := alice.do("DELETE", "/folders/favorite?path=/personal/Archive/Voyages", nil, nil); code != 204 {
		t.Fatalf("delete by query = %d", code)
	}
	fav("PUT", "/personal/Archive/Voyages", 204)
	// Trash drops them; restore does not bring them back.
	alice.mustJSON("POST", "/fs/delete", map[string]any{"paths": []string{"/personal/Archive/Voyages"}}, 200)
	if got := favFolderPaths(alice); len(got) != 0 {
		t.Fatalf("favorite survived trashing: %v", got)
	}
	tr := alice.mustJSON("GET", "/trash", nil, 200)
	items, _ := tr["items"].([]any)
	if len(items) == 0 {
		t.Fatalf("trash: %v", tr)
	}
	alice.mustJSON("POST", "/trash/restore", map[string]any{"ids": []string{items[0].(map[string]any)["id"].(string)}}, 200)
	if got := favFolderPaths(alice); len(got) != 0 {
		t.Fatalf("restore re-added favorite: %v", got)
	}
	var cnt int
	e.srv.DB.R.QueryRow(`SELECT COUNT(*) FROM folder_favorites`).Scan(&cnt)
	if cnt != 0 {
		t.Fatalf("rows left: %d", cnt)
	}
}

func TestFavoriteFoldersAccessRecheckAndScannerPrune(t *testing.T) {
	e := newEnv(t)
	admin := e.login("alice")
	bob := e.addUser("bobby")
	bobID := e.userID("bobby")
	e.mkShared(admin, "/shared/Pics")
	e.uploadID(admin, "/shared/Pics", "p.jpg")
	admin.putRules(rule("/shared/Pics", "user", bobID, "read"))
	if code, b := bob.do("PUT", "/folders/favorite", map[string]any{"path": "/shared/Pics"}, nil); code != 204 {
		t.Fatalf("fav readable folder: %d %s", code, b)
	}
	if got := favFolderPaths(bob); !hasStr(got, "/shared/Pics") {
		t.Fatalf("got %v", got)
	}
	// Access revoked: the favorite stays stored but is neither listed nor usable.
	admin.putRules()
	if got := favFolderPaths(bob); len(got) != 0 {
		t.Fatalf("favorite grants access: %v", got)
	}
	if code, _ := bob.do("PUT", "/folders/favorite", map[string]any{"path": "/shared/Pics"}, nil); code == 204 {
		t.Fatal("favoriting an unreadable folder must fail")
	}
	// Unfavorite is still possible (clears the stale row) and never errors on access.
	if code, _ := bob.do("DELETE", "/folders/favorite", map[string]any{"path": "/shared/Pics"}, nil); code != 204 && code != 404 {
		t.Fatalf("unfavorite stale = %d", code)
	}
	// Somebody else's personal folder can never be favorited.
	if code, _ := bob.do("PUT", "/folders/favorite", map[string]any{"path": "/users/alice"}, nil); code == 204 {
		t.Fatal("favorited foreign space")
	}

	// Folder removed directly on disk: the scanner prunes the favorite.
	admin.mkdir("/personal/Gone")
	admin.mustJSON("PUT", "/folders/favorite", nil, 400)
	if code, _ := admin.do("PUT", "/folders/favorite", map[string]any{"path": "/personal/Gone"}, nil); code != 204 {
		t.Fatal("fav")
	}
	os.RemoveAll(filepath.Join(e.root, "users/alice/Gone"))
	if got := favFolderPaths(admin); len(got) != 0 {
		t.Fatalf("vanished folder still listed: %v", got)
	}
	if err := e.srv.Scan.FullScan(t.Context()); err != nil {
		t.Fatal(err)
	}
	var cnt int
	e.srv.DB.R.QueryRow(`SELECT COUNT(*) FROM folder_favorites WHERE path='users/alice/Gone'`).Scan(&cnt)
	if cnt != 0 {
		t.Fatal("scanner did not prune the favorite")
	}
}

func TestFavoriteFolderVault(t *testing.T) {
	e := newEnv(t)
	e.vaultSetup()
	alice := e.login("alice")
	alice.mkdir("/personal/Priv")
	alice.createVault("/personal/Priv")
	if code, b := alice.do("PUT", "/folders/favorite", map[string]any{"path": "/personal/Priv"}, nil); code != 204 {
		t.Fatalf("owner favorites vault root: %d %s", code, b)
	}
	r := alice.mustJSON("GET", "/favorites", nil, 200)
	fs := r["folders"].([]any)
	if len(fs) != 1 {
		t.Fatalf("folders: %v", fs)
	}
	f := fs[0].(map[string]any)
	if f["vault"] == nil || f["coverId"] != nil || f["favorite"] != true {
		t.Fatalf("vault card: %v", f)
	}
	if code, _ := alice.do("PUT", "/folders/favorite", map[string]any{"path": "/personal/Priv/inner"}, nil); code == 204 {
		t.Fatal("favorited something inside a vault")
	}
	// Another user (full path unknown/denied) cannot favorite it.
	bob := e.login("bob")
	if code, _ := bob.do("PUT", "/folders/favorite", map[string]any{"path": "/users/alice/Priv"}, nil); code == 204 {
		t.Fatal("foreign vault favorite")
	}
}

func albumContent(c *client, id any) (names []string, res map[string]any) {
	c.e.t.Helper()
	res = c.mustJSON("GET", fmt.Sprintf("/albums/%v", id), nil, 200)
	return mediaNames(res), res
}

func TestAlbumLinkedFolders(t *testing.T) {
	e := newEnv(t)
	e.vaultSetup()
	alice := e.login("alice")
	alice.mkdir("/personal/Trip")
	alice.mkdir("/personal/Trip/Day1")
	e.uploadID(alice, "/personal/Trip", "top.jpg")
	e.uploadID(alice, "/personal/Trip/Day1", "d1.jpg")
	alice.mkdir("/personal/Other")
	e.uploadID(alice, "/personal/Other", "x.jpg")
	both := e.uploadID(alice, "/personal/Trip", "both.jpg")

	alb := alice.mustJSON("POST", "/albums", map[string]any{"name": "A", "mediaIds": []int64{both}}, 201)
	ap := fmt.Sprintf("/albums/%v", alb["id"])
	if code, _ := alice.do("POST", ap+"/folders", map[string]any{"path": "/personal/Trip"}, nil); code != 201 {
		t.Fatalf("link = %d", code)
	}
	names, res := albumContent(alice, alb["id"])
	if strings.Join(names, ",") != "both.jpg,top.jpg" || res["total"].(float64) != 2 {
		t.Fatalf("non-recursive link: %v", names)
	}
	a := res["album"].(map[string]any)
	if a["itemCount"].(float64) != 2 || a["coverId"] == nil {
		t.Fatalf("album counts/cover must include linked media: %v", a)
	}
	fl := a["folders"].([]any)
	if len(fl) != 1 {
		t.Fatalf("folders: %v", fl)
	}
	src := fl[0].(map[string]any)
	if src["path"] != "/personal/Trip" || src["recursive"] != false || src["missing"] != false || src["folder"] == nil {
		t.Fatalf("source: %v", src)
	}
	// Relinking updates the flag (200) and recursion picks up the subfolder; dedupe with explicit.
	if code, _ := alice.do("POST", ap+"/folders", map[string]any{"path": "/personal/Trip", "recursive": true}, nil); code != 200 {
		t.Fatalf("relink = %d", code)
	}
	names, res = albumContent(alice, alb["id"])
	if strings.Join(names, ",") != "both.jpg,d1.jpg,top.jpg" || res["total"].(float64) != 3 {
		t.Fatalf("recursive link: %v", names)
	}
	// In the album list too.
	for _, x := range func() []any {
		_, b := alice.do("GET", "/albums", nil, nil)
		var l []any
		jsonUnmarshalBytes(b, &l)
		return l
	}() {
		if m := x.(map[string]any); m["id"] == alb["id"] && m["itemCount"].(float64) != 3 {
			t.Fatalf("list count: %v", m)
		}
	}
	// New file appears after the scan.
	e.uploadID(alice, "/personal/Trip/Day1", "new.jpg")
	if names, _ = albumContent(alice, alb["id"]); len(names) != 4 {
		t.Fatalf("live content: %v", names)
	}
	// Follow a rename and a move.
	alice.mustJSON("POST", "/fs/rename", map[string]any{"path": "/personal/Trip", "newName": "Trip2"}, 200)
	_, res = albumContent(alice, alb["id"])
	if got := res["album"].(map[string]any)["folders"].([]any)[0].(map[string]any); got["path"] != "/personal/Trip2" || got["missing"] != false || res["total"].(float64) != 4 {
		t.Fatalf("after rename: %v", got)
	}
	// Vault folders cannot be linked or inside one.
	alice.mkdir("/personal/Priv")
	alice.createVault("/personal/Priv")
	if code, _ := alice.do("POST", ap+"/folders", map[string]any{"path": "/personal/Priv"}, nil); code != 403 {
		t.Fatalf("link vault = %d", code)
	}
	if code, _ := alice.do("POST", ap+"/folders", map[string]any{"path": "/personal/Priv/x"}, nil); code != 403 {
		t.Fatalf("link inside vault = %d", code)
	}
	if code, _ := alice.do("POST", ap+"/folders", map[string]any{"path": "/"}, nil); code != 400 {
		t.Fatalf("link root = %d", code)
	}
	// Trashed folder: the source stays, reported missing, content gone; restore revives it.
	alice.mustJSON("POST", "/fs/delete", map[string]any{"paths": []string{"/personal/Trip2"}}, 200)
	_, res = albumContent(alice, alb["id"])
	fl = res["album"].(map[string]any)["folders"].([]any)
	if len(fl) != 1 || fl[0].(map[string]any)["missing"] != true || fl[0].(map[string]any)["folder"] != nil {
		t.Fatalf("missing source: %v", fl)
	}
	if res["total"].(float64) != 1 { // only the explicit item, now in the trash too -> 0 or 1
		if res["total"].(float64) != 0 {
			t.Fatalf("total after trash: %v", res["total"])
		}
	}
	srcID := fl[0].(map[string]any)["id"]
	// Remove the source.
	if code, _ := alice.do("DELETE", fmt.Sprintf("%s/folders/%v", ap, srcID), nil, nil); code != 204 {
		t.Fatalf("remove source = %d", code)
	}
	if code, _ := alice.do("DELETE", fmt.Sprintf("%s/folders/%v", ap, srcID), nil, nil); code != 404 {
		t.Fatalf("remove twice = %d", code)
	}
	if _, res = albumContent(alice, alb["id"]); len(res["album"].(map[string]any)["folders"].([]any)) != 0 {
		t.Fatal("source not removed")
	}
}

func TestAlbumSnapshotFolders(t *testing.T) {
	e := newEnv(t)
	e.vaultSetup()
	alice := e.login("alice")
	alice.mkdir("/personal/F")
	alice.mkdir("/personal/F/Sub")
	e.uploadID(alice, "/personal/F", "a.jpg")
	e.uploadID(alice, "/personal/F/Sub", "b.jpg")
	alice.mkdir("/personal/Priv")
	alice.createVault("/personal/Priv")
	alb := alice.mustJSON("POST", "/albums", map[string]any{"name": "S"}, 201)
	ap := fmt.Sprintf("/albums/%v", alb["id"])
	r := alice.mustJSON("POST", ap+"/folder-items", map[string]any{"paths": []string{"/personal/F", "/personal/Priv"}}, 200)
	if r["added"].(float64) != 1 {
		t.Fatalf("non-recursive snapshot: %v", r)
	}
	r = alice.mustJSON("POST", ap+"/folder-items", map[string]any{"paths": []string{"/personal/F"}, "recursive": true}, 200)
	if r["added"].(float64) != 1 {
		t.Fatalf("recursive snapshot adds the rest: %v", r)
	}
	// Snapshot does not follow later changes and creates no source.
	e.uploadID(alice, "/personal/F", "later.jpg")
	names, res := albumContent(alice, alb["id"])
	if strings.Join(names, ",") != "a.jpg,b.jpg" || len(res["album"].(map[string]any)["folders"].([]any)) != 0 {
		t.Fatalf("snapshot content: %v", names)
	}
	if code, _ := alice.do("POST", ap+"/folder-items", map[string]any{"paths": []string{}}, nil); code != 400 {
		t.Fatalf("empty paths = %d", code)
	}
}

// Album shares and public links only expose linked-folder content where the album owner holds
// the share right; nested denies and read-only subfolders stay invisible, counts and covers
// included, and folder paths are never shown to viewers who could not open them.
func TestAlbumLinkedFolderSecurity(t *testing.T) {
	e := newEnv(t)
	admin := e.login("alice")
	bob := e.addUser("bobby") // album owner
	carol := e.addUser("carol")
	anon := &client{e: e}
	bobID, carolID := e.userID("bobby"), e.userID("carol")
	for _, p := range []string{"/shared/Pub", "/shared/Pub/ReadOnly", "/shared/Pub/Secret"} {
		e.mkShared(admin, p)
	}
	openID := e.uploadID(admin, "/shared/Pub", "open.jpg")
	roID := e.uploadID(admin, "/shared/Pub/ReadOnly", "ro.jpg")
	secID := e.uploadID(admin, "/shared/Pub/Secret", "secret.jpg")
	setRules := func(carolRead bool) {
		rs := []map[string]any{
			rule("/shared/Pub", "user", bobID, "read", "share"),
			rule("/shared/Pub/ReadOnly", "user", bobID, "read"),
			rule("/shared/Pub/Secret", "user", bobID),
		}
		if carolRead {
			rs = append(rs, rule("/shared/Pub", "user", carolID, "read"))
		}
		admin.putRules(rs...)
	}
	setRules(false)

	alb := bob.mustJSON("POST", "/albums", map[string]any{"name": "L"}, 201)
	ap := fmt.Sprintf("/albums/%v", alb["id"])
	bob.mustJSON("POST", ap+"/folders", map[string]any{"path": "/shared/Pub", "recursive": true}, 201)

	// Owner: everything readable, nothing denied.
	names, res := albumContent(bob, alb["id"])
	if strings.Join(names, ",") != "open.jpg,ro.jpg" {
		t.Fatalf("owner view: %v", names)
	}
	if res["album"].(map[string]any)["itemCount"].(float64) != 2 {
		t.Fatalf("owner count: %v", res["album"])
	}

	// Album share (read) to carol, who has no folder access.
	bob.mustJSON("POST", ap+"/shares", map[string]any{"username": "carol", "permission": "read"}, 201)
	names, res = albumContent(carol, alb["id"])
	cal := res["album"].(map[string]any)
	if strings.Join(names, ",") != "open.jpg" || cal["itemCount"].(float64) != 1 {
		t.Fatalf("grantee view: %v %v", names, cal)
	}
	if fl := cal["folders"].([]any); len(fl) != 0 {
		t.Fatalf("grantee without folder access sees the source/path: %v", fl)
	}
	if strings.Contains(fmt.Sprint(res), "/shared/Pub") || strings.Contains(fmt.Sprint(res), "Secret") {
		t.Fatalf("grantee response leaks folder path: %v", res)
	}
	if cal["coverId"] == nil || int64(cal["coverId"].(float64)) != openID {
		t.Fatalf("cover must be a shareable item: %v", cal["coverId"])
	}
	for id, want := range map[int64]int{openID: 200, roID: 404, secID: 404} {
		if code, _ := carol.do("GET", fmt.Sprintf("/media/%d/original", id), nil, nil); code != want {
			t.Fatalf("grantee original %d = %d (want %d)", id, code, want)
		}
	}
	// The album's zip for the grantee honours the same rules.
	code, dl := carol.do("POST", "/fs/download", map[string]any{"albumId": alb["id"]}, nil)
	if code != 200 {
		t.Fatalf("grantee zip = %d", code)
	}
	if z := fetchZip(t, carol, jm(dl)["url"].(string)); !strings.Contains(z, "open.jpg") || strings.Contains(z, "ro.jpg") || strings.Contains(z, "secret.jpg") {
		t.Fatalf("grantee zip content wrong: %q", z)
	}
	// Owner zip: readable items, never the denied one.
	code, dl = bob.do("POST", "/fs/download", map[string]any{"albumId": alb["id"]}, nil)
	if code != 200 {
		t.Fatalf("owner zip = %d", code)
	}
	if z := fetchZip(t, bob, jm(dl)["url"].(string)); !strings.Contains(z, "open.jpg") || !strings.Contains(z, "ro.jpg") || strings.Contains(z, "secret.jpg") {
		t.Fatal("owner zip content wrong")
	}

	// Public link.
	tok := bob.mustJSON("POST", "/links", map[string]any{"albumId": alb["id"]}, 201)["token"].(string)
	_, b := anon.do("GET", "/public/"+tok, nil, nil)
	pb := string(b)
	if !strings.Contains(pb, "open.jpg") || strings.Contains(pb, "ro.jpg") || strings.Contains(pb, "secret.jpg") || strings.Contains(pb, "/shared") || strings.Contains(pb, "Secret") {
		t.Fatalf("public album link: %s", pb)
	}
	for id, want := range map[int64]int{openID: 200, roID: 404, secID: 404} {
		for _, suffix := range []string{"original", "thumb/sm"} {
			if code, _ := anon.do("GET", fmt.Sprintf("/public/%s/media/%d/%s", tok, id, suffix), nil, nil); code != want && !(want == 200 && suffix == "thumb/sm") {
				t.Fatalf("public %s of %d = %d (want %d)", suffix, id, code, want)
			}
		}
	}
	_, b = anon.do("POST", "/public/"+tok+"/download", map[string]any{"paths": []string{"/"}}, nil)
	if u, _ := jm(b)["url"].(string); u != "" {
		if z := fetchZip(t, anon, u); strings.Contains(z, "ro.jpg") || strings.Contains(z, "secret.jpg") || !strings.Contains(z, "open.jpg") {
			t.Fatal("public zip content wrong")
		}
	} else {
		t.Fatalf("public zip: %s", b)
	}
	// Once carol may read the folder herself, she sees the source with a card (and still no denied items).
	setRules(true)
	_, res = albumContent(carol, alb["id"])
	fl := res["album"].(map[string]any)["folders"].([]any)
	if len(fl) != 1 || fl[0].(map[string]any)["path"] != "/shared/Pub" || fl[0].(map[string]any)["folder"] == nil {
		t.Fatalf("grantee with access should see the card: %v", fl)
	}
	if strings.Join(mediaNames(res), ",") != "open.jpg" {
		t.Fatalf("grantee media: %v", mediaNames(res))
	}
	// Owner loses read on the whole tree: nothing left for anybody.
	admin.putRules()
	if _, res = albumContent(carol, alb["id"]); res["total"].(float64) != 0 || res["album"].(map[string]any)["itemCount"].(float64) != 0 {
		t.Fatalf("revoked owner still publishes: %v", res)
	}
	if _, b = anon.do("GET", "/public/"+tok, nil, nil); strings.Contains(string(b), "open.jpg") {
		t.Fatal("public link after revoke")
	}
	// Adding a linked folder requires read on it.
	setRules(false)
	if code, _ := bob.do("POST", ap+"/folders", map[string]any{"path": "/shared/Pub/Secret"}, nil); code == 201 || code == 200 {
		t.Fatalf("linked a denied folder: %d", code)
	}
}

// A grantee with write permission may add folders they can read; the owner must read them too,
// and other viewers are still filtered by the owner's share right.
func TestAlbumLinkedFolderWriteGrantee(t *testing.T) {
	e := newEnv(t)
	admin := e.login("alice")
	bob := e.addUser("bobby")
	carol := e.addUser("carol")
	bobID, carolID := e.userID("bobby"), e.userID("carol")
	e.mkShared(admin, "/shared/Team")
	e.uploadID(admin, "/shared/Team", "t.jpg")
	carol.mkdir("/personal/Mine")
	e.uploadID(carol, "/personal/Mine", "m.jpg")
	admin.putRules(rule("/shared/Team", "user", bobID, "read"), rule("/shared/Team", "user", carolID, "read"))
	alb := bob.mustJSON("POST", "/albums", map[string]any{"name": "W"}, 201)
	ap := fmt.Sprintf("/albums/%v", alb["id"])
	bob.mustJSON("POST", ap+"/shares", map[string]any{"username": "carol", "permission": "write"}, 201)
	// Carol reads Team and the owner reads it as well: allowed.
	if code, b := carol.do("POST", ap+"/folders", map[string]any{"path": "/shared/Team"}, nil); code != 201 {
		t.Fatalf("write grantee link = %d %s", code, b)
	}
	// The owner cannot read carol's personal folder: refused.
	if code, _ := carol.do("POST", ap+"/folders", map[string]any{"path": "/personal/Mine"}, nil); code == 201 {
		t.Fatal("write grantee linked a folder the owner cannot read")
	}
	// Carol cannot link what she cannot read herself.
	admin.mkdir("/shared/Hidden")
	if code, _ := carol.do("POST", ap+"/folders", map[string]any{"path": "/shared/Hidden"}, nil); code == 201 {
		t.Fatal("linked unreadable folder")
	}
	// Read-only grantee cannot add.
	dave := e.addUser("dave")
	bob.mustJSON("POST", ap+"/shares", map[string]any{"username": "dave", "permission": "read"}, 201)
	if code, _ := dave.do("POST", ap+"/folders", map[string]any{"path": "/personal"}, nil); code != 403 {
		t.Fatalf("read grantee link = %d", code)
	}
	// Owner holds read only (no share): the read-only owner view shows t.jpg, carol sees nothing.
	if names, _ := albumContent(bob, alb["id"]); strings.Join(names, ",") != "t.jpg" {
		t.Fatalf("owner: %v", names)
	}
	if names, _ := albumContent(carol, alb["id"]); len(names) != 0 {
		t.Fatalf("write grantee sees non-shareable linked content: %v", names)
	}
	// Carol may remove the source (write permission).
	src := bob.mustJSON("GET", ap, nil, 200)["album"].(map[string]any)["folders"].([]any)[0].(map[string]any)["id"]
	if code, _ := carol.do("DELETE", fmt.Sprintf("%s/folders/%v", ap, src), nil, nil); code != 204 {
		t.Fatalf("grantee remove = %d", code)
	}
}

func fetchZip(t *testing.T, c *client, url string) string {
	t.Helper()
	code, b := c.do("GET", strings.TrimPrefix(url, "/api/v1"), nil, nil)
	if code != 200 {
		t.Fatalf("zip download = %d", code)
	}
	return string(b)
}
