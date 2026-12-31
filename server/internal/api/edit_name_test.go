package api

import (
	"fmt"
	"os"
	"path/filepath"
	"testing"
)

// fakeMagick reports 200x150 for every picture and "edits" it by writing other bytes.
const fakeMagick = `#!/bin/sh
for last; do :; done
if [ "$last" = info: ]; then echo "200 150"; exit 0; fi
echo "edited $$" > "${last#*:}"
`

// Overwriting DSCF0001.JPG keeps the name, and with it the id, the favorite and the albums.
func TestEditKeepsNameAndID(t *testing.T) {
	e := newEnv(t)
	bin := filepath.Join(t.TempDir(), "magick")
	if err := os.WriteFile(bin, []byte(fakeMagick), 0o755); err != nil {
		t.Fatal(err)
	}
	e.srv.Tools.Magick = bin
	alice := e.login("alice")
	turn := []any{map[string]any{"op": "rotate", "degrees": 90}}
	for i, name := range []string{"DSCF0001.JPG", "phone.jpg", "Mixed.Jpg"} {
		abs := filepath.Join(e.root, "shared/Family", name)
		if err := os.WriteFile(abs, []byte(fmt.Sprintf("picture %d", i)), 0o644); err != nil {
			t.Fatal(err)
		}
		id, err := e.srv.Scan.IndexFile(t.Context(), "shared/Family/"+name)
		if err != nil {
			t.Fatal(err)
		}
		if code, b := alice.do("PUT", fmt.Sprintf("/media/%d/favorite", id), nil, nil); code >= 300 {
			t.Fatalf("favorite: %d %s", code, b)
		}
		before := alice.mustJSON("GET", fmt.Sprintf("/media/%d", id), nil, 200)
		m := alice.mustJSON("POST", fmt.Sprintf("/media/%d/edit", id), map[string]any{"saveMode": "overwrite", "ops": turn}, 200)
		if m["name"] != name || int64(m["id"].(float64)) != id || m["favorite"] != true {
			t.Fatalf("%s after the edit: %v", name, m)
		}
		if m["thumbVersion"] == before["thumbVersion"] {
			t.Fatalf("%s: the picture changed but not its version", name)
		}
		if _, err := os.Stat(abs); err != nil {
			t.Fatal(err)
		}
		c := alice.mustJSON("POST", fmt.Sprintf("/media/%d/edit", id), map[string]any{"saveMode": "copy", "ops": turn}, 200)
		if int64(c["id"].(float64)) == id {
			t.Fatalf("%s: a copy with the id of the original", name)
		}
	}
	if ents, _ := os.ReadDir(filepath.Join(e.root, "shared/Family")); len(ents) != 6 {
		t.Fatalf("files: %v", ents)
	}
}
