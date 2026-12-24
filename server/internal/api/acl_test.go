package api

import (
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"os"
	"path/filepath"
	"sort"
	"strings"
	"testing"
)

// ---- helpers ----

func (e *env) addUser(name string) *client {
	e.t.Helper()
	if _, err := e.srv.Auth.CreateUser(e.t.Context(), name, name+"-password-1", "", false, nil); err != nil {
		e.t.Fatal(err)
	}
	os.MkdirAll(filepath.Join(e.root, "users", name), 0o755)
	return e.login(name)
}

func (e *env) userID(name string) int64 {
	u, err := e.srv.Auth.GetUserByName(e.t.Context(), name)
	if err != nil {
		e.t.Fatal(err)
	}
	return u.ID
}

func jm(b []byte) map[string]any {
	var m map[string]any
	json.Unmarshal(b, &m)
	return m
}

func (c *client) mustJSON(method, path string, body any, want int) map[string]any {
	c.e.t.Helper()
	code, b := c.do(method, path, body, nil)
	if code != want {
		c.e.t.Fatalf("%s %s = %d (want %d): %s", method, path, code, want, b)
	}
	return jm(b)
}

func rule(path, typ string, id int64, rights ...string) map[string]any {
	if rights == nil {
		rights = []string{}
	}
	return map[string]any{"path": path, "subject": map[string]any{"type": typ, "id": id}, "rights": rights}
}

func (c *client) putRules(entries ...map[string]any) {
	c.e.t.Helper()
	if entries == nil {
		entries = []map[string]any{}
	}
	c.mustJSON("PUT", "/admin/shared-acl", map[string]any{"entries": entries}, 200)
}

func folderNames(res map[string]any) []string {
	var out []string
	fs, _ := res["folders"].([]any)
	for _, f := range fs {
		out = append(out, f.(map[string]any)["name"].(string))
	}
	sort.Strings(out)
	return out
}

func mediaNames(res map[string]any) []string {
	var out []string
	ms, _ := res["media"].([]any)
	for _, m := range ms {
		out = append(out, m.(map[string]any)["name"].(string))
	}
	sort.Strings(out)
	return out
}

func (e *env) mkShared(admin *client, p string) {
	e.t.Helper()
	code, b := admin.do("POST", "/fs/mkdir", map[string]any{"path": p}, nil)
	if code != 201 && code != 409 {
		e.t.Fatalf("mkdir %s: %d %s", p, code, b)
	}
}

func (e *env) uploadID(c *client, dir, name string) int64 {
	e.t.Helper()
	code, out := c.upload(dir, name, append(jpegBytes(), []byte(name)...), nil)
	if code != 200 || out["status"] != "done" {
		e.t.Fatalf("upload %s/%s: %d %v", dir, name, code, out)
	}
	return int64(out["media"].(map[string]any)["id"].(float64))
}

// ---- groups ----

