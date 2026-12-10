package api

import (
	"os"
	"path/filepath"
	"strconv"
	"testing"
)

func folderEntry(c *client, p, name string) map[string]any {
	c.e.t.Helper()
	for _, f := range c.mustJSON("GET", "/browse?path="+p, nil, 200)["folders"].([]any) {
		m := f.(map[string]any)
		if m["name"] == name {
			return m
		}
	}
	c.e.t.Fatalf("folder %s not found in %s", name, p)
	return nil
}

func coverOf(c *client, p, name string) (int64, bool) {
	c.e.t.Helper()
	m := folderEntry(c, p, name)
	id, _ := m["coverId"].(float64)
	return int64(id), m["coverCustom"] == true
}

func coverTargets(c *client, id int64) []map[string]any {
	c.e.t.Helper()
	var out []map[string]any
	for _, f := range c.mustJSON("GET", "/media/"+strconv.FormatInt(id, 10)+"/cover-folders", nil, 200)["folders"].([]any) {
		out = append(out, f.(map[string]any))
	}
	return out
}

func TestFolderCoverAutomaticPrefersDirectItems(t *testing.T) {
	e := newEnv(t)
	alice := e.login("alice")
	alice.mkdir("/personal/Trips")
	alice.mkdir("/personal/Trips/A")
	e.uploadID(alice, "/personal/Trips/A", "a1.jpg")
	// Only a subfolder item: it is the cover.
	sub := e.uploadID(alice, "/personal/Trips/A", "a0.jpg")
	if id, custom := coverOf(alice, "/personal", "Trips"); id != sub || custom {
		t.Fatalf("cover from subfolder: %d %v (want %d)", id, custom, sub)
	}
	// An item directly in the folder wins over subfolders, even though "A/..." sorts first.
	direct := e.uploadID(alice, "/personal/Trips", "z.jpg")
	if id, _ := coverOf(alice, "/personal", "Trips"); id != direct {
		t.Fatalf("direct item not preferred: %d (want %d)", id, direct)
	}
}

func TestFolderCoverSetBranchRenameMoveTrash(t *testing.T) {
	e := newEnv(t)
	alice := e.login("alice")
	alice.mkdir("/personal/Trips")
	alice.mkdir("/personal/Trips/A")
	alice.mkdir("/personal/Trips/B")
	a1 := e.uploadID(alice, "/personal/Trips/A", "a1.jpg")
	b1 := e.uploadID(alice, "/personal/Trips/B", "b1.jpg")
	z := e.uploadID(alice, "/personal/Trips", "z.jpg")

	// The branch from the item's folder up to the space root, nearest first.
	tg := coverTargets(alice, a1)
	if len(tg) != 3 || tg[0]["path"] != "/personal/Trips/A" || tg[1]["path"] != "/personal/Trips" || tg[2]["path"] != "/personal" {
		t.Fatalf("targets: %v", tg)
	}
	for _, x := range tg {
		if x["isCover"] == true {
			t.Fatalf("nothing set yet: %v", tg)
		}
	}

	set := func(p string, id int64, want int) {
		t.Helper()
		if code, b := alice.do("PUT", "/folders/cover", map[string]any{"path": p, "mediaId": id}, nil); code != want {
			t.Fatalf("PUT cover %s %d = %d (want %d): %s", p, id, code, want, b)
		}
	}
	set("/personal/Trips", a1, 204) // a photo from a subfolder covers the parent
	set("/personal", a1, 204)       // and the space root
	set("/personal/Trips/A", b1, 400)
	set("/personal/Trips/Nope", a1, 404)
	set("/", a1, 403)
	if id, custom := coverOf(alice, "/personal", "Trips"); id != a1 || !custom {
		t.Fatalf("custom cover: %d %v", id, custom)
	}
	if tg := coverTargets(alice, a1); tg[1]["isCover"] != true || tg[0]["isCover"] == true {
		t.Fatalf("isCover flags: %v", tg)
	}
	set("/personal/Trips", b1, 204) // replacing
	if id, _ := coverOf(alice, "/personal", "Trips"); id != b1 {
		t.Fatalf("replaced cover: %d", id)
	}
	set("/personal/Trips", a1, 204)

	// Rename and move of the folder keep the cover.
	alice.mustJSON("POST", "/fs/rename", map[string]any{"path": "/personal/Trips", "newName": "Voyages"}, 200)
	if id, custom := coverOf(alice, "/personal", "Voyages"); id != a1 || !custom {
		t.Fatalf("after rename: %d %v", id, custom)
	}
	alice.mkdir("/personal/Archive")
	alice.mustJSON("POST", "/fs/move", map[string]any{"paths": []string{"/personal/Voyages"}, "destination": "/personal/Archive"}, 200)
	if id, custom := coverOf(alice, "/personal/Archive", "Voyages"); id != a1 || !custom {
		t.Fatalf("after move: %d %v", id, custom)
	}

	// The item leaves the tree: automatic cover again (the row stays and would apply if it came back).
	alice.mustJSON("POST", "/fs/move", map[string]any{"paths": []string{"/personal/Archive/Voyages/A/a1.jpg"}, "destination": "/personal"}, 200)
	if id, custom := coverOf(alice, "/personal/Archive", "Voyages"); id != z || custom {
		t.Fatalf("item moved out: %d %v (want %d)", id, custom, z)
	}

	// Reset to automatic.
	set("/personal/Archive/Voyages", b1, 204)
	if code, b := alice.do("DELETE", "/folders/cover?path=/personal/Archive/Voyages", nil, nil); code != 204 {
		t.Fatalf("clear: %d %s", code, b)
	}
	if id, custom := coverOf(alice, "/personal/Archive", "Voyages"); id != z || custom {
		t.Fatalf("after clear: %d %v", id, custom)
	}

	// Trashing the folder drops its cover rows.
	set("/personal/Archive/Voyages", b1, 204)
	alice.mustJSON("POST", "/fs/delete", map[string]any{"paths": []string{"/personal/Archive/Voyages"}}, 200)
	var n int
	e.srv.DB.R.QueryRow(`SELECT COUNT(*) FROM folder_covers WHERE path LIKE '%Voyages%'`).Scan(&n)
	if n != 0 {
		t.Fatalf("cover rows left after trash: %d", n)
	}
}

