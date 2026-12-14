package api

import (
	"encoding/json"
	"net"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"photorack/internal/auth"
)

func (e *env) trustLoopback() {
	_, loop, _ := net.ParseCIDR("127.0.0.0/8")
	e.srv.Cfg.TrustedProxies = append(e.srv.Cfg.TrustedProxies, loop)
}

func solveCaptcha(t *testing.T, body map[string]any) map[string]any {
	t.Helper()
	raw, _ := json.Marshal(body["captcha"])
	var c auth.PowChallenge
	if json.Unmarshal(raw, &c) != nil || c.Salt == "" {
		t.Fatalf("no challenge in %v", body)
	}
	nonces := []int64{}
	for i := 0; i < c.Count; i++ {
		n := int64(0)
		for !auth.PowValid(c.Salt, i, n, c.Bits) {
			n++
		}
		nonces = append(nonces, n)
	}
	return map[string]any{"salt": c.Salt, "expires": c.Expires, "bits": c.Bits, "count": c.Count, "sig": c.Sig, "nonces": nonces}
}

func TestSecuritySettingsAccess(t *testing.T) {
	e := newEnv(t)
	bob := e.login("bob")
	for _, x := range [][2]string{{"GET", "/admin/security"}, {"PATCH", "/admin/security"}, {"POST", "/admin/security/unlock"}, {"PUT", "/admin/security/notifications"}, {"POST", "/admin/security/notifications/x/test"}} {
		if code, _ := bob.do(x[0], x[1], map[string]any{}, nil); code != 403 {
			t.Errorf("%s %s as a user: %d", x[0], x[1], code)
		}
	}
}

func TestCaptcha(t *testing.T) {
	e := newEnv(t)
	e.srv.pow.Bits = 6
	e.trustLoopback()
	admin := e.login("alice")
	c := &client{e: e}

	// Off by default: five failures, no challenge.
	if code, _ := c.loginAs("bob", "wrong-password-x", "1.1.1.1", nil); code != 401 {
		t.Fatalf("captcha must be off by default: %d", code)
	}
	admin.mustJSON("PATCH", "/admin/security", map[string]any{"captcha": "auto"}, 200)
	if code, _ := c.loginAs("bob", "wrong-password-x", "1.1.1.1", nil); code != 401 {
		t.Fatalf("second attempt: %d", code)
	}
	code, out := c.loginAs("bob", "bob-password-1", "1.1.1.1", nil)
	if code != 428 || out["error"].(map[string]any)["code"] != "captcha_required" {
		t.Fatalf("third attempt without captcha: %d %v", code, out)
	}
	// Other addresses are not bothered; an account that does not exist behaves the same.
	if code, _ := c.loginAs("bob", "bob-password-1", "2.2.2.2", nil); code != 200 {
		t.Fatalf("other address: %d", code)
	}
	for i := 0; i < 2; i++ {
		c.loginAs("ghost", "wrong-password-x", "5.5.5.5", nil)
	}
	if code, _ := c.loginAs("ghost", "wrong-password-x", "5.5.5.5", nil); code != 428 {
		t.Fatalf("unknown account reveals itself: %d", code)
	}
	ans := solveCaptcha(t, out)
	if code, _ := c.loginAs("bob", "bob-password-1", "3.3.3.3", map[string]any{"captcha": ans}); code != 200 {
		t.Fatalf("captcha not needed there: %d", code)
	}
	if code, _ := c.loginAs("bob", "bob-password-1", "1.1.1.1", map[string]any{"captcha": ans}); code != 200 {
		t.Fatalf("with captcha: %d", code)
	}
	// Always: every sign-in needs a fresh answer.
	admin.mustJSON("PATCH", "/admin/security", map[string]any{"captcha": "always"}, 200)
	code, out = c.loginAs("bob", "bob-password-1", "4.4.4.4", map[string]any{"captcha": ans})
	if code != 428 {
		t.Fatalf("used answer accepted: %d", code)
	}
	if code, _ := c.loginAs("bob", "bob-password-1", "4.4.4.4", map[string]any{"captcha": solveCaptcha(t, out)}); code != 200 {
		t.Fatalf("always: %d", code)
	}
}