func TestGroupsAdmin(t *testing.T) {
	e := newEnv(t)
	admin, bob := e.login("alice"), e.login("bob")
	carol := e.addUser("carol")
	bobID, carolID := e.userID("bob"), e.userID("carol")

	gs := func() []any {
		code, b := admin.do("GET", "/admin/groups", nil, nil)
		if code != 200 {
			t.Fatalf("groups %d", code)
		}
		var l []any
		json.Unmarshal(b, &l)
		return l
	}
	first := gs()[0].(map[string]any)
	if first["id"].(float64) != 1 || first["name"] != "Everyone" || first["builtin"] != true || len(first["members"].([]any)) != 0 || first["memberCount"].(float64) != 3 {
		t.Fatalf("builtin group: %v", first)
	}
	g := admin.mustJSON("POST", "/admin/groups", map[string]any{"name": "Family", "memberIds": []int64{bobID}}, 201)
	gid := int64(g["id"].(float64))
	if g["memberCount"].(float64) != 1 {
		t.Fatalf("group %v", g)
	}
	if code, _ := admin.do("POST", "/admin/groups", map[string]any{"name": "family"}, nil); code != 409 {
		t.Fatalf("duplicate name (case-insensitive) = %d", code)
	}
	if code, _ := admin.do("POST", "/admin/groups", map[string]any{"name": ""}, nil); code != 400 {
		t.Fatalf("empty name = %d", code)
	}
	if code, _ := admin.do("PATCH", "/admin/groups/1", map[string]any{"name": "x"}, nil); code != 400 {
		t.Fatalf("builtin patch = %d", code)
	}
	if code, _ := admin.do("DELETE", "/admin/groups/1", nil, nil); code != 400 {
		t.Fatalf("builtin delete = %d", code)
	}
	if code, _ := bob.do("GET", "/admin/groups", nil, nil); code != 403 {
		t.Fatalf("non-admin groups = %d", code)
	}
	// User objects carry groups; memberIds replace.
	_, b := admin.do("GET", "/admin/users", nil, nil)
	if !strings.Contains(string(b), `"groups":[{"id":`+fmt.Sprint(gid)+`,"name":"Family"}]`) {
		t.Fatalf("user groups: %s", b)
	}
	admin.mustJSON("PATCH", fmt.Sprintf("/admin/groups/%d", gid), map[string]any{"memberIds": []int64{carolID}, "name": "Fam"}, 200)
	// groupIds on user patch and create.
	u := admin.mustJSON("PATCH", fmt.Sprintf("/admin/users/%d", bobID), map[string]any{"groupIds": []int64{gid, 1}}, 200)
	if len(u["groups"].([]any)) != 1 {
		t.Fatalf("Everyone must stay implicit: %v", u)
	}
	nu := admin.mustJSON("POST", "/admin/users", map[string]any{"username": "dave", "password": "dave-password-1", "groupIds": []int64{gid}}, 201)
	if len(nu["groups"].([]any)) != 1 {
		t.Fatalf("created user groups: %v", nu)
	}
	if code, _ := admin.do("POST", "/admin/users", map[string]any{"username": "erin", "password": "erin-password-1", "groupIds": []int64{999}}, nil); code != 400 {
		t.Fatalf("unknown group on create = %d", code)
	}
	// Lookup is available to every user and lists Everyone.
	code, b := carol.do("GET", "/groups/lookup?q=", nil, nil)
	if code != 200 || !strings.Contains(string(b), `"Everyone"`) || !strings.Contains(string(b), `"Fam"`) {
		t.Fatalf("lookup: %d %s", code, b)
	}
	code, b = carol.do("GET", "/groups/lookup?q=fa", nil, nil)
	if strings.Contains(string(b), "Everyone") || !strings.Contains(string(b), "Fam") {
		t.Fatalf("lookup filter: %s", b)
	}
	// Deleting a group removes its rules and group shares.
	e.mkShared(admin, "/shared/G")
	admin.putRules(rule("/shared/G", "group", gid, "read"))
	if code, _ := carol.do("GET", "/browse?path=/shared/G", nil, nil); code != 200 {
		t.Fatalf("group rule not effective: %d", code)
	}
	admin.mustJSON("POST", "/fs/mkdir", map[string]any{"path": "/personal/GS"}, 201)
	admin.mustJSON("POST", "/shares", map[string]any{"path": "/personal/GS", "groupId": gid, "rights": []string{"read"}}, 201)
	if code, _ := admin.do("DELETE", fmt.Sprintf("/admin/groups/%d", gid), nil, nil); code != 204 {
		t.Fatalf("delete group = %d", code)
	}
	var n int
	e.srv.DB.R.QueryRow(`SELECT (SELECT COUNT(*) FROM shared_rules WHERE subject_type='group' AND subject_id=?) + (SELECT COUNT(*) FROM shares WHERE grantee_group_id=?)`, gid, gid).Scan(&n)
	if n != 0 {
		t.Fatalf("group leftovers: %d", n)
	}
	if code, _ := carol.do("GET", "/browse?path=/shared/G", nil, nil); code != 404 {
		t.Fatalf("rule survived group deletion: %d", code)
	}
}

