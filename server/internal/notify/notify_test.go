package notify

import (
	"bufio"
	"context"
	"encoding/base64"
	"encoding/json"
	"io"
	"log/slog"
	"net"
	"net/http"
	"net/http/httptest"
	"strconv"
	"strings"
	"testing"
	"time"
)

type got struct {
	method, path, query, auth, extra string
	body                             map[string]any
}

func capture(t *testing.T, status func(n int) int) (*httptest.Server, chan got) {
	t.Helper()
	ch, n := make(chan got, 100), 0
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		g := got{method: r.Method, path: r.URL.Path, query: r.URL.RawQuery, auth: r.Header.Get("Authorization"), extra: r.Header.Get("X-Key")}
		b, _ := io.ReadAll(r.Body)
		if json.Unmarshal(b, &g.body) != nil {
			g.body = map[string]any{"raw": string(b)}
		}
		n++
		code := 200
		if status != nil {
			code = status(n)
		}
		w.WriteHeader(code)
		ch <- g
	}))
	t.Cleanup(srv.Close)
	return srv, ch
}

func newService(t *testing.T, c Config) *Service {
	t.Helper()
	quit := make(chan struct{})
	t.Cleanup(func() { close(quit) })
	s := New(slog.New(slog.NewTextHandler(io.Discard, nil)), quit)
	s.retry = []time.Duration{time.Millisecond, time.Millisecond}
	s.fail.delay, s.fail.cooldown = 20*time.Millisecond, 20*time.Millisecond
	s.SetConfig(c)
	return s
}

func recv(t *testing.T, ch chan got) got {
	t.Helper()
	select {
	case g := <-ch:
		return g
	case <-time.After(5 * time.Second):
		t.Fatal("nothing arrived")
	}
	return got{}
}

func none(t *testing.T, ch chan got) {
	t.Helper()
	select {
	case g := <-ch:
		t.Fatalf("unexpected message: %+v", g)
	case <-time.After(150 * time.Millisecond):
	}
}

func TestNtfyAndWebhook(t *testing.T) {
	srv, ch := capture(t, nil)
	s := newService(t, Config{Enabled: true, Lang: "bg", Events: DefaultEvents(), Channels: []Channel{{ID: "a", Kind: KindNtfy, Enabled: true, URL: srv.URL + "/sub/my-topic", Token: "tk"}}})
	s.Send(Event{Group: GroupNewLogin, Action: ActionNewLogin, User: "bob", IP: "1.2.3.4", Device: "Pixel\r\n8"})
	g := recv(t, ch)
	if g.method != "POST" || g.path != "/sub/" || g.auth != "Bearer tk" || g.body["topic"] != "my-topic" || g.body["title"] != "PhotoRack: Вход от ново устройство или адрес" {
		t.Fatalf("%+v", g)
	}
	if m := g.body["message"].(string); !strings.Contains(m, "Потребител: bob\nIP адрес: 1.2.3.4\nУстройство: Pixel  8\nЧас: ") {
		t.Fatalf("message %q", m)
	}
	// A group that is off, a disabled channel and a disabled service send nothing.
	s.Send(Event{Group: GroupLogin, Action: "login", User: "bob"})
	c := s.Config()
	c.Enabled = false
	s.SetConfig(c)
	s.Send(Event{Group: GroupNewLogin, Action: ActionNewLogin, User: "bob"})
	none(t, ch)

	hook := Channel{ID: "b", Kind: KindWebhook, Enabled: true, URL: srv.URL + "/hook", Header: "X-Key: s3cret"}
	if err := s.Test(context.Background(), "en", hook); err != nil {
		t.Fatal(err)
	}
	g = recv(t, ch)
	if g.method != "POST" || g.extra != "s3cret" || g.body["event"] != "test" || g.body["content"] != g.body["text"] || g.body["app"] != "PhotoRack" {
		t.Fatalf("%+v", g)
	}
	hook.Method, hook.URL = "GET", srv.URL+"/send?chat=1&text={title}%0A{message}"
	if err := s.Test(context.Background(), "en", hook); err != nil {
		t.Fatal(err)
	}
	if g = recv(t, ch); g.method != "GET" || !strings.Contains(g.query, "text=PhotoRack%3A+Test+notification%0ANotifications+from") {
		t.Fatalf("%+v", g)
	}
}

