package api

import (
	"fmt"
	"io"
	"net/http"
	"net/http/cookiejar"
	"net/url"
	"strings"
	"testing"

	"photorack/internal/auth"
)

// browser is a client that signs in with cookies.
type browser struct {
	e *env
	c *http.Client
}

func (e *env) browser() *browser {
	jar, _ := cookiejar.New(nil)
	return &browser{e, &http.Client{Jar: jar}}
}

func (b *browser) do(method, path, body string) (int, map[string]any) {
	b.e.t.Helper()
	req, _ := http.NewRequest(method, b.e.ts.URL+"/api/v1"+path, strings.NewReader(body))
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("X-PhotoRack-Request", "1")
	resp, err := b.c.Do(req)
	if err != nil {
		b.e.t.Fatal(err)
	}
	defer resp.Body.Close()
	out, _ := io.ReadAll(resp.Body)
	if len(out) == 0 || out[0] != '{' {
		return resp.StatusCode, nil
	}
	return resp.StatusCode, jm(out)
}

func (b *browser) must(method, path, body string, want int) map[string]any {
	b.e.t.Helper()
	code, out := b.do(method, path, body)
	if code != want {
		b.e.t.Fatalf("%s %s = %d (want %d): %v", method, path, code, want, out)
	}
	return out
}

func (b *browser) who() string {
	b.e.t.Helper()
	return b.must("GET", "/auth/me", "", 200)["user"].(map[string]any)["username"].(string)
}

func (b *browser) cookie(name string) string {
	u, _ := url.Parse(b.e.ts.URL)
	for _, c := range b.c.Jar.Cookies(u) {
		if c.Name == name {
			return c.Value
		}
	}
	return ""
}

func adminBrowser(e *env) *browser {
	e.t.Helper()
	e.srv.Cfg.InsecureCookies = true // the test server speaks http
	b := e.browser()
	b.must("POST", "/auth/login", `{"username":"alice","password":"alice-password-1"}`, 200)
	e.setFull("alice", true, true)
	return b
}

func TestLoginAs(t *testing.T) {
	e := newEnv(t)
	e.srv.loginRL = auth.NewLimiter(100, 100)
	bobClient := e.login("bob")
	bobClient.mkdir("/personal/Bobs")
	b := adminBrowser(e)
	bob := e.userID("bob")
	as := fmt.Sprintf("/admin/users/%d/login-as", bob)

	// Only with effective full access, only for ordinary accounts, never for oneself.
	e.setFull("alice", true, false)
	b.must("POST", as, "", 403)
	e.setFull("alice", true, true)
	b.must("POST", fmt.Sprintf("/admin/users/%d/login-as", e.userID("alice")), "", 403)
	e.setFull("bob", true, false)
	b.must("POST", as, "", 403)
	e.setFull("bob", false, false)
	if code, _ := bobClient.do("POST", fmt.Sprintf("/admin/users/%d/login-as", e.userID("alice")), nil, nil); code != 403 {
		t.Fatalf("bob signs in as alice: %d", code)
	}
	if code, _ := e.login("alice").do("POST", as, nil, nil); code == 204 {
		t.Fatal("works without cookies")
	}

	b.must("POST", as, "", 204)
	me := b.must("GET", "/auth/me", "", 200)
	if me["user"].(map[string]any)["username"] != "bob" || me["actingBy"].(map[string]any)["username"] != "alice" {
		t.Fatalf("me: %v", me)
	}
	if e.auditCount("login_as", "bob") != 1 {
		t.Fatal("not in the audit log")
	}
	// Works in bob's space, under both names in the log.
	b.must("GET", "/browse?path=/personal/Bobs", "", 200)
	b.must("POST", "/fs/mkdir", `{"path":"/personal/ByAlice"}`, 201)
	bobClient.mustJSON("GET", "/browse?path=/personal/ByAlice", nil, 200)
	var n int
	e.srv.DB.R.QueryRow(`SELECT COUNT(*) FROM audit WHERE user_id=? AND username='bob (by alice)'`, bob).Scan(&n)
	if n == 0 {
		t.Fatal("the change is not marked as made by alice")
	}
	// Out of reach.
	for _, x := range [][3]string{
		{"POST", "/auth/password", `{"currentPassword":"bob-password-1","newPassword":"another-password-1"}`},
		{"POST", "/auth/totp/setup", `{"password":"bob-password-1"}`},
		{"GET", "/auth/passkeys", ""},
		{"GET", "/auth/sessions", ""},
		{"POST", "/auth/sessions/revoke-others", ""},
		{"GET", "/auth/allowed-ips", ""},
		{"POST", "/vaults", `{}`},
		{"POST", "/vaults/1/unlock", `{}`},
	} {
		if _, out := b.do(x[0], x[1], x[2]); out == nil || out["error"].(map[string]any)["code"] != "not_while_acting" {
			t.Errorf("%s %s: %v", x[0], x[1], out)
		}
	}
	b.must("GET", "/vaults", "", 200)
	b.must("GET", "/admin/users", "", 403)
	b.must("POST", as, "", 403)

	// And back.
	b.must("POST", "/auth/login-as/end", "", 204)
	if b.who() != "alice" || b.must("GET", "/auth/me", "", 200)["actingBy"] != nil || b.cookie("photorack_session_own") != "" {
		t.Fatal("not back at alice's account")
	}
	b.must("POST", "/auth/login-as/end", "", 409)
	if e.auditCount("login_as_end", "bob") != 1 {
		t.Fatal("the end is not in the audit log")
	}
	e.srv.DB.R.QueryRow(`SELECT COUNT(*) FROM sessions WHERE parent_id IS NOT NULL`).Scan(&n)
	if n != 0 {
		t.Fatalf("%d sessions left", n)
	}
}

