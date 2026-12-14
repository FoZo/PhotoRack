package notify

import (
	"errors"
	"net/mail"
	"net/url"
	"regexp"
	"strings"
)

func parseHTTP(raw string) (*url.URL, error) {
	u, err := url.Parse(raw)
	if err != nil || (u.Scheme != "http" && u.Scheme != "https") || u.Host == "" || len(raw) > 2000 {
		return nil, errors.New("the address must start with http:// or https://")
	}
	return u, nil
}

var (
	headerNameRe = regexp.MustCompile(`^[A-Za-z0-9-]{1,64}$`)
	hostRe       = regexp.MustCompile(`^[A-Za-z0-9._:-]{1,253}$`)
)

func line(s string, n int) bool { return len(s) <= n && !strings.ContainsAny(s, "\r\n\x00") }

// Normalize checks the fields of a channel and drops the ones its kind does not use.
func Normalize(c Channel) (Channel, error) {
	o := Channel{ID: c.ID, Kind: c.Kind, Enabled: c.Enabled}
	for _, s := range []string{c.Token, c.User, c.Username, c.Password, c.Header} {
		if !line(s, 1000) {
			return o, errors.New("a value is too long or contains a line break")
		}
	}
	switch c.Kind {
	case KindNtfy:
		o.URL, o.Token = strings.TrimSpace(c.URL), strings.TrimSpace(c.Token)
		if _, _, err := SplitNtfy(o.URL); err != nil {
			return o, err
		}
	case KindPushover:
		o.Token, o.User = strings.TrimSpace(c.Token), strings.TrimSpace(c.User)
		if o.Token == "" || o.User == "" {
			return o, errors.New("Pushover needs the application token and the user key")
		}
	case KindWebhook:
		o.URL, o.Method, o.Header = strings.TrimSpace(c.URL), c.Method, strings.TrimSpace(c.Header)
		u, err := parseHTTP(o.URL)
		if err != nil {
			return o, err
		}
		if strings.ContainsAny(u.Host, "{}") {
			return o, errors.New("placeholders are not allowed in the host name")
		}
		if o.Method != "GET" {
			o.Method = "POST"
		}
		if o.Header != "" {
			n, _, ok := strings.Cut(o.Header, ":")
			if !ok || !headerNameRe.MatchString(strings.TrimSpace(n)) || strings.EqualFold(strings.TrimSpace(n), "Host") {
				return o, errors.New("the header must look like \"Name: value\"")
			}
		}
	case KindEmail:
		o.Host, o.Port, o.Security = strings.TrimSpace(c.Host), c.Port, c.Security
		o.Username, o.Password = strings.TrimSpace(c.Username), c.Password
		o.From, o.To = strings.TrimSpace(c.From), strings.TrimSpace(c.To)
		if !hostRe.MatchString(o.Host) || o.Port < 1 || o.Port > 65535 {
			return o, errors.New("invalid mail server or port")
		}
		if o.Security != "starttls" && o.Security != "tls" && o.Security != "none" {
			return o, errors.New("security must be starttls, tls or none")
		}
		if o.Security == "none" && o.Username != "" {
			return o, errors.New("a mail server password is only sent over an encrypted connection")
		}
		if !line(o.From, 320) || !line(o.To, 2000) {
			return o, errors.New("invalid e-mail address")
		}
		if _, err := mail.ParseAddress(o.From); err != nil {
			return o, errors.New("invalid sender address")
		}
		if l, err := mail.ParseAddressList(o.To); err != nil || len(l) > 20 {
			return o, errors.New("invalid recipient address")
		}
	default:
		return o, errors.New("unknown channel kind")
	}
	return o, nil
}

// Destination identifies where the secrets of a channel are sent. A stored secret is only reused
// while this stays the same; otherwise changing the address would disclose it to another host.
func (c Channel) Destination() string {
	switch c.Kind {
	case KindNtfy, KindWebhook:
		if u, err := url.Parse(c.URL); err == nil {
			return c.Kind + "|" + u.Scheme + "://" + strings.ToLower(u.Host)
		}
	case KindEmail:
		return c.Kind + "|" + strings.ToLower(c.Host) + "|" + c.Security
	}
	return c.Kind
}