func TestPushover(t *testing.T) {
	srv, ch := capture(t, nil)
	old := pushoverURL
	pushoverURL = srv.URL + "/1/messages.json"
	defer func() { pushoverURL = old }()
	s := newService(t, Config{})
	if err := s.Test(context.Background(), "en", Channel{Kind: KindPushover, Token: "app", User: "me"}); err != nil {
		t.Fatal(err)
	}
	if b, _ := recv(t, ch).body["raw"].(string); !strings.Contains(b, "token=app") || !strings.Contains(b, "user=me") {
		t.Fatalf("form %q", b)
	}
}

func TestRetryAndErrors(t *testing.T) {
	srv, ch := capture(t, func(n int) int {
		if n < 3 {
			return 503
		}
		return 200
	})
	s := newService(t, Config{Enabled: true, Events: DefaultEvents(), Channels: []Channel{{ID: "a", Kind: KindWebhook, Enabled: true, URL: srv.URL + "/secret-path"}}})
	s.Send(Event{Group: GroupAccount, Action: "password_changed", User: "bob"})
	for i := 0; i < 3; i++ {
		recv(t, ch)
	}
	for i := 0; s.ChannelStatus("a").LastSentAt.IsZero(); i++ {
		if i > 200 {
			t.Fatal("not recorded as sent")
		}
		time.Sleep(5 * time.Millisecond)
	}
	bad, _ := capture(t, func(int) int { return 404 })
	err := s.Test(context.Background(), "en", Channel{ID: "x", Kind: KindWebhook, URL: bad.URL + "/secret-path"})
	if err == nil || !strings.Contains(err.Error(), "404") || strings.Contains(err.Error(), "secret-path") {
		t.Fatalf("err %v", err)
	}
	bad.Close()
	err = s.Test(context.Background(), "en", Channel{ID: "x", Kind: KindWebhook, URL: bad.URL + "/secret-path"})
	if err == nil || strings.Contains(err.Error(), "secret-path") || s.ChannelStatus("x").LastError == "" {
		t.Fatalf("err %v", err)
	}
	err = s.Test(context.Background(), "en", Channel{Kind: KindWebhook, URL: "http://169.254.169.254/latest/meta-data"})
	if err == nil || !strings.Contains(err.Error(), "not allowed") {
		t.Fatalf("link-local address reachable: %v", err)
	}
}

func TestFailuresAreSummarised(t *testing.T) {
	srv, ch := capture(t, nil)
	s := newService(t, Config{Enabled: true, Lang: "en", Events: DefaultEvents(), Channels: []Channel{{ID: "a", Kind: KindWebhook, Enabled: true, URL: srv.URL}}})
	// Two mistakes are normal.
	s.Failure("bob", "1.1.1.1", false)
	s.Failure("bob", "1.1.1.1", false)
	none(t, ch)
	for i := 0; i < 50; i++ {
		s.Failure("", "2.2.2.2", false)
	}
	m := recv(t, ch).body["message"].(string)
	if !strings.Contains(m, "Attempts: 52") || !strings.Contains(m, "Accounts: bob, names that do not exist") || !strings.Contains(m, "Most from IP address: 2.2.2.2") {
		t.Fatalf("message %q", m)
	}
	none(t, ch)
	// A lock is reported even after a single attempt.
	s.Failure("bob", "1.1.1.1", true)
	if m := recv(t, ch).body["message"].(string); !strings.Contains(m, "temporarily blocked") {
		t.Fatalf("message %q", m)
	}
}

func TestRateLimit(t *testing.T) {
	srv, ch := capture(t, nil)
	s := newService(t, Config{Enabled: true, Events: DefaultEvents(), Channels: []Channel{{ID: "a", Kind: KindWebhook, Enabled: true, URL: srv.URL}}})
	for i := 0; i < 60; i++ {
		s.Send(Event{Group: GroupAccount, Action: "password_changed"})
	}
	for i := 0; i < burst; i++ {
		recv(t, ch)
	}
	none(t, ch)
}

