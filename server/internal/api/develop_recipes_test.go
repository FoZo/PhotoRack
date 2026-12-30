package api

import (
	"fmt"
	"strings"
	"testing"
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