func TestFolderCoverRights(t *testing.T) {
	e := newEnv(t)
	admin := e.login("alice")
	bob := e.addUser("bobby")
	bobID := e.userID("bobby")
	e.mkShared(admin, "/shared/Pics")
	admin.mkdir("/shared/Pics/Hidden")
	p1 := e.uploadID(admin, "/shared/Pics", "p1.jpg")
	p2 := e.uploadID(admin, "/shared/Pics", "p2.jpg")
	secret := e.uploadID(admin, "/shared/Pics/Hidden", "s.jpg")
	admin.putRules(rule("/shared/Pics", "user", bobID, "read"), rule("/shared/Pics/Hidden", "user", bobID))

	// Read-only: no targets, setting and clearing are refused.
	if tg := coverTargets(bob, p1); len(tg) != 0 {
		t.Fatalf("read-only user gets targets: %v", tg)
	}
	if code, _ := bob.do("PUT", "/folders/cover", map[string]any{"path": "/shared/Pics", "mediaId": p1}, nil); code != 403 {
		t.Fatalf("read-only set = %d", code)
	}
	if code, _ := bob.do("DELETE", "/folders/cover?path=/shared/Pics", nil, nil); code != 403 {
		t.Fatalf("read-only clear = %d", code)
	}

	// The cover the admin chose is the same for everybody who can open the folder.
	if code, b := admin.do("PUT", "/folders/cover", map[string]any{"path": "/shared/Pics", "mediaId": p2}, nil); code != 204 {
		t.Fatalf("admin set: %d %s", code, b)
	}
	if id, custom := coverOf(bob, "/shared", "Pics"); id != p2 || !custom {
		t.Fatalf("bob sees %d %v", id, custom)
	}
	// A cover bob may not see never reaches him: he gets the automatic one.
	if code, b := admin.do("PUT", "/folders/cover", map[string]any{"path": "/shared/Pics", "mediaId": secret}, nil); code != 204 {
		t.Fatalf("admin set secret: %d %s", code, b)
	}
	if id, _ := coverOf(admin, "/shared", "Pics"); id != secret {
		t.Fatalf("admin sees %d", id)
	}
	if id, custom := coverOf(bob, "/shared", "Pics"); id == secret || custom {
		t.Fatalf("hidden cover leaked to bob: %d %v", id, custom)
	}

	// Edit right is enough.
	admin.putRules(rule("/shared/Pics", "user", bobID, "read", "edit"))
	if tg := coverTargets(bob, p1); len(tg) == 0 || tg[0]["path"] != "/shared/Pics" {
		t.Fatalf("editor targets: %v", tg)
	}
	if code, b := bob.do("PUT", "/folders/cover", map[string]any{"path": "/shared/Pics", "mediaId": p1}, nil); code != 204 {
		t.Fatalf("editor set: %d %s", code, b)
	}
}

func TestFolderCoverVaultAndDiskRemoval(t *testing.T) {
	e := newEnv(t)
	e.vaultSetup()
	alice := e.login("alice")
	alice.mkdir("/personal/Priv")
	id := e.uploadID(alice, "/personal", "top.jpg")
	alice.createVault("/personal/Priv")
	// A vault root never gets a cover (it reveals nothing about its content).
	if code, _ := alice.do("PUT", "/folders/cover", map[string]any{"path": "/personal/Priv", "mediaId": id}, nil); code != 403 {
		t.Fatalf("vault cover = %d", code)
	}

	// A folder removed directly on disk loses its cover row.
	alice.mkdir("/personal/Gone")
	g := e.uploadID(alice, "/personal/Gone", "g.jpg")
	if code, b := alice.do("PUT", "/folders/cover", map[string]any{"path": "/personal/Gone", "mediaId": g}, nil); code != 204 {
		t.Fatalf("set: %d %s", code, b)
	}
	os.RemoveAll(filepath.Join(e.root, "users/alice/Gone"))
	if err := e.srv.Scan.FullScan(t.Context()); err != nil {
		t.Fatal(err)
	}
	var n int
	e.srv.DB.R.QueryRow(`SELECT COUNT(*) FROM folder_covers WHERE path='users/alice/Gone'`).Scan(&n)
	if n != 0 {
		t.Fatal("cover row of a vanished folder survived the scan")
	}
}