func TestLockoutSettingsAndUnlock(t *testing.T) {
	e := newEnv(t)
	e.trustLoopback()
	admin := e.login("alice")
	c := &client{e: e}
	for _, bad := range []map[string]any{{"maxFailures": 0}, {"maxFailures": 100}, {"lockMinutes": 0}, {"captcha": "maybe"}} {
		admin.mustJSON("PATCH", "/admin/security", bad, 400)
	}
	admin.mustJSON("PATCH", "/admin/security", map[string]any{"maxFailures": 3, "lockMinutes": 60}, 200)
	for i := 0; i < 3; i++ {
		c.loginAs("bob", "wrong-password-x", "1.1.1.1", nil)
	}
	if code, _ := c.loginAs("bob", "bob-password-1", "1.1.1.1", nil); code != 429 {
		t.Fatalf("not locked after 3 failures: %d", code)
	}
	locks := admin.mustJSON("GET", "/admin/security", nil, 200)["locks"].([]any)
	if len(locks) != 1 {
		t.Fatalf("locks %v", locks)
	}
	l := locks[0].(map[string]any)
	until, _ := time.Parse(time.RFC3339, l["until"].(string))
	if l["ip"] != "1.1.1.1" || l["username"] != "bob" || time.Until(until) < 50*time.Minute {
		t.Fatalf("lock %v", l)
	}
	if n := admin.mustJSON("POST", "/admin/security/unlock", map[string]any{"id": l["id"]}, 200)["locks"].([]any); len(n) != 0 {
		t.Fatalf("still locked %v", n)
	}
	if code, _ := c.loginAs("bob", "bob-password-1", "1.1.1.1", nil); code != 200 {
		t.Fatalf("after unlock: %d", code)
	}
}

func TestBlockedIPs(t *testing.T) {
	e := newEnv(t)
	e.trustLoopback()
	admin := e.login("alice")
	from := func(c *client, ip, method, path string, body any) (int, []byte) {
		return c.do(method, path, body, map[string]string{"X-Forwarded-For": ip})
	}
	if code, b := from(admin, "7.7.7.7", "PATCH", "/admin/security", map[string]any{"blockedIps": []string{"7.7.0.0/16"}}); code != 409 || !strings.Contains(string(b), "own_ip") {
		t.Fatalf("own address blocked: %d %s", code, b)
	}
	if code, b := from(admin, "7.7.7.7", "PATCH", "/admin/security", map[string]any{"blockedIps": []string{"nonsense"}}); code != 400 || !strings.Contains(string(b), "bad_ip") {
		t.Fatalf("nonsense accepted: %d %s", code, b)
	}
	if code, b := from(admin, "7.7.7.7", "PATCH", "/admin/security", map[string]any{"blockedIps": []string{"6.6.6.6", "5.5.5.9/24", "2001:db8::/32", "6.6.6.6"}}); code != 200 || !strings.Contains(string(b), `"blockedIps":["6.6.6.6","5.5.5.0/24","2001:db8::/32"]`) {
		t.Fatalf("save: %d %s", code, b)
	}
	for ip, want := range map[string]int{"6.6.6.6": 403, "5.5.5.200": 403, "2001:db8::5": 403, "6.6.6.7": 200} {
		if code, _ := from(admin, ip, "GET", "/browse?path=/personal", nil); code != want {
			t.Errorf("%s: %d, want %d", ip, code, want)
		}
	}
	if code, _ := from(admin, "6.6.6.6", "GET", "/meta/health", nil); code != 200 {
		t.Errorf("health check blocked: %d", code)
	}
	// What `photorack security reset` does.
	e.srv.DB.W.Exec(`DELETE FROM kv WHERE key=?`, KVSecurity)
	e.srv.loadSecurity(t.Context())
	if code, _ := from(admin, "6.6.6.6", "GET", "/browse?path=/personal", nil); code != 200 {
		t.Errorf("still blocked after a reset: %d", code)
	}
}

