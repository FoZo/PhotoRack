package api

import (
	"bytes"
	"fmt"
	"image/jpeg"
	"net/url"
	"strings"
	"testing"

	"photorack/internal/develop"
)

func TestDevelopRecipes(t *testing.T) {
	e := newEnv(t)
	alice, bob := e.login("alice"), e.login("bob")
	list := func(c interface {
		mustJSON(string, string, any, int) map[string]any
	}) []any {
		return c.mustJSON("GET", "/develop/recipes", nil, 200)["recipes"].([]any)
	}
	if n := len(list(alice)); n != 0 {
		t.Fatalf("%d recipes at first", n)
	}
	one := alice.mustJSON("POST", "/develop/recipes", map[string]any{"name": " Лято ", "settings": map[string]any{"contrast": 10}}, 200)
	if one["name"] != "Лято" {
		t.Fatalf("saved %v", one)
	}
	// The same name replaces.
	two := alice.mustJSON("POST", "/develop/recipes", map[string]any{"name": "Лято", "settings": map[string]any{"contrast": 25}}, 200)
	got := list(alice)
	if two["id"] != one["id"] || len(got) != 1 || got[0].(map[string]any)["settings"].(map[string]any)["contrast"].(float64) != 25 {
		t.Fatalf("after saving again: %v", got)
	}
	for _, in := range []map[string]any{
		{"name": "  ", "settings": map[string]any{}},
		{"name": strings.Repeat("я", 61), "settings": map[string]any{}},
		{"name": "a\nb", "settings": map[string]any{}},
		{"name": "x", "settings": map[string]any{"contrast": 101}},
	} {
		if code, _ := alice.do("POST", "/develop/recipes", in, nil); code != 400 {
			t.Errorf("%v: %d", in, code)
		}
	}
	// Recipes are private to their user.
	path := fmt.Sprintf("/develop/recipes/%d", int64(one["id"].(float64)))
	if n := len(list(bob)); n != 0 {
		t.Errorf("bob sees %d recipes of alice", n)
	}
	if code, _ := bob.do("DELETE", path, nil, nil); code != 404 {
		t.Errorf("bob deleted alice's recipe: %d", code)
	}
	if code, _ := alice.do("DELETE", path, nil, nil); code != 204 {
		t.Errorf("delete: %d", code)
	}
	if n := len(list(alice)); n != 0 {
		t.Errorf("%d recipes after deleting", n)
	}
}

func TestDevelopFilms(t *testing.T) {
	e := newEnv(t)
	e.srv.Develop = develop.NewEngine(fakeRaw)
	admin, user := e.login("alice"), e.login("bob") // alice is the administrator
	own := func() (out []map[string]any) {
		for _, f := range user.mustJSON("GET", "/develop/films", nil, 200)["films"].([]any) {
			if m := f.(map[string]any); m["group"] == "own" {
				out = append(out, m)
			}
		}
		return out
	}
	if n := len(user.mustJSON("GET", "/develop/films", nil, 200)["films"].([]any)); n != len(develop.Films) || len(own()) != 0 {
		t.Fatalf("%d films at first", n)
	}
	// A table that makes everything black.
	cube := []byte("LUT_3D_SIZE 2\n" + strings.Repeat("0 0 0\n", 8))
	add := "/develop/films?name=" + url.QueryEscape("classic chrome_sRGB.cube")
	if code, _ := user.do("POST", add, cube, nil); code != 403 {
		t.Errorf("a user added a film: %d", code)
	}
	f := admin.mustJSON("POST", add, cube, 200)
	if again := admin.mustJSON("POST", add, cube, 200); f["name"] != "classic chrome" || again["id"] != f["id"] || len(own()) != 1 {
		t.Fatalf("added %v, then %v", f, again)
	}
	for name, body := range map[string][]byte{"x.cube": []byte("hello"), "velvia_DisplayP3.cube": cube} {
		if code, b := admin.do("POST", "/develop/films?name="+name, body, nil); code != 400 || !strings.Contains(string(b), "bad_lut") {
			t.Errorf("%s: %d %s", name, code, b)
		}
	}
	// Everybody can develop with it.
	user.mustJSON("POST", "/fs/mkdir", map[string]any{"path": "/personal/Raws"}, 201)
	_, up := user.upload("/personal/Raws", "DSC_1.nef", append([]byte("II*\x00"), make([]byte, 200)...), nil)
	base := fmt.Sprintf("/media/%d/develop", int64(up["media"].(map[string]any)["id"].(float64)))
	bright := func(film any, amount int, want int) uint32 {
		t.Helper()
		code, b := user.do("POST", base+"/preview", map[string]any{"settings": map[string]any{"film": film, "filmAmount": amount}}, nil)
		if code != want {
			t.Fatalf("film %v: %d %s", film, code, b)
		}
		if code != 200 {
			return 0
		}
		img, err := jpeg.Decode(bytes.NewReader(b))
		if err != nil {
			t.Fatal(err)
		}
		_, g, _, _ := img.At(30, 12).RGBA()
		return g >> 8
	}
	if plain, film := bright("", 0, 200), bright(f["id"], 100, 200); plain < 100 || film > 5 {
		t.Errorf("plain %d, film %d", plain, film)
	}
	bright("std:kodak-portra-400", 100, 200)
	bright("std:nothing", 100, 400)
	bright("own:999", 100, 400)
	bright("x", 100, 400)
	path := "/develop/films/" + f["id"].(string)
	if code, _ := user.do("DELETE", path, nil, nil); code != 403 {
		t.Errorf("a user removed a film: %d", code)
	}
	if code, _ := admin.do("DELETE", path, nil, nil); code != 204 || len(own()) != 0 {
		t.Errorf("remove: %d", code)
	}
	if code, _ := admin.do("DELETE", "/develop/films/std:kodak-portra-400", nil, nil); code != 404 {
		t.Errorf("a built-in film was removed: %d", code)
	}
	bright(f["id"], 100, 400)
}
