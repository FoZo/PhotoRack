package api

import (
	"strings"
	"testing"
)

// mediaOrder returns the media names of a listing in the order the server sent them.
func mediaOrder(res map[string]any) string {
	var out []string
	ms, _ := res["media"].([]any)
	for _, m := range ms {
		out = append(out, m.(map[string]any)["name"].(string))
	}
	return strings.Join(out, ",")
}

func TestBrowseRecursive(t *testing.T) {
	e := newEnv(t)
	admin, bob := e.login("alice"), e.login("bob")
	bobID := e.userID("bob")
	for _, p := range []string{"/shared/Trip", "/shared/Trip/Day1", "/shared/Trip/Day1/Beach", "/shared/Trip/Private", "/shared/Other"} {
		e.mkShared(admin, p)
	}
	e.uploadID(admin, "/shared/Trip", "a.jpg")
	e.uploadID(admin, "/shared/Trip/Day1", "b.jpg")
	e.uploadID(admin, "/shared/Trip/Day1/Beach", "c.jpg")
	e.uploadID(admin, "/shared/Trip/Private", "secret.jpg")
	e.uploadID(admin, "/shared/Other", "other.jpg")
	admin.putRules(rule("/shared/Trip", "user", bobID, "read"), rule("/shared/Trip/Private", "user", bobID))

	// Without the flag only the folder's own files are listed.
	res := bob.mustJSON("GET", "/browse?path=/shared/Trip&sort=name&order=asc", nil, 200)
	if mediaOrder(res) != "a.jpg" || res["total"].(float64) != 1 {
		t.Fatalf("plain browse: %v", res)
	}
	// With it the whole readable tree, sorted, without the denied subfolder or other folders.
	res = bob.mustJSON("GET", "/browse?path=/shared/Trip&recursive=true&sort=name&order=asc", nil, 200)
	if mediaOrder(res) != "a.jpg,b.jpg,c.jpg" || res["total"].(float64) != 3 {
		t.Fatalf("recursive browse: %v", res)
	}
	if strings.Join(folderNames(res), ",") != "Day1" {
		t.Fatalf("recursive browse still lists the subfolders: %v", folderNames(res))
	}
	res = bob.mustJSON("GET", "/browse?path=/shared/Trip&recursive=true&sort=name&order=desc&offset=1&limit=1", nil, 200)
	if mediaOrder(res) != "b.jpg" || res["total"].(float64) != 3 {
		t.Fatalf("recursive paging: %v", res)
	}
	res = bob.mustJSON("GET", "/browse?path=/shared/Trip/Day1&recursive=true&sort=name&order=asc", nil, 200)
	if mediaOrder(res) != "b.jpg,c.jpg" {
		t.Fatalf("recursive subfolder: %v", res)
	}
	// The type filter applies to the whole tree.
	if res = bob.mustJSON("GET", "/browse?path=/shared/Trip&recursive=true&type=video", nil, 200); mediaOrder(res) != "" || res["total"].(float64) != 0 {
		t.Fatalf("recursive videos: %v", res)
	}
	if res = bob.mustJSON("GET", "/browse?path=/shared/Trip&recursive=true&type=image", nil, 200); res["total"].(float64) != 3 {
		t.Fatalf("recursive photos: %v", res)
	}
	// An admin sees the denied subfolder too.
	res = admin.mustJSON("GET", "/browse?path=/shared/Trip&recursive=true&sort=name&order=asc", nil, 200)
	if mediaOrder(res) != "a.jpg,b.jpg,c.jpg,secret.jpg" {
		t.Fatalf("admin recursive: %v", res)
	}
	// The personal space works the same way and never shows another user's files.
	e.mkShared(bob, "/personal/X")
	e.mkShared(bob, "/personal/X/Y")
	e.uploadID(bob, "/personal/X", "p.jpg")
	e.uploadID(bob, "/personal/X/Y", "q.jpg")
	res = bob.mustJSON("GET", "/browse?path=/personal/X&recursive=true&sort=name&order=asc", nil, 200)
	if mediaOrder(res) != "p.jpg,q.jpg" {
		t.Fatalf("personal recursive: %v", res)
	}
	res = bob.mustJSON("GET", "/browse?path=/personal&recursive=true&sort=name&order=asc", nil, 200)
	if mediaOrder(res) != "p.jpg,q.jpg" {
		t.Fatalf("personal root recursive: %v", res)
	}
}
