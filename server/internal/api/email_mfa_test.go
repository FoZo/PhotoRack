package api

import (
	"bufio"
	"encoding/base64"
	"io"
	"net"
	"regexp"
	"strings"
	"testing"
	"time"

	"photorack/internal/notify"
)

// mailbox is a fake mail server: every message's decoded body arrives on the channel.
func mailbox(t *testing.T) (int, chan string) {
	t.Helper()
	l, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { l.Close() })
	out := make(chan string, 20)
	go func() {
		for {
			c, err := l.Accept()
			if err != nil {
				return
			}
			go func(c net.Conn) {
				defer c.Close()
				r := bufio.NewReader(c)
				var sb strings.Builder
				io.WriteString(c, "220 test\r\n")
				data := false
				for {
					ln, err := r.ReadString('\n')
					if err != nil {
						return
					}
					switch {
					case data && ln == ".\r\n":
						data = false
						io.WriteString(c, "250 ok\r\n")
						_, body, _ := strings.Cut(sb.String(), "\r\n\r\n")
						dec, _ := base64.StdEncoding.DecodeString(strings.ReplaceAll(body, "\r\n", ""))
						out <- string(dec)
					case data:
						sb.WriteString(ln)
					case strings.HasPrefix(ln, "DATA"):
						data = true
						io.WriteString(c, "354 go\r\n")
					case strings.HasPrefix(ln, "QUIT"):
						io.WriteString(c, "221 bye\r\n")
						return
					default:
						io.WriteString(c, "250 ok\r\n")
					}
				}
			}(c)
		}
	}()
	return l.Addr().(*net.TCPAddr).Port, out
}

var codeRe = regexp.MustCompile(`\b(\d{6})\b`)

func mailedCode(t *testing.T, box chan string) string {
	t.Helper()
	select {
	case m := <-box:
		c := codeRe.FindStringSubmatch(m)
		if c == nil {
			t.Fatalf("no code in %q", m)
		}
		return c[1]
	case <-time.After(5 * time.Second):
		t.Fatal("no mail")
	}
	return ""
}