// ---- deep ACL, traverse, listings ----

func TestSharedACLDeepAndTraverse(t *testing.T) {
	e := newEnv(t)
	admin, bob := e.login("alice"), e.login("bob")
	bobID := e.userID("bob")
	for _, p := range []string{"/shared/Family", "/shared/Family/Kids", "/shared/Family/Kids/Photos", "/shared/Family/Private", "/shared/Work"} {
		e.mkShared(admin, p)
	}
	e.uploadID(admin, "/shared", "root.jpg")
	famCover := e.uploadID(admin, "/shared/Family", "fam.jpg")
	kid := e.uploadID(admin, "/shared/Family/Kids/Photos", "kid.jpg")
	e.uploadID(admin, "/shared/Family/Private", "secret.jpg")
	e.uploadID(admin, "/shared/Work", "work.jpg")

	// Closed by default: nothing visible, no root entry.
	code, b := bob.do("GET", "/browse?path=/", nil, nil)
	if code != 200 || strings.Contains(string(b), `"/shared"`) {
		t.Fatalf("shared root visible without rules: %s", b)
	}
	if code, _ := bob.do("GET", "/browse?path=/shared", nil, nil); code != 404 {
		t.Fatalf("closed shared browse = %d", code)
	}
	_, b = bob.do("GET", "/search?q=jpg", nil, nil)
	if strings.Contains(string(b), "work.jpg") {
		t.Fatalf("closed space leaked in search: %s", b)
	}
	// Admin sees everything.
	if _, b = admin.do("GET", "/browse?path=/shared", nil, nil); !strings.Contains(string(b), `"read":true,"create":true`) {
		t.Fatalf("admin rights: %s", b)
	}

	// Only a deep folder is granted: traverse-only chain.
	admin.putRules(rule("/shared/Family/Kids/Photos", "user", bobID, "read"))
	res := bob.mustJSON("GET", "/browse?path=/", nil, 200)
	if !strings.Contains(strings.Join(folderNames(res), ","), "Shared") {
		t.Fatalf("shared root hidden despite reachable content: %v", res)
	}
	// Every folder on the way has a cover: a photo bob may see, also when another was chosen by hand.
	admin.mustJSON("PUT", "/folders/cover", map[string]any{"path": "/shared/Family", "mediaId": famCover}, 204)
	for parent, name := range map[string]string{"/": "Shared", "/shared": "Family", "/shared/Family": "Kids"} {
		for _, x := range bob.mustJSON("GET", "/browse?path="+parent, nil, 200)["folders"].([]any) {
			if f := x.(map[string]any); f["name"] == name && (f["coverId"] != float64(kid) || f["folderCount"] != float64(1)) {
				t.Fatalf("%s in %s: cover %v, want %d; %v folders", name, parent, f["coverId"], kid, f["folderCount"])
			}
		}
	}
	res = bob.mustJSON("GET", "/browse?path=/shared", nil, 200)
	if res["permission"] != "none" || res["rights"].(map[string]any)["read"] != false || len(mediaNames(res)) != 0 || strings.Join(folderNames(res), ",") != "Family" {
		t.Fatalf("traverse /shared: %v", res)
	}
	res = bob.mustJSON("GET", "/browse?path=/shared/Family", nil, 200)
	if res["permission"] != "none" || strings.Join(folderNames(res), ",") != "Kids" || len(mediaNames(res)) != 0 {
		t.Fatalf("traverse Family: %v", res)
	}
	fs := res["folders"].([]any)[0].(map[string]any)
	if fs["permission"] != "none" || fs["itemCount"].(float64) != 0 {
		t.Fatalf("traverse folder object: %v", fs)
	}
	res = bob.mustJSON("GET", "/browse?path=/shared/Family/Kids/Photos", nil, 200)
	if res["permission"] != "read" || strings.Join(mediaNames(res), ",") != "kid.jpg" {
		t.Fatalf("granted folder: %v", res)
	}
	if code, _ := bob.do("GET", "/browse?path=/shared/Work", nil, nil); code != 404 {
		t.Fatalf("unrelated folder = %d", code)
	}
	// Listings only contain the granted subtree.
	for _, p := range []string{"/timeline/buckets", "/search?q=jpg", "/favorites", "/map", "/memories"} {
		code, b := bob.do("GET", p, nil, nil)
		if code != 200 || strings.Contains(string(b), "fam.jpg") || strings.Contains(string(b), "secret.jpg") || strings.Contains(string(b), "work.jpg") || strings.Contains(string(b), "root.jpg") {
			t.Fatalf("%s leaked: %d %s", p, code, b)
		}
	}
	_, b = bob.do("GET", "/search?q=jpg", nil, nil)
	if !strings.Contains(string(b), "kid.jpg") || !strings.Contains(string(b), `"total":1`) {
		t.Fatalf("search: %s", b)
	}
	// Folder download of a traverse-only folder is refused.
	if code, _ := bob.do("POST", "/fs/download", map[string]any{"paths": []string{"/shared/Family"}}, nil); code != 403 {
		t.Fatalf("download traverse folder = %d", code)
	}

	// Deny then re-grant: Family readable by bob, Private denied, Private/Open re-granted.
	e.mkShared(admin, "/shared/Family/Private/Open")
	e.uploadID(admin, "/shared/Family/Private/Open", "open.jpg")
	admin.putRules(
		rule("/shared/Family", "user", bobID, "read"),
		rule("/shared/Family/Private", "user", bobID),
		rule("/shared/Family/Private/Open", "user", bobID, "read"),
	)
	res = bob.mustJSON("GET", "/browse?path=/shared/Family", nil, 200)
	if strings.Join(folderNames(res), ",") != "Kids,Private" {
		// Private is only traversable (leads to Open)
		t.Fatalf("Family listing: %v", folderNames(res))
	}
	res = bob.mustJSON("GET", "/browse?path=/shared/Family/Private", nil, 200)
	if res["permission"] != "none" || len(mediaNames(res)) != 0 || strings.Join(folderNames(res), ",") != "Open" {
		t.Fatalf("denied folder with re-grant: %v", res)
	}
	_, b = bob.do("GET", "/search?q=jpg", nil, nil)
	for _, want := range []string{"fam.jpg", "kid.jpg", "open.jpg"} {
		if !strings.Contains(string(b), want) {
			t.Fatalf("search missing %s: %s", want, b)
		}
	}
	if strings.Contains(string(b), "secret.jpg") {
		t.Fatalf("denied subtree leaked: %s", b)
	}
	// Folder counts and covers do not count the denied subtree.
	res = bob.mustJSON("GET", "/browse?path=/shared", nil, 200)
	fam := res["folders"].([]any)[0].(map[string]any)
	if fam["itemCount"].(float64) != 1 {
		t.Fatalf("Family itemCount: %v", fam)
	}
	// Zip download of a folder skips the denied subtree.
	code, dl := bob.do("POST", "/fs/download", map[string]any{"paths": []string{"/shared/Family"}}, nil)
	if code != 200 {
		t.Fatalf("download %d %s", code, dl)
	}
	zipBody := bob.fetchRaw(jm(dl)["url"].(string))
	if strings.Contains(zipBody, "secret.jpg") || !strings.Contains(zipBody, "fam.jpg") {
		t.Fatalf("zip content check failed")
	}
	if strings.Contains(zipBody, "open.jpg") {
		t.Fatalf("re-granted subtree under a denied folder must not be reachable through the parent zip")
	}
	// Copying the folder skips the denied subtree as well.
	bob.mustJSON("POST", "/fs/copy", map[string]any{"paths": []string{"/shared/Family"}, "destination": "/personal"}, 200)
	if _, err := os.Stat(filepath.Join(e.root, "users/bob/Family/Private/secret.jpg")); err == nil {
		t.Fatal("copy exposed denied file")
	}
	if _, err := os.Stat(filepath.Join(e.root, "users/bob/Family/fam.jpg")); err != nil {
		t.Fatal("copy missing readable file")
	}

	// Admin API: folder replace, effective rights, missing flag.
	res = admin.mustJSON("PUT", "/admin/shared-acl/folder", map[string]any{"path": "/shared/Work", "entries": []map[string]any{
		{"subject": map[string]any{"type": "group", "id": 1}, "rights": []string{"read", "create"}}}}, 200)
	if len(res["entries"].([]any)) != 1 {
		t.Fatalf("folder put: %v", res)
	}
	all := admin.mustJSON("GET", "/admin/shared-acl", nil, 200)["entries"].([]any)
	if len(all) != 4 {
		t.Fatalf("folder put must keep other folders: %v", all)
	}
	one := admin.mustJSON("GET", "/admin/shared-acl?path=/shared/Work", nil, 200)["entries"].([]any)
	if len(one) != 1 || one[0].(map[string]any)["subject"].(map[string]any)["name"] != "Everyone" {
		t.Fatalf("path filter: %v", one)
	}
	eff := admin.mustJSON("GET", "/admin/shared-acl/effective?path=/shared/Family/Private/x", nil, 200)
	for _, u := range eff["users"].([]any) {
		um := u.(map[string]any)
		switch um["username"] {
		case "alice":
			if len(um["rights"].([]any)) != 6 || um["source"] != nil {
				t.Fatalf("admin effective: %v", um)
			}
		case "bob":
			src := um["source"].(map[string]any)
			if len(um["rights"].([]any)) != 0 || src["path"] != "/shared/Family/Private" {
				t.Fatalf("bob effective: %v", um)
			}
		}
	}
	eff = admin.mustJSON("GET", "/admin/shared-acl/effective?path=/shared/Family/Kids", nil, 200)
	_ = eff
	e.mkShared(admin, "/shared/Gone")
	admin.mustJSON("PUT", "/admin/shared-acl/folder", map[string]any{"path": "/shared/Gone", "entries": []map[string]any{
		{"subject": map[string]any{"type": "user", "id": bobID}, "rights": []string{"read"}}}}, 200)
	os.RemoveAll(filepath.Join(e.root, "shared/Gone"))
	e.srv.invalidateACL()
	one = admin.mustJSON("GET", "/admin/shared-acl?path=/shared/Gone", nil, 200)["entries"].([]any)
	if one[0].(map[string]any)["missing"] != true {
		t.Fatalf("missing flag: %v", one)
	}
	// Validation.
	for _, bad := range []map[string]any{
		rule("/personal", "user", bobID, "read"),
		rule("/shared", "user", 999, "read"),
		rule("/shared", "user", bobID, "fly"),
		rule("/shared", "robot", bobID, "read"),
	} {
		if code, _ := admin.do("PUT", "/admin/shared-acl", map[string]any{"entries": []any{bad}}, nil); code != 400 {
			t.Fatalf("bad rule accepted: %v", bad)
		}
	}
	if code, _ := bob.do("PUT", "/admin/shared-acl", map[string]any{"entries": []any{}}, nil); code != 403 {
		t.Fatalf("non-admin acl put = %d", code)
	}
}

func (c *client) fetchRaw(url string) string {
	c.e.t.Helper()
	_, b := c.raw("GET", strings.TrimPrefix(url, "/api/v1"), nil)
	return string(b)
}

func httpGet(url string) (string, error) {
	resp, err := http.Get(url)
	if err != nil {
		return "", err
	}
	defer resp.Body.Close()
	b, err := io.ReadAll(resp.Body)
	return string(b), err
}

func jsonUnmarshalBytes(b []byte, v any) { json.Unmarshal(b, v) }