func TestNotifications(t *testing.T) {
	msgs := make(chan map[string]any, 50)
	hook := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		var m map[string]any
		json.NewDecoder(r.Body).Decode(&m)
		m["auth"] = r.Header.Get("X-Key")
		msgs <- m
	}))
	defer hook.Close()
	next := func(event string) map[string]any {
		t.Helper()
		select {
		case m := <-msgs:
			if m["event"] != event {
				t.Fatalf("got %v, want %s", m, event)
			}
			return m
		case <-time.After(5 * time.Second):
			t.Fatalf("no %s message", event)
		}
		return nil
	}
	quiet := func(what string) {
		t.Helper()
		select {
		case m := <-msgs:
			t.Fatalf("%s: unexpected %v", what, m)
		case <-time.After(150 * time.Millisecond):
		}
	}
	e := newEnv(t)
	e.trustLoopback()
	admin := e.login("alice")
	put := func(b map[string]any, want int) map[string]any {
		t.Helper()
		b["lang"] = "en"
		return admin.mustJSON("PUT", "/admin/security/notifications", b, want)
	}
	out := put(map[string]any{"enabled": true, "channels": []any{map[string]any{"kind": "webhook", "enabled": true, "url": hook.URL + "/x", "header": "X-Key: top-secret"}}}, 200)
	ch := out["notifications"].(map[string]any)["channels"].([]any)[0].(map[string]any)
	id := ch["id"].(string)
	if ch["header"] != nil || len(ch["secrets"].([]any)) != 1 {
		t.Fatalf("secret returned: %v", ch)
	}
	var stored string
	e.srv.DB.R.QueryRow(`SELECT value FROM kv WHERE key=?`, kvNotify).Scan(&stored)
	if stored == "" || strings.Contains(stored, "secret") || strings.Contains(stored, "http") {
		t.Fatalf("stored in clear: %q", stored)
	}
	if r := admin.mustJSON("POST", "/admin/security/notifications/"+id+"/test", nil, 200); r["ok"] != true {
		t.Fatalf("test: %v", r)
	}
	if m := next("test"); m["auth"] != "top-secret" {
		t.Fatalf("%v", m)
	}

	// Sign-in from a new device, then the same device and address again.
	c := &client{e: e}
	_, l := c.loginAs("bob", "bob-password-1", "9.9.9.9", map[string]any{"deviceName": "Pixel 8"})
	if m := next("new_login"); m["user"] != "bob" || m["ip"] != "9.9.9.9" || m["device"] != "Pixel 8" {
		t.Fatalf("%v", m)
	}
	c.loginAs("bob", "bob-password-1", "9.9.9.9", map[string]any{"knownDevice": l["knownDevice"]})
	quiet("known device and address")

	// A web session that turns up at another address is reported once; the mobile one never.
	tok, _, err := e.srv.Auth.CreateSession(t.Context(), 2, "web", "", "9.9.9.9", "curl/8")
	if err != nil {
		t.Fatal(err)
	}
	web := &client{e: e, token: tok}
	mob := &client{e: e, token: l["token"].(string)}
	for i := 0; i < 2; i++ {
		mob.do("GET", "/auth/me", nil, map[string]string{"X-Forwarded-For": "8.1.1.1"})
		web.do("GET", "/auth/me", nil, map[string]string{"X-Forwarded-For": "8.8.8.8"})
	}
	if m := next("session_new_ip"); m["user"] != "bob" || m["ip"] != "8.8.8.8" {
		t.Fatalf("%v", m)
	}
	quiet("second request")

	// Account changes name the account concerned.
	admin.mustJSON("PATCH", "/admin/users/2", map[string]any{"isAdmin": true}, 200)
	if m := next("admin_granted"); m["user"] != "alice" || !strings.Contains(m["message"].(string), "Account concerned: bob") {
		t.Fatalf("%v", m)
	}

	// The stored secret follows the channel, but not to another server.
	row := map[string]any{"id": id, "kind": "webhook", "enabled": true, "url": hook.URL + "/y"}
	put(map[string]any{"enabled": true, "channels": []any{row}}, 200)
	if m := next("admin_security"); m["auth"] != "top-secret" {
		t.Fatalf("%v", m)
	}
	row["url"] = "http://evil.example/y"
	if b := put(map[string]any{"enabled": true, "channels": []any{row}}, 400); b["error"].(map[string]any)["code"] != "secret_required" {
		t.Fatalf("%v", b)
	}
	// Switching off is still announced.
	put(map[string]any{"enabled": false, "channels": []any{}}, 200)
	next("admin_security")
	c.loginAs("bob", "bob-password-1", "9.9.9.10", nil)
	quiet("switched off")
}

