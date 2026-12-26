package api

import (
	"net/http"
	"strings"
	"testing"
)

func TestThemeSetting(t *testing.T) {
	e := newEnv(t)
	bob := e.login("bob")
	st := bob.mustJSON("PUT", "/me/settings", map[string]any{"theme": map[string]any{"name": "ocean", "accent": "#aa00ff", "bgLight": "", "bgDark": "#000000"}}, 200)
	th := st["theme"].(map[string]any)
	if th["name"] != "ocean" || th["accent"] != "#aa00ff" || th["bgLight"] != "" || th["bgDark"] != "#000000" {
		t.Fatalf("theme %v", th)
	}
	// Other settings leave it alone.
	st = bob.mustJSON("PUT", "/me/settings", map[string]any{"defaultView": "folders"}, 200)
	if st["theme"].(map[string]any)["name"] != "ocean" {
		t.Fatalf("theme lost: %v", st)
	}
	for _, bad := range []map[string]any{{"name": "a b"}, {"accent": "red"}, {"accent": "#ABCDEF"}, {"bgDark": "#000000;}"}, {"bgLight": "url(x)"}} {
		bob.mustJSON("PUT", "/me/settings", map[string]any{"theme": bad}, 400)
	}
}

func TestLoginPicture(t *testing.T) {
	e := newEnv(t)
	admin, bob, anon := e.login("alice"), e.login("bob"), &client{e: e}
	if v := anon.mustJSON("GET", "/meta/info", nil, 200)["loginPicture"]; v != "" {
		t.Fatalf("picture %v", v)
	}
	anon.mustJSON("GET", "/meta/login-picture", nil, 404)
	bob.mustJSON("PUT", "/admin/login-picture?name=a.jpg", map[string]any{"mediaId": 1}, 403)
	bob.mustJSON("DELETE", "/admin/login-picture", nil, 403)
	raw := map[string]string{"Content-Type": "application/octet-stream"}
	for _, name := range []string{"a.svg", "a.html", "a.mp4", "a", "a.jpg"} { // the last one: no picture inside
		if code, b := admin.do("PUT", "/admin/login-picture?name="+name, []byte("<svg onload=x>"), raw); code != 400 {
			t.Fatalf("%s: %d %s", name, code, b)
		}
	}
	// A photo the administrator cannot read cannot be made public either.
	private := e.uploadID(bob, "/personal", "private.jpg")
	admin.mustJSON("PUT", "/admin/login-picture", map[string]any{"mediaId": private}, 404)

	if _, err := e.srv.DB.W.Exec(`INSERT INTO branding(key,data,hash,updated_at) VALUES('login',x'52494646','abc',1)`); err != nil {
		t.Fatal(err)
	}
	if v := anon.mustJSON("GET", "/meta/info", nil, 200)["loginPicture"]; v != "abc" {
		t.Fatalf("picture %v", v)
	}
	get := func(q, etag string) *http.Response {
		req, _ := http.NewRequest("GET", e.ts.URL+"/api/v1/meta/login-picture"+q, nil)
		req.Header.Set("If-None-Match", etag)
		res, err := http.DefaultClient.Do(req)
		if err != nil {
			t.Fatal(err)
		}
		res.Body.Close()
		return res
	}
	if r := get("?v=abc", ""); r.StatusCode != 200 || r.Header.Get("Content-Type") != "image/webp" || !strings.Contains(r.Header.Get("Cache-Control"), "immutable") {
		t.Fatalf("%d %v", r.StatusCode, r.Header)
	}
	if r := get("?v=old", ""); strings.Contains(r.Header.Get("Cache-Control"), "immutable") {
		t.Fatal("an old address must not be cached")
	}
	if r := get("", `"abc"`); r.StatusCode != 304 {
		t.Fatalf("etag: %d", r.StatusCode)
	}
	admin.mustJSON("DELETE", "/admin/login-picture", nil, 204)
	anon.mustJSON("GET", "/meta/login-picture", nil, 404)
}