func TestLoginAsEnds(t *testing.T) {
	e := newEnv(t)
	e.srv.loginRL = auth.NewLimiter(100, 100)
	e.srv.Cfg.Require2FA = false
	b := adminBrowser(e)
	bob, alice := e.userID("bob"), e.userID("alice")
	as := fmt.Sprintf("/admin/users/%d/login-as", bob)
	start := func() { t.Helper(); b.must("POST", as, "", 204) }

	// The administrator loses full access: over at once.
	start()
	e.setFull("alice", false, true)
	b.must("GET", "/auth/me", "", 401)
	e.setFull("alice", true, true)
	b.must("GET", "/auth/me", "", 401) // and for good
	b.must("POST", "/auth/login-as/end", "", 204)
	if b.who() != "alice" {
		t.Fatal("not back")
	}
	// The user becomes an administrator.
	start()
	e.srv.DB.W.Exec(`UPDATE users SET is_admin=1 WHERE id=?`, bob)
	b.must("GET", "/auth/me", "", 401)
	e.srv.DB.W.Exec(`UPDATE users SET is_admin=0 WHERE id=?`, bob)
	b.must("POST", "/auth/login-as/end", "", 204)
	// The user's allowed addresses do not stop the administrator, and mandatory two-step
	// verification of the user is not asked of them.
	start()
	e.srv.DB.W.Exec(`UPDATE users SET allowed_ips='203.0.113.9' WHERE id=?`, bob)
	e.srv.Cfg.Require2FA = true
	b.must("GET", "/browse?path=/personal", "", 200)
	e.srv.Cfg.Require2FA = false
	// The administrator's own session is revoked.
	e.srv.Auth.RevokeOthers(t.Context(), alice, "")
	b.must("GET", "/auth/me", "", 401)
	b.must("POST", "/auth/login-as/end", "", 401)
	if b.cookie("photorack_session") != "" || b.cookie("photorack_session_own") != "" {
		t.Fatal("cookies left")
	}

	// Signing out while signed in as bob signs alice out as well.
	b.must("POST", "/auth/login", `{"username":"bob","password":"bob-password-1"}`, 401) // address not allowed
	e.srv.DB.W.Exec(`UPDATE users SET totp_enabled=0, allowed_ips='' WHERE id IN (?,?)`, alice, bob)
	b = adminBrowser(e)
	start()
	own := b.cookie("photorack_session_own")
	b.must("POST", "/auth/logout", "", 204)
	if _, _, err := e.srv.Auth.Lookup(t.Context(), own); err == nil {
		t.Fatal("alice's session is still open")
	}
}

func TestPasskeyFullAccess(t *testing.T) {
	e := newEnv(t)
	e.srv.Cfg.BaseURL, e.srv.Cfg.BaseOrigin = "https://photos.example.test", "https://photos.example.test"
	e.srv.loginRL = auth.NewLimiter(100, 100)
	alice := e.login("alice")
	e.setFull("alice", true, false)
	k := &softKey{rpID: "photos.example.test", origin: "https://photos.example.test"}
	active := func(c *client) bool {
		t.Helper()
		return c.mustJSON("GET", "/auth/me", nil, 200)["user"].(map[string]any)["fullAccessActive"] == true
	}
	opts := alice.mustJSON("POST", "/auth/passkeys/register/begin", map[string]any{"password": "alice-password-1"}, 200)
	id := alice.mustJSON("POST", "/auth/passkeys/register/finish", map[string]any{"credential": k.create(t, opts)}, 200)["id"].(float64)

	// Signed in with the password: no full access, though the account has a passkey.
	if active(alice) || active(e.login("alice")) {
		t.Fatal("full access with a password only")
	}
	alice.mustJSON("GET", "/browse?path=/users", nil, 404)
	// And no way to get there from the password alone.
	for _, x := range [][3]string{
		{"POST", "/auth/totp/setup", "password"}, {"POST", "/auth/email-2fa/setup", "password"},
		{"POST", "/auth/passkeys/register/begin", "password"}, {"DELETE", fmt.Sprintf("/auth/passkeys/%d", int(id)), ""},
	} {
		if code, out := alice.do(x[0], x[1], map[string]any{"password": "alice-password-1", "email": "a@example.test"}, nil); code != 403 || !strings.Contains(string(out), "passkey_needed") {
			t.Errorf("%s %s: %d %s", x[0], x[1], code, out)
		}
	}

	anon := &client{e: e}
	begin := anon.mustJSON("POST", "/auth/passkey/login/begin", nil, 200)
	res := anon.mustJSON("POST", "/auth/passkey/login/finish", map[string]any{"token": begin["token"], "credential": k.get(t, begin["options"].(map[string]any), k.handle), "client": "mobile"}, 200)
	if res["user"].(map[string]any)["fullAccessActive"] != true {
		t.Fatalf("sign-in: %v", res)
	}
	withKey := &client{e: e, token: res["token"].(string)}
	if !active(withKey) {
		t.Fatal("no full access with a passkey")
	}
	withKey.mustJSON("PUT", "/me/settings", map[string]any{"language": "bg"}, 200)
	if n := withKey.mustJSON("GET", "/browse?path=/users", nil, 200)["name"]; n != "Всички потребители" {
		t.Fatalf("name: %v", n)
	}
	if n := withKey.mustJSON("GET", "/browse?path=/users&lang=de", nil, 200)["name"]; n != "Alle Benutzer" {
		t.Fatalf("name: %v", n)
	}
	e.setFull("alice", false, false)
	if active(withKey) {
		t.Fatal("a passkey gives full access without the flag")
	}
}