func TestAllowedIPs(t *testing.T) {
	e := newEnv(t)
	e.trustLoopback()
	admin := e.login("alice")
	c := &client{e: e}
	from := func(cl *client, ip, method, path string, body any) (int, string) {
		code, b := cl.do(method, path, body, map[string]string{"X-Forwarded-For": ip})
		return code, string(b)
	}
	_, out := c.loginAs("bob", "bob-password-1", "10.0.0.5", nil)
	bob := &client{e: e, token: out["token"].(string)}
	set := func(pw string, ips ...string) (int, string) {
		return from(bob, "10.0.0.5", "PUT", "/auth/allowed-ips", map[string]any{"password": pw, "allowedIps": ips})
	}
	if code, b := set("bob-password-1", "9.9.9.9"); code != 409 || !strings.Contains(b, "own_ip_missing") {
		t.Fatalf("locked himself out: %d %s", code, b)
	}
	if code, b := set("bob-password-1", "home"); code != 400 || !strings.Contains(b, "bad_ip") {
		t.Fatalf("nonsense: %d %s", code, b)
	}
	if code, _ := set("wrong-password-x", "10.0.0.0/24"); code != 403 {
		t.Fatalf("without the password: %d", code)
	}
	if code, b := set("bob-password-1", "10.0.0.7/24", "9.9.9.9"); code != 200 || !strings.Contains(b, `["10.0.0.0/24","9.9.9.9"]`) {
		t.Fatalf("save: %d %s", code, b)
	}
	// The open session works at the allowed addresses only and is not lost in between.
	for _, x := range []struct {
		ip   string
		want int
	}{{"10.0.0.5", 200}, {"8.8.8.8", 403}, {"9.9.9.9", 200}} {
		if code, b := from(bob, x.ip, "GET", "/browse?path=/personal", nil); code != x.want || (code == 403 && !strings.Contains(b, "ip_not_allowed")) {
			t.Errorf("%s: %d %s", x.ip, code, b)
		}
	}
	// A sign-in elsewhere looks exactly like a wrong password.
	code1, r1 := c.loginAs("bob", "bob-password-1", "8.8.8.8", nil)
	code2, r2 := c.loginAs("bob", "wrong-password-x", "8.8.8.8", nil)
	a, _ := json.Marshal(r1)
	b, _ := json.Marshal(r2)
	if code1 != 401 || code2 != 401 || string(a) != string(b) {
		t.Fatalf("%d %s / %d %s", code1, a, code2, b)
	}
	var n int
	e.srv.DB.R.QueryRow(`SELECT COUNT(*) FROM audit WHERE action='login_ip_denied' AND username='bob' AND ip='8.8.8.8'`).Scan(&n)
	if n != 1 {
		t.Fatalf("audit entries %d", n)
	}
	if code, _ := c.loginAs("bob", "bob-password-1", "9.9.9.9", nil); code != 200 {
		t.Fatalf("allowed address: %d", code)
	}
	// Others are not affected; an administrator can change it, but not his own without the password.
	if code, _ := c.loginAs("alice", "alice-password-1", "8.8.8.8", nil); code != 200 {
		t.Fatalf("other account: %d", code)
	}
	admin.mustJSON("PATCH", "/admin/users/1", map[string]any{"allowedIps": []string{"10.0.0.0/8"}}, 400)
	if u := admin.mustJSON("PATCH", "/admin/users/2", map[string]any{"allowedIps": []string{}}, 200); len(u["allowedIps"].([]any)) != 0 {
		t.Fatalf("%v", u)
	}
	if code, _ := from(bob, "8.8.8.8", "GET", "/auth/me", nil); code != 200 {
		t.Fatalf("restriction not lifted: %d", code)
	}
}