// smtpServer accepts one message and returns what the client sent.
func smtpServer(t *testing.T) (int, chan string) {
	t.Helper()
	l, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { l.Close() })
	out := make(chan string, 1)
	go func() {
		c, err := l.Accept()
		if err != nil {
			return
		}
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
			sb.WriteString(ln)
			switch {
			case data && ln == ".\r\n":
				data = false
				io.WriteString(c, "250 ok\r\n")
				out <- sb.String()
			case data:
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
	}()
	return l.Addr().(*net.TCPAddr).Port, out
}

func TestMail(t *testing.T) {
	port, out := smtpServer(t)
	s := newService(t, Config{})
	ch := Channel{Kind: KindEmail, Host: "127.0.0.1", Port: port, Security: "none", From: "PhotoRack <rack@example.com>", To: "a@example.com, b@example.com"}
	if err := s.Test(context.Background(), "bg", ch); err != nil {
		t.Fatal(err)
	}
	raw := <-out
	for _, want := range []string{"MAIL FROM:<rack@example.com>", "RCPT TO:<a@example.com>", "RCPT TO:<b@example.com>", "Subject: =?utf-8?b?", "Content-Transfer-Encoding: base64"} {
		if !strings.Contains(raw, want) {
			t.Errorf("missing %q in\n%s", want, raw)
		}
	}
	_, body, _ := strings.Cut(raw, "\r\n\r\n")
	dec, _ := base64.StdEncoding.DecodeString(strings.ReplaceAll(strings.TrimSuffix(body, ".\r\n"), "\r\n", ""))
	if !strings.HasPrefix(string(dec), "Известията от PhotoRack работят.") {
		t.Fatalf("body %q", dec)
	}
	// STARTTLS is never silently skipped.
	port, _ = smtpServer(t)
	ch.Port, ch.Security = port, "starttls"
	if err := s.Test(context.Background(), "bg", ch); err == nil || !strings.Contains(err.Error(), "STARTTLS") {
		t.Fatalf("err %v", err)
	}
}

func TestNormalize(t *testing.T) {
	mail := Channel{Kind: KindEmail, Host: "smtp.example.com", Port: 587, Security: "starttls", From: "a@example.com", To: "b@example.com"}
	with := func(f func(*Channel)) Channel { c := mail; f(&c); return c }
	for i, c := range []Channel{
		{Kind: "sms"},
		{Kind: KindNtfy, URL: "https://ntfy.sh/"},
		{Kind: KindNtfy, URL: "ftp://ntfy.sh/x"},
		{Kind: KindPushover, Token: "x"},
		{Kind: KindWebhook, URL: "https://{ip}/x"},
		{Kind: KindWebhook, URL: "https://h/x", Header: "no colon"},
		{Kind: KindWebhook, URL: "https://h/x", Header: "A: b\r\nC: d"},
		with(func(c *Channel) { c.Security = "none"; c.Username = "u" }),
		with(func(c *Channel) { c.To = "nobody" }),
		with(func(c *Channel) { c.From = "a@example.com\r\nBcc: x@example.com" }),
		with(func(c *Channel) { c.Port = 0 }),
	} {
		if _, err := Normalize(c); err == nil {
			t.Errorf("case %s accepted", strconv.Itoa(i))
		}
	}
	if c, err := Normalize(Channel{Kind: KindNtfy, URL: " https://ntfy.sh/topic ", Password: "left over"}); err != nil || c.Password != "" || c.URL != "https://ntfy.sh/topic" {
		t.Fatalf("%+v %v", c, err)
	}
	if _, err := Normalize(mail); err != nil {
		t.Fatal(err)
	}
}

func TestDevice(t *testing.T) {
	for ua, want := range map[string]string{
		"Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/140.0 Safari/537.36":                "Chrome, Linux",
		"Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605 (KHTML, like Gecko) Version/18 Safari/604": "Safari, iPhone",
		"curl/8.1": "curl/8.1",
	} {
		if g := Device("", ua); g != want {
			t.Errorf("%q, want %q", g, want)
		}
	}
}
