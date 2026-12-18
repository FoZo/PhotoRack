package notify

import (
	"bytes"
	"context"
	"crypto/rand"
	"crypto/tls"
	"encoding/base64"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"mime"
	"net"
	"net/http"
	"net/mail"
	"net/smtp"
	"net/textproto"
	"net/url"
	"strconv"
	"strings"
	"syscall"
	"time"
)

const sendTimeout = 15 * time.Second

// pushoverURL is a variable for tests.
var pushoverURL = "https://api.pushover.net/1/messages.json"

// permanentError marks failures that a retry cannot fix.
type permanentError struct{ msg string }

func (e *permanentError) Error() string { return e.msg }

// dialer refuses addresses that can never be a notification service but may expose secrets of the
// host, above all the link-local metadata endpoints of cloud providers. Private addresses are
// allowed on purpose: ntfy or Home Assistant usually run in the same network.
var dialer = &net.Dialer{Timeout: 10 * time.Second, Control: func(_, address string, _ syscall.RawConn) error {
	host, _, err := net.SplitHostPort(address)
	if err != nil {
		return err
	}
	if i := strings.IndexByte(host, '%'); i >= 0 {
		host = host[:i]
	}
	ip := net.ParseIP(host)
	if ip == nil || ip.IsLinkLocalUnicast() || ip.IsMulticast() || ip.IsUnspecified() {
		return &permanentError{"this address is not allowed"}
	}
	return nil
}}

var client = &http.Client{
	Timeout:       sendTimeout,
	Transport:     &http.Transport{DialContext: dialer.DialContext, TLSHandshakeTimeout: 10 * time.Second, MaxIdleConnsPerHost: 1, IdleConnTimeout: 30 * time.Second},
	CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse },
}

func send(ctx context.Context, ch Channel, m Message) error {
	switch ch.Kind {
	case KindEmail:
		return sendMail(ctx, ch, m)
	case KindNtfy:
		return sendNtfy(ctx, ch, m)
	case KindPushover:
		return sendPushover(ctx, ch, m)
	case KindWebhook:
		return sendWebhook(ctx, ch, m)
	}
	return &permanentError{"unknown channel kind"}
}

// do runs the request and reduces errors to text without the address, which may hold a secret.
func do(req *http.Request) error {
	req.Header.Set("User-Agent", "PhotoRack")
	res, err := client.Do(req)
	if err != nil {
		var ue *url.Error
		if errors.As(err, &ue) {
			err = ue.Err
		}
		var pe *permanentError
		if errors.As(err, &pe) {
			return pe
		}
		return plainNetErr(err)
	}
	defer res.Body.Close()
	io.Copy(io.Discard, io.LimitReader(res.Body, 64<<10))
	switch {
	case res.StatusCode >= 200 && res.StatusCode < 300:
		return nil
	case res.StatusCode == 429 || res.StatusCode >= 500:
		return fmt.Errorf("the service answered HTTP %d", res.StatusCode)
	}
	return &permanentError{fmt.Sprintf("the service answered HTTP %d", res.StatusCode)}
}

func plainNetErr(err error) error {
	var dns *net.DNSError
	var ne net.Error
	switch {
	case errors.As(err, &dns):
		return errors.New("host name not found")
	case errors.Is(err, context.DeadlineExceeded), errors.As(err, &ne) && ne.Timeout():
		return errors.New("no answer in time")
	case errors.Is(err, syscall.ECONNREFUSED):
		return errors.New("connection refused")
	}
	return fmt.Errorf("connection failed: %w", err)
}

// sendNtfy uses the JSON form of publishing, which is UTF-8 throughout (headers are not).
func sendNtfy(ctx context.Context, ch Channel, m Message) error {
	base, topic, err := SplitNtfy(ch.URL)
	if err != nil {
		return &permanentError{err.Error()}
	}
	prio := 3
	if m.Urgent {
		prio = 4
	}
	b, _ := json.Marshal(map[string]any{"topic": topic, "title": m.Title, "message": m.Body, "priority": prio})
	req, err := http.NewRequestWithContext(ctx, "POST", base, bytes.NewReader(b))
	if err != nil {
		return &permanentError{"invalid address"}
	}
	if ch.Token != "" {
		req.Header.Set("Authorization", "Bearer "+ch.Token)
	}
	return do(req)
}

