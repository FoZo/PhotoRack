package api

import (
	"fmt"
	"io"
	"net/http"
	"strings"
	"testing"
)

// Public links follow the link owner's current access: a nested folder the owner is denied
// (even when the rule is added after the link was created) is invisible in browse, media,
// original and zip, and link responses use paths relative to the link root.
func TestPublicLinkRespectsNestedDeny(t *testing.T) {
	e := newEnv(t)
	admin := e.login("alice")
	bob := e.addUser("bobby")
	anon := &client{e: e}
	bobID := e.userID("bobby")
	e.mkShared(admin, "/shared/Pub")
	e.mkShared(admin, "/shared/Pub/Secret")
	pubID := e.uploadID(admin, "/shared/Pub", "open.jpg")
	secID := e.uploadID(admin, "/shared/Pub/Secret", "secret.jpg")
	admin.putRules(rule("/shared/Pub", "user", bobID, "read", "share"))
	lk := bob.mustJSON("POST", "/links", map[string]any{"path": "/shared/Pub"}, 201)
	tok := lk["token"].(string)

	info := anon.mustJSON("GET", "/public/"+tok, nil, 200)
	if s := fmt.Sprint(info); !strings.Contains(s, "Secret") || !strings.Contains(s, "open.jpg") {
		t.Fatalf("baseline link should list everything bob may read: %s", s)
	}
	if strings.Contains(fmt.Sprint(info), "/shared") {
		t.Fatalf("link response leaks real path: %v", info)
	}

	// A deny added later must take effect on the existing link.
	admin.putRules(rule("/shared/Pub", "user", bobID, "read", "share"), rule("/shared/Pub/Secret", "user", bobID))
	info = anon.mustJSON("GET", "/public/"+tok, nil, 200)
	if s := fmt.Sprint(info); strings.Contains(s, "Secret") || strings.Contains(s, "secret.jpg") || !strings.Contains(s, "open.jpg") {
		t.Fatalf("link shows denied folder: %s", s)
	}
	if code, _ := anon.do("GET", "/public/"+tok+"/browse?path=/Secret", nil, nil); code != 404 {
		t.Fatalf("browse denied folder = %d", code)
	}
	for _, suffix := range []string{"original", "thumb/sm"} {
		if code, _ := anon.do("GET", fmt.Sprintf("/public/%s/media/%d/%s", tok, secID, suffix), nil, nil); code != 404 {
			t.Fatalf("denied media %s = %d", suffix, code)
		}
	}
	if code, _ := anon.do("GET", fmt.Sprintf("/public/%s/media/%d/original", tok, pubID), nil, nil); code != 200 {
		t.Fatalf("allowed media = %d", code)
	}
	_, b := anon.do("POST", "/public/"+tok+"/download", map[string]any{"paths": []string{"/"}}, nil)
	url := jm(b)["url"].(string)
	resp, err := http.Get(e.ts.URL + url)
	if err != nil {
		t.Fatal(err)
	}
	zb, _ := io.ReadAll(resp.Body)
	resp.Body.Close()
	if strings.Contains(string(zb), "secret.jpg") || !strings.Contains(string(zb), "open.jpg") {
		t.Fatal("zip of public link contains denied content (or lacks allowed content)")
	}

	// Creating a link over a subtree with denied folders is refused.
	if code, _ := bob.do("POST", "/links", map[string]any{"path": "/shared/Pub"}, nil); code != 403 {
		t.Fatalf("link over a subtree with denied folders = %d", code)
	}
}

// A zip token minted by a logged-in user cannot be redeemed by anybody else.
func TestDownloadTokenBoundToCreator(t *testing.T) {
	e := newEnv(t)
	alice, bob := e.login("alice"), e.login("bob")
	e.uploadID(alice, "/personal", "p.jpg")
	res := alice.mustJSON("POST", "/fs/download", map[string]any{"paths": []string{"/personal"}}, 200)
	url := res["url"].(string)
	if resp, _ := bob.raw("GET", strings.TrimPrefix(url, "/api/v1"), nil); resp.StatusCode != 404 {
		t.Fatalf("other user redeemed the token: %d", resp.StatusCode)
	}
	if resp, _ := (&client{e: e}).raw("GET", strings.TrimPrefix(url, "/api/v1"), nil); resp.StatusCode != 404 {
		t.Fatalf("anonymous request redeemed the token: %d", resp.StatusCode)
	}
	if resp, b := alice.raw("GET", strings.TrimPrefix(url, "/api/v1"), nil); resp.StatusCode != 200 || len(b) < 4 {
		t.Fatalf("creator could not redeem the token: %d", resp.StatusCode)
	}
	// Outstanding tokens per user are bounded.
	for i := 0; i < maxDownloadsPerUser+10; i++ {
		alice.mustJSON("POST", "/fs/download", map[string]any{"paths": []string{"/personal"}}, 200)
	}
	e.srv.downloads.mu.Lock()
	n := len(e.srv.downloads.m)
	e.srv.downloads.mu.Unlock()
	if n > maxDownloadsPerUser {
		t.Fatalf("%d outstanding tokens", n)
	}
}

// A search term must not match the owner's real path above a received share root.
func TestSearchDoesNotMatchRealPathAboveShareRoot(t *testing.T) {
	e := newEnv(t)
	alice, bob := e.login("alice"), e.login("bob")
	alice.mustJSON("POST", "/fs/mkdir", map[string]any{"path": "/personal/Trip"}, 201)
	e.uploadID(alice, "/personal/Trip", "pic.jpg")
	alice.mustJSON("POST", "/shares", map[string]any{"path": "/personal/Trip", "username": "bob", "rights": []string{"read"}}, 201)
	total := func(q string) float64 {
		return bob.mustJSON("GET", "/search?q="+q+"&scope=all", nil, 200)["total"].(float64)
	}
	if total("trip") != 1 {
		t.Fatal("share folder name should be searchable")
	}
	if total("alice") != 0 || total("users") != 0 {
		t.Fatal("search matched the owner's real path above the share root")
	}
}
