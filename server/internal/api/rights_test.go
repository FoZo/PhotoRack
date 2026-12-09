package api

import (
	"fmt"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

// authFailure reports whether the status code means "denied" (as opposed to success or a
// domain error such as a missing tool).
func denied(code int) bool { return code == 403 || code == 404 }

// TestRightsEnforcementTable runs every operation twice against a shared folder: once with
// exactly read+<required right> (must not be denied) and once with every right except it
// (must be 403).
func TestRightsEnforcementTable(t *testing.T) {
	e := newEnv(t)
	admin := e.login("alice")
	bob := e.addUser("bobby")
	bobID := e.userID("bobby")
	all := []string{"read", "create", "edit", "move", "delete", "share"}
	without := func(r string) []string {
		var out []string
		for _, x := range all {
			if x != r {
				out = append(out, x)
			}
		}
		return out
	}
	e.mkShared(admin, "/shared/Dest")
	admin.putRules(rule("/shared/Dest", "user", bobID, "read", "create"))

	type op struct {
		name string
		need string
		run  func(dir string, id int64, file string) int
	}
	ops := []op{
		{"view original", "read", func(dir string, id int64, file string) int {
			c, _ := bob.do("GET", fmt.Sprintf("/media/%d/original", id), nil, nil)
			return c
		}},
		{"thumb", "read", func(dir string, id int64, file string) int {
			c, _ := bob.do("GET", fmt.Sprintf("/media/%d/thumb/sm", id), nil, nil)
			if c == 415 {
				return 200 // no ImageMagick in the test environment: access was granted
			}
			return c
		}},
		{"favorite", "read", func(dir string, id int64, file string) int {
			c, _ := bob.do("PUT", fmt.Sprintf("/media/%d/favorite", id), nil, nil)
			return c
		}},
		{"zip download", "read", func(dir string, id int64, file string) int {
			c, _ := bob.do("POST", "/fs/download", map[string]any{"paths": []string{dir + "/" + file}}, nil)
			return c
		}},
		{"upload", "create", func(dir string, id int64, file string) int {
			c, _ := bob.do("POST", "/uploads", map[string]any{"directory": dir, "filename": "new.jpg", "size": 10}, nil)
			return c
		}},
		{"mkdir", "create", func(dir string, id int64, file string) int {
			c, _ := bob.do("POST", "/fs/mkdir", map[string]any{"path": dir + "/sub"}, nil)
			return c
		}},
		{"edit copy", "create", func(dir string, id int64, file string) int {
			c, _ := bob.do("POST", fmt.Sprintf("/media/%d/edit", id), map[string]any{"saveMode": "copy", "ops": []any{map[string]any{"op": "rotate", "degrees": 90}}}, nil)
			return c
		}},
		{"edit overwrite", "edit", func(dir string, id int64, file string) int {
			c, _ := bob.do("POST", fmt.Sprintf("/media/%d/edit", id), map[string]any{"saveMode": "overwrite", "ops": []any{map[string]any{"op": "rotate", "degrees": 90}}}, nil)
			return c
		}},
		{"patch takenAt", "edit", func(dir string, id int64, file string) int {
			c, _ := bob.do("PATCH", fmt.Sprintf("/media/%d", id), map[string]any{"takenAt": "2020-01-02T03:04:05Z"}, nil)
			return c
		}},
		{"upload overwrite", "edit", func(dir string, id int64, file string) int {
			c, _ := bob.do("POST", "/uploads", map[string]any{"directory": dir, "filename": file, "size": 10, "conflict": "overwrite"}, nil)
			return c
		}},
		{"rename", "move", func(dir string, id int64, file string) int {
			c, _ := bob.do("POST", "/fs/rename", map[string]any{"path": dir + "/" + file, "newName": "renamed.jpg"}, nil)
			return c
		}},
		{"move", "move", func(dir string, id int64, file string) int {
			c, b := bob.do("POST", "/fs/move", map[string]any{"paths": []string{dir + "/" + file}, "destination": "/shared/Dest"}, nil)
			if c == 200 && strings.Contains(string(b), `"error"`) {
				return 403
			}
			return c
		}},
		{"copy", "read", func(dir string, id int64, file string) int {
			c, b := bob.do("POST", "/fs/copy", map[string]any{"paths": []string{dir + "/" + file}, "destination": "/shared/Dest"}, nil)
			if c == 200 && strings.Contains(string(b), `"error"`) {
				return 403
			}
			return c
		}},
		{"delete", "delete", func(dir string, id int64, file string) int {
			c, _ := bob.do("POST", "/fs/delete", map[string]any{"paths": []string{dir + "/" + file}}, nil)
			return c
		}},
		{"public link", "share", func(dir string, id int64, file string) int {
			c, _ := bob.do("POST", "/links", map[string]any{"path": dir + "/" + file}, nil)
			return c
		}},
	}
	for i, o := range ops {
		for _, mode := range []string{"with", "without"} {
			dir := fmt.Sprintf("/shared/T%d%s", i, mode)
			e.mkShared(admin, dir)
			id := e.uploadID(admin, dir, "f.jpg")
			var rights []string
			switch {
			case mode == "with" && o.name == "upload overwrite":
				rights = []string{"read", "create", "edit", "delete"} // overwriting also needs delete (it trashes the old file)
			case mode == "with":
				rights = []string{"read", o.need}
			case o.need == "read":
				rights = []string{} // every non-empty set implies read: the only way to lack it is an explicit deny
			default:
				rights = without(o.need)
			}
			admin.putRules(append(e.currentRules(admin), rule(dir, "user", bobID, rights...))...)
			code := o.run(dir, id, "f.jpg")
			if mode == "with" && denied(code) {
				t.Errorf("%s with %v: denied (%d)", o.name, rights, code)
			}
			if mode == "without" && o.need == "read" && !denied(code) {
				t.Errorf("%s with explicit deny: got %d", o.name, code)
			} else if mode == "without" && o.need != "read" && code != 403 {
				t.Errorf("%s without %q: got %d, want 403", o.name, o.need, code)
			}
		}
	}
	// Moving needs create on the destination too.
	dir := "/shared/MoveNoCreate"
	e.mkShared(admin, dir)
	e.uploadID(admin, dir, "m.jpg")
	e.mkShared(admin, "/shared/RO")
	admin.putRules(append(e.currentRules(admin), rule(dir, "user", bobID, "read", "move"), rule("/shared/RO", "user", bobID, "read"))...)
	if code, b := bob.do("POST", "/fs/move", map[string]any{"paths": []string{dir + "/m.jpg"}, "destination": "/shared/RO"}, nil); code != 403 {
		t.Errorf("move into read-only destination = %d %s", code, b)
	}
	// Conflict overwrite on move/copy additionally needs edit on the destination.
	e.mkShared(admin, "/shared/OW")
	e.uploadID(admin, "/shared/OW", "m.jpg")
	admin.putRules(append(e.currentRules(admin), rule("/shared/OW", "user", bobID, "read", "create"))...)
	_, b := bob.do("POST", "/fs/copy", map[string]any{"paths": []string{dir + "/m.jpg"}, "destination": "/shared/OW", "conflict": "overwrite"}, nil)
	if !strings.Contains(string(b), `"errorCode":"forbidden"`) {
		t.Errorf("overwrite copy without edit: %s", b)
	}
	// Having no rights at all hides the folder (404), not 403.
	e.mkShared(admin, "/shared/Hidden")
	if code, _ := bob.do("POST", "/fs/mkdir", map[string]any{"path": "/shared/Hidden/x"}, nil); code != 404 {
		t.Errorf("mkdir in hidden folder = %d", code)
	}
}

func (e *env) currentRules(admin *client) []map[string]any {
	e.t.Helper()
	res := admin.mustJSON("GET", "/admin/shared-acl", nil, 200)
	var out []map[string]any
	for _, x := range res["entries"].([]any) {
		m := x.(map[string]any)
		sub := m["subject"].(map[string]any)
		out = append(out, map[string]any{"path": m["path"], "subject": map[string]any{"type": sub["type"], "id": sub["id"]}, "rights": m["rights"]})
	}
	return out
}

func TestTrashRightsAndRestore(t *testing.T) {
	e := newEnv(t)
	admin := e.login("alice")
	bob := e.login("bob")
	bobID := e.userID("bob")
	e.mkShared(admin, "/shared/T")
	e.uploadID(admin, "/shared/T", "x.jpg")
	admin.putRules(rule("/shared/T", "user", bobID, "read", "delete"))
	if code, b := bob.do("POST", "/fs/delete", map[string]any{"paths": []string{"/shared/T/x.jpg"}}, nil); code != 200 {
		t.Fatalf("delete: %d %s", code, b)
	}
	// Visible to the admin and to bob (delete right), invisible after the right is removed.
	_, b := admin.do("GET", "/trash", nil, nil)
	if !strings.Contains(string(b), "x.jpg") {
		t.Fatalf("admin trash: %s", b)
	}
	id := jm(b)["items"].([]any)[0].(map[string]any)["id"].(string)
	admin.putRules(rule("/shared/T", "user", bobID, "read", "create"))
	_, b = bob.do("GET", "/trash", nil, nil)
	if strings.Contains(string(b), "x.jpg") {
		t.Fatalf("trash visible without delete right: %s", b)
	}
	if _, b = bob.do("POST", "/trash/restore", map[string]any{"ids": []string{id}}, nil); !strings.Contains(string(b), `"restored":0`) {
		t.Fatalf("restore without delete right: %s", b)
	}
	admin.putRules(rule("/shared/T", "user", bobID, "read", "delete"))
	if _, b = bob.do("POST", "/trash/restore", map[string]any{"ids": []string{id}}, nil); !strings.Contains(string(b), `"restored":1`) {
		t.Fatalf("restore: %s", b)
	}
	if _, err := os.Stat(filepath.Join(e.root, "shared/T/x.jpg")); err != nil {
		t.Fatal("restored file missing")
	}
	// Folder with a nested denied subtree cannot be deleted by a non-admin.
	e.mkShared(admin, "/shared/T/Deny")
	admin.putRules(rule("/shared/T", "user", bobID, "read", "delete"), rule("/shared/T/Deny", "user", bobID))
	e.mkShared(admin, "/shared/Top")
	admin.putRules(rule("/shared", "user", bobID, "read", "delete"), rule("/shared/T/Deny", "user", bobID))
	if code, _ := bob.do("POST", "/fs/delete", map[string]any{"paths": []string{"/shared/T"}}, nil); code != 403 {
		t.Fatalf("delete folder containing denied subtree = %d", code)
	}
}

func TestUploadConflictOverwriteRights(t *testing.T) {
	e := newEnv(t)
	admin := e.login("alice")
	bob := e.login("bob")
	bobID := e.userID("bob")
	e.mkShared(admin, "/shared/U")
	e.uploadID(admin, "/shared/U", "a.jpg")
	admin.putRules(rule("/shared/U", "user", bobID, "read", "create"))
	if code, out := bob.upload("/shared/U", "a.jpg", jpegBytes(), map[string]any{"conflict": "overwrite"}); code != 403 {
		t.Fatalf("overwrite without edit: %d %v", code, out)
	}
	// A non-conflicting overwrite upload is just a create.
	if code, out := bob.upload("/shared/U", "b.jpg", jpegBytes(), map[string]any{"conflict": "overwrite"}); code != 200 || out["status"] != "done" {
		t.Fatalf("overwrite of a new name: %d %v", code, out)
	}
	if code, out := bob.upload("/shared/U", "a.jpg", jpegBytes(), nil); code != 200 || out["media"].(map[string]any)["name"] != "a (1).jpg" {
		t.Fatalf("rename conflict with create: %d %v", code, out)
	}
	admin.putRules(rule("/shared/U", "user", bobID, "read", "create", "edit"))
	if code, out := bob.upload("/shared/U", "a.jpg", append(jpegBytes(), 1), map[string]any{"conflict": "overwrite"}); code != 403 {
		t.Fatalf("overwrite with edit but without delete: %d %v", code, out)
	}
	admin.putRules(rule("/shared/U", "user", bobID, "read", "create", "edit", "delete"))
	if code, out := bob.upload("/shared/U", "a.jpg", append(jpegBytes(), 1), map[string]any{"conflict": "overwrite"}); code != 200 || out["status"] != "done" {
		t.Fatalf("overwrite with edit: %d %v", code, out)
	}
}
