package api

import (
	"encoding/json"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func (c *client) trashItems() []map[string]any {
	c.e.t.Helper()
	_, b := c.do("GET", "/trash", nil, nil)
	var tr struct{ Items []map[string]any }
	json.Unmarshal(b, &tr)
	return tr.Items
}

// The audited scenario: carol manages shared/Pub but is denied shared/Pub/Secret. She must not
// be able to trash Secret via an overwrite-move, and a trashed folder must keep its ACL when it
// is restored under a different name.
func TestOverwriteAndTrashKeepACL(t *testing.T) {
	e := newEnv(t)
	admin := e.login("alice")
	carol := e.addUser("carol")
	carolID := e.userID("carol")
	e.mkShared(admin, "/shared/Pub")
	e.mkShared(admin, "/shared/Pub/Secret")
	e.uploadID(admin, "/shared/Pub/Secret", "s.jpg")
	admin.putRules(
		rule("/shared/Pub", "user", carolID, "read", "create", "edit", "move", "delete"),
		rule("/shared/Pub/Secret", "user", carolID),
	)

	// carol cannot see Secret at all
	_, b := carol.do("GET", "/browse?path=/shared/Pub", nil, nil)
	if strings.Contains(string(b), "Secret") {
		t.Fatalf("carol sees Secret: %s", b)
	}

	// 1. overwrite-move over the denied folder is refused
	carol.mustJSON("POST", "/fs/mkdir", map[string]any{"path": "/personal/Secret"}, 201)
	res := carol.mustJSON("POST", "/fs/move", map[string]any{"paths": []string{"/personal/Secret"}, "destination": "/shared/Pub", "conflict": "overwrite"}, 200)
	if !strings.Contains(string(mustMarshal(res)), "forbidden") && !strings.Contains(string(mustMarshal(res)), "permission denied") {
		t.Fatalf("overwrite not refused: %v", res)
	}
	if _, err := os.Stat(filepath.Join(e.root, "shared/Pub/Secret/s.jpg")); err != nil {
		t.Fatal("Secret was destroyed by overwrite")
	}
	if len(admin.trashItems()) != 0 {
		t.Fatal("something was trashed")
	}

	// 2. upload overwrite onto an existing readable file needs delete on the folder
	e.uploadID(admin, "/shared/Pub", "f.jpg")
	code, _ := carol.upload("/shared/Pub", "f.jpg", jpegBytes(), map[string]any{"conflict": "overwrite"})
	if code != 200 {
		t.Fatalf("legit overwrite by manager failed: %d", code)
	}
	admin.putRules(
		rule("/shared/Pub", "user", carolID, "read", "create", "edit"),
		rule("/shared/Pub/Secret", "user", carolID),
	)
	code, _ = carol.upload("/shared/Pub", "f.jpg", append(jpegBytes(), 'x'), map[string]any{"conflict": "overwrite"})
	if code != 403 {
		t.Fatalf("overwrite without delete right = %d", code)
	}
	admin.putRules(
		rule("/shared/Pub", "user", carolID, "read", "create", "edit", "move", "delete"),
		rule("/shared/Pub/Secret", "user", carolID),
	)

	// 3. admin trashes Secret; carol must not see it, nor its size
	admin.mustJSON("POST", "/fs/delete", map[string]any{"paths": []string{"/shared/Pub/Secret"}}, 200)
	for _, it := range carol.trashItems() {
		if it["name"] == "Secret" {
			t.Fatalf("carol sees trashed Secret: %v", it)
		}
	}
	items := admin.trashItems()
	var secretID string
	for _, it := range items {
		if it["name"] == "Secret" {
			secretID = it["id"].(string)
		}
	}
	if secretID == "" {
		t.Fatal("admin does not see Secret in trash")
	}
	if code, _ := carol.do("POST", "/trash/restore", map[string]any{"ids": []string{secretID}}, nil); code != 200 {
		t.Fatal("restore call failed")
	}
	if _, err := os.Stat(filepath.Join(e.root, "shared/Pub/Secret")); err == nil {
		t.Fatal("carol restored Secret")
	}

	// 4. restore under a renamed path ("Secret (1)") keeps the ACL
	e.mkShared(admin, "/shared/Pub/Secret")
	res = admin.mustJSON("POST", "/trash/restore", map[string]any{"ids": []string{secretID}}, 200)
	if res["restored"].(float64) != 1 {
		t.Fatalf("restore: %v", res)
	}
	if _, err := os.Stat(filepath.Join(e.root, "shared/Pub/Secret (1)/s.jpg")); err != nil {
		t.Fatalf("restored folder missing: %v", err)
	}
	_, b = carol.do("GET", "/browse?path=/shared/Pub", nil, nil)
	if strings.Contains(string(b), "Secret (1)") {
		t.Fatalf("carol sees restored folder: %s", b)
	}
	code, b = carol.do("GET", "/browse?path=/shared/Pub/Secret%20(1)", nil, nil)
	if code == 200 {
		t.Fatalf("carol browses restored folder: %s", b)
	}
	// and an overwrite-move over the restored folder is still refused
	carol.mustJSON("POST", "/fs/mkdir", map[string]any{"path": "/personal/Secret (1)"}, 201)
	res = carol.mustJSON("POST", "/fs/move", map[string]any{"paths": []string{"/personal/Secret (1)"}, "destination": "/shared/Pub", "conflict": "overwrite"}, 200)
	if _, err := os.Stat(filepath.Join(e.root, "shared/Pub/Secret (1)/s.jpg")); err != nil {
		t.Fatalf("restored Secret (1) destroyed: %v", res)
	}
}

func mustMarshal(v any) []byte { b, _ := json.Marshal(v); return b }