// SplitNtfy splits https://host/topic into the server address and the topic.
func SplitNtfy(raw string) (base, topic string, err error) {
	u, err := parseHTTP(raw)
	if err != nil {
		return "", "", err
	}
	p := strings.TrimRight(u.Path, "/")
	i := strings.LastIndexByte(p, '/')
	if i < 0 || p[i+1:] == "" {
		return "", "", errors.New("the ntfy address must end with the topic, for example https://ntfy.sh/my-topic")
	}
	topic = p[i+1:]
	u.Path, u.RawPath, u.RawQuery, u.Fragment = p[:i+1], "", "", ""
	return u.String(), topic, nil
}

func sendPushover(ctx context.Context, ch Channel, m Message) error {
	prio := "0"
	if m.Urgent {
		prio = "1"
	}
	form := url.Values{"token": {ch.Token}, "user": {ch.User}, "title": {m.Title}, "message": {m.Body}, "priority": {prio}}
	req, err := http.NewRequestWithContext(ctx, "POST", pushoverURL, strings.NewReader(form.Encode()))
	if err != nil {
		return &permanentError{"invalid address"}
	}
	req.Header.Set("Content-Type", "application/x-www-form-urlencoded")
	return do(req)
}

// sendWebhook posts JSON. "text" and "content" repeat the message for services such as Slack,
// Mattermost and Discord, so their webhook addresses work without an adapter.
func sendWebhook(ctx context.Context, ch Channel, m Message) error {
	full := m.Title + "\n" + m.Body
	addr := strings.NewReplacer("{title}", url.QueryEscape(m.Title), "{message}", url.QueryEscape(m.Body), "{event}", url.QueryEscape(m.Event.Action),
		"{user}", url.QueryEscape(m.Event.User), "{ip}", url.QueryEscape(m.Event.IP)).Replace(ch.URL)
	method := "POST"
	var body io.Reader
	if ch.Method == "GET" {
		method = "GET"
	} else {
		b, _ := json.Marshal(map[string]any{"app": "PhotoRack", "event": m.Event.Action, "title": m.Title, "message": m.Body,
			"user": m.Event.User, "ip": m.Event.IP, "device": m.Event.Device, "time": stamp(m.Event.Time),
			"text": full, "content": full, "allowed_mentions": map[string]any{"parse": []string{}}})
		body = bytes.NewReader(b)
	}
	req, err := http.NewRequestWithContext(ctx, method, addr, body)
	if err != nil {
		return &permanentError{"invalid address"}
	}
	if method == "POST" {
		req.Header.Set("Content-Type", "application/json")
	}
	if n, v, ok := strings.Cut(ch.Header, ":"); ok {
		req.Header.Set(strings.TrimSpace(n), strings.TrimSpace(v))
	}
	return do(req)
}