func TestEmailTwoStep(t *testing.T) {
	e := newEnv(t)
	alice := e.login("alice")
	// Without a mail server it cannot be set up, and the clients are told so.
	if code, b := alice.do("POST", "/auth/email-2fa/setup", map[string]any{"password": "alice-password-1", "email": "alice@example.com"}, nil); code != 409 || !strings.Contains(string(b), "mail_not_configured") {
		t.Fatalf("setup without a mail server: %d %s", code, b)
	}
	port, box := mailbox(t)
	// The server of the (switched off) e-mail channel of the notifications is used.
	e.srv.notify.SetConfig(notify.Config{Channels: []notify.Channel{{ID: "m", Kind: notify.KindEmail, Host: "127.0.0.1", Port: port, Security: "none", From: "rack@example.com", To: "admin@example.com"}}})
	info := alice.mustJSON("GET", "/meta/info", nil, 200)
	if info["features"].(map[string]any)["emailCodes"] != true {
		t.Fatalf("features: %v", info["features"])
	}

	if code, _ := alice.do("POST", "/auth/email-2fa/setup", map[string]any{"password": "wrong", "email": "alice@example.com"}, nil); code == 200 {
		t.Fatal("setup with a wrong password")
	}
	if code, _ := alice.do("POST", "/auth/email-2fa/setup", map[string]any{"password": "alice-password-1", "email": "not an address"}, nil); code != 400 {
		t.Fatalf("bad address: %d", code)
	}
	alice.mustJSON("POST", "/auth/email-2fa/setup", map[string]any{"password": "alice-password-1", "email": "Alice@Example.com"}, 200)
	setup := mailedCode(t, box)
	// A second code right away is refused: one per 45 seconds.
	if code, _ := alice.do("POST", "/auth/email-2fa/setup", map[string]any{"password": "alice-password-1", "email": "alice@example.com"}, nil); code != 429 {
		t.Fatalf("second code at once: %d", code)
	}
	if code, _ := alice.do("POST", "/auth/email-2fa/enable", map[string]any{"code": "000000"}, nil); code != 400 {
		t.Fatalf("wrong code: %d", code)
	}
	en := alice.mustJSON("POST", "/auth/email-2fa/enable", map[string]any{"code": setup}, 200)
	if len(en["recoveryCodes"].([]any)) != 10 {
		t.Fatalf("enable: %v", en)
	}
	recovery := en["recoveryCodes"].([]any)[0].(string)
	me := alice.mustJSON("GET", "/auth/me", nil, 200)["user"].(map[string]any)
	if me["mfaEmail"] != "alice@example.com" || me["totpEnabled"] != false {
		t.Fatalf("me: %v", me)
	}
	// The app cannot be added on top: one method.
	if code, _ := alice.do("POST", "/auth/totp/setup", map[string]any{"password": "alice-password-1"}, nil); code != 409 {
		t.Fatalf("app setup with e-mail on: %d", code)
	}
	// Full access stays dormant with e-mail codes.
	e.srv.DB.W.Exec(`UPDATE users SET full_access=1 WHERE username='alice'`)
	if alice.mustJSON("GET", "/auth/me", nil, 200)["user"].(map[string]any)["fullAccessActive"] != false {
		t.Fatal("full access with e-mail codes")
	}

	// Sign-in: the password, then the mailed code.
	c := &client{e: e}
	first := c.mustJSON("POST", "/auth/login", map[string]any{"username": "alice", "password": "alice-password-1", "client": "mobile"}, 200)
	if first["mfaRequired"] != true || first["mfaMethod"] != "email" || first["sentTo"] != "a•••e@example.com" || first["mailError"] != nil {
		t.Fatalf("login: %v", first)
	}
	code := mailedCode(t, box)
	if n, _ := c.do("POST", "/auth/login/totp", map[string]any{"mfaToken": first["mfaToken"], "code": "123456"}, nil); n != 401 && code != "123456" {
		t.Fatalf("wrong sign-in code: %d", n)
	}
	// A new code replaces the old one.
	resetMailGap(e)
	c.mustJSON("POST", "/auth/login/email", map[string]any{"mfaToken": first["mfaToken"]}, 200)
	code2 := mailedCode(t, box)
	if code2 != code {
		if n, _ := c.do("POST", "/auth/login/totp", map[string]any{"mfaToken": first["mfaToken"], "code": code}, nil); n != 401 {
			t.Fatalf("the replaced code still works: %d", n)
		}
	}
	ok := c.mustJSON("POST", "/auth/login/totp", map[string]any{"mfaToken": first["mfaToken"], "code": code2}, 200)
	if ok["token"] == nil {
		t.Fatalf("signed in: %v", ok)
	}
	// A code works once; the next sign-in gets a new one at once (the last one was used).
	second := c.mustJSON("POST", "/auth/login", map[string]any{"username": "alice", "password": "alice-password-1", "client": "mobile"}, 200)
	if second["mailError"] != nil {
		t.Fatalf("a new code after a used one: %v", second)
	}
	code3 := mailedCode(t, box)
	if code3 != code2 {
		if n, _ := c.do("POST", "/auth/login/totp", map[string]any{"mfaToken": second["mfaToken"], "code": code2}, nil); n != 401 {
			t.Fatalf("a used code again: %d", n)
		}
	}
	// While an unused one is on its way, another sign-in does not send a new one.
	third := c.mustJSON("POST", "/auth/login", map[string]any{"username": "alice", "password": "alice-password-1", "client": "mobile"}, 200)
	if third["mailError"] != "too_many_requests" {
		t.Fatalf("a code within 45 seconds: %v", third)
	}
	// A recovery code works too.
	c.mustJSON("POST", "/auth/login/totp", map[string]any{"mfaToken": second["mfaToken"], "code": recovery}, 200)

	// Turning it off needs the password and a mailed code.
	signed := &client{e: e, token: ok["token"].(string)}
	resetMailGap(e)
	signed.mustJSON("POST", "/auth/email-2fa/send", nil, 200)
	off := mailedCode(t, box)
	if n, b := signed.do("POST", "/auth/totp/disable", map[string]any{"password": "alice-password-1", "code": off}, nil); n != 204 {
		t.Fatalf("disable: %d %s", n, b)
	}
	if signed.mustJSON("GET", "/auth/me", nil, 200)["user"].(map[string]any)["mfaEmail"] != "" {
		t.Fatal("still on")
	}
}

// resetMailGap lets the next code be sent at once (tests do not wait 45 seconds).
func resetMailGap(e *env) {
	e.srv.Auth.ForgetMailSends()
}
