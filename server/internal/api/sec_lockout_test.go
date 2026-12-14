package api

import (
	"net"
	"sync"
	"sync/atomic"
	"testing"

	"photorack/internal/auth"
)

func (c *client) loginAs(user, pw, ip string, extra map[string]any) (int, map[string]any) {
	body := map[string]any{"username": user, "password": pw, "client": "mobile"}
	for k, v := range extra {
		body[k] = v
	}
	code, b := c.do("POST", "/auth/login", body, map[string]string{"X-Forwarded-For": ip})
	return code, jm(b)
}

func TestLoginLockoutNotADoS(t *testing.T) {
	e := newEnv(t)
	_, loop, _ := net.ParseCIDR("127.0.0.0/8")
	e.srv.Cfg.TrustedProxies = append(e.srv.Cfg.TrustedProxies, loop)
	c := &client{e: e}

	// The victim logged in before from a known device.
	code, out := c.loginAs("bob", "bob-password-1", "9.9.9.9", nil)
	if code != 200 {
		t.Fatalf("victim login: %d", code)
	}
	known, _ := out["knownDevice"].(string)
	if known == "" {
		t.Fatal("no knownDevice token issued")
	}

	// An attacker locks only its own (ip, username) pair.
	for i := 0; i < 5; i++ {
		c.loginAs("bob", "wrong-password-x", "1.1.1.1", nil)
	}
	if code, _ := c.loginAs("bob", "bob-password-1", "1.1.1.1", nil); code != 429 {
		t.Fatalf("attacker pair should be locked: %d", code)
	}
	if code, _ := c.loginAs("bob", "bob-password-1", "2.2.2.2", nil); code != 200 {
		t.Fatalf("victim from another ip blocked by the attacker: %d", code)
	}

	// A distributed attack reaches the per-username cap; unknown devices are blocked, known ones are not.
	for i := 0; i < 6*defaultSecurity().MaxFailures+5; i++ {
		c.loginAs("bob", "wrong-password-x", net.IPv4(10, 0, byte(i/200), byte(i%200+1)).String(), nil)
	}
	if code, _ := c.loginAs("bob", "bob-password-1", "3.3.3.3", nil); code != 429 {
		t.Fatalf("per-username cap not applied to an unknown device: %d", code)
	}
	if code, _ := c.loginAs("bob", "bob-password-1", "3.3.3.3", map[string]any{"knownDevice": known}); code != 200 {
		t.Fatalf("known device blocked by the per-username lock: %d", code)
	}
	if code, _ := c.loginAs("bob", "bob-password-1", "3.3.3.4", map[string]any{"knownDevice": "1.forged"}); code != 429 {
		t.Fatalf("forged known-device token accepted: %d", code)
	}
}

func TestLoginAttemptReservationIsAtomic(t *testing.T) {
	e := newEnv(t)
	c := &client{e: e}
	var wg sync.WaitGroup
	var n401 int32
	for i := 0; i < 40; i++ {
		wg.Add(1)
		go func() {
			defer wg.Done()
			code, _ := c.do("POST", "/auth/login", map[string]any{"username": "alice", "password": "wrong-password-x"}, nil)
			if code == 401 {
				atomic.AddInt32(&n401, 1)
			}
		}()
	}
	wg.Wait()
	if n401 > 5 {
		t.Fatalf("%d parallel guesses reached the password check (limit 5)", n401)
	}
}

func TestIPKeyIPv6AndLockoutBound(t *testing.T) {
	if ipKey("2001:db8:1:2:aaaa::1") != ipKey("2001:db8:1:2:bbbb::9") || ipKey("2001:db8:1:3::1") == ipKey("2001:db8:1:2::1") {
		t.Fatal("IPv6 must be bucketed by /64")
	}
	if ipKey("192.0.2.1") == ipKey("192.0.2.2") {
		t.Fatal("IPv4 must stay per address")
	}
	l := auth.NewLockout()
	l.MaxKeys = 1000
	for i := 0; i < 50000; i++ {
		l.Fail("u:nobody" + string(rune('a'+i%26)) + net.IPv4(byte(i>>16), byte(i>>8), byte(i), 1).String())
	}
	if l.Len() > 1000 {
		t.Fatalf("lockout map grew to %d", l.Len())
	}
}