func sendMail(ctx context.Context, ch Channel, m Message) error {
	from, err := mail.ParseAddress(ch.From)
	if err != nil {
		return &permanentError{"invalid sender address"}
	}
	to, err := mail.ParseAddressList(ch.To)
	if err != nil {
		return &permanentError{"invalid recipient address"}
	}
	conn, err := dialer.DialContext(ctx, "tcp", net.JoinHostPort(ch.Host, strconv.Itoa(ch.Port)))
	if err != nil {
		var pe *permanentError
		if errors.As(err, &pe) {
			return pe
		}
		return plainNetErr(err)
	}
	defer conn.Close()
	if dl, ok := ctx.Deadline(); ok {
		conn.SetDeadline(dl)
	}
	tc := &tls.Config{ServerName: ch.Host, MinVersion: tls.VersionTLS12}
	if ch.Security == "tls" {
		conn = tls.Client(conn, tc)
	}
	c, err := smtp.NewClient(conn, ch.Host)
	if err != nil {
		return smtpErr("greeting", err)
	}
	defer c.Close()
	if ch.Security == "starttls" {
		if ok, _ := c.Extension("STARTTLS"); !ok {
			return &permanentError{"the mail server does not offer STARTTLS"}
		}
		if err := c.StartTLS(tc); err != nil {
			return smtpErr("STARTTLS", err)
		}
	}
	if ch.Username != "" {
		if err := c.Auth(smtp.PlainAuth("", ch.Username, ch.Password, ch.Host)); err != nil {
			return smtpErr("sign-in", err)
		}
	}
	if err := c.Mail(from.Address); err != nil {
		return smtpErr("sender", err)
	}
	for _, a := range to {
		if err := c.Rcpt(a.Address); err != nil {
			return smtpErr("recipient", err)
		}
	}
	w, err := c.Data()
	if err != nil {
		return smtpErr("data", err)
	}
	if _, err := w.Write(mailBody(from, to, m)); err != nil {
		return smtpErr("data", err)
	}
	if err := w.Close(); err != nil {
		return smtpErr("data", err)
	}
	c.Quit()
	return nil
}

func smtpErr(step string, err error) error {
	var te *textproto.Error
	if errors.As(err, &te) {
		msg := fmt.Sprintf("mail server refused (%s): %d", step, te.Code)
		if te.Code >= 500 {
			return &permanentError{msg}
		}
		return errors.New(msg)
	}
	var ce *tls.CertificateVerificationError
	if errors.As(err, &ce) {
		return &permanentError{"the certificate of the mail server is not valid for its name"}
	}
	return fmt.Errorf("mail server (%s): %w", step, plainNetErr(err))
}

func mailBody(from *mail.Address, to []*mail.Address, m Message) []byte {
	var rnd [12]byte
	rand.Read(rnd[:])
	names := make([]string, len(to))
	for i, a := range to {
		names[i] = a.String()
	}
	domain := from.Address[strings.LastIndexByte(from.Address, '@')+1:]
	var b bytes.Buffer
	h := func(k, v string) { b.WriteString(k + ": " + v + "\r\n") }
	h("From", from.String())
	h("To", strings.Join(names, ", "))
	h("Subject", mime.BEncoding.Encode("utf-8", m.Title))
	h("Date", m.Event.Time.Format(time.RFC1123Z))
	h("Message-ID", "<"+hex.EncodeToString(rnd[:])+"@"+domain+">")
	h("Auto-Submitted", "auto-generated")
	h("MIME-Version", "1.0")
	h("Content-Type", "text/plain; charset=utf-8")
	h("Content-Transfer-Encoding", "base64")
	b.WriteString("\r\n")
	enc := base64.StdEncoding.EncodeToString([]byte(strings.ReplaceAll(m.Body, "\n", "\r\n") + "\r\n"))
	for len(enc) > 76 {
		b.WriteString(enc[:76] + "\r\n")
		enc = enc[76:]
	}
	b.WriteString(enc + "\r\n")
	return b.Bytes()
}

// MailServer returns the server of the first e-mail channel that has one (on or off), for the
// sign-in codes of two-step verification by e-mail.
func (s *Service) MailServer() (Channel, bool) {
	for _, ch := range s.Config().Channels {
		if ch.Kind == KindEmail && ch.Host != "" && ch.Port > 0 && ch.From != "" {
			return ch, true
		}
	}
	return Channel{}, false
}

// SendMailTo sends a plain text mail to one address through the server of ch, now.
func SendMailTo(ctx context.Context, ch Channel, to, subject, body string) error {
	ch.To = to
	return sendMail(ctx, ch, Message{Title: subject, Body: body, Event: Event{Time: time.Now()}})
}
