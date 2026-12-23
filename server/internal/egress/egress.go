// Package egress is a small HTTP CONNECT proxy that lets a container without internet access
// reach the few places its administrator listed, and nothing else. The list comes from the proxy's own
// environment, so a compromised app cannot extend it.
package egress

import (
	"bufio"
	"context"
	"errors"
	"fmt"
	"io"
	"log/slog"
	"net"
	"net/http"
	"net/http/httputil"
	"net/url"
	"strconv"
	"strings"
	"time"
)

const dialTimeout = 20 * time.Second

// ParseAllow reads a list of host:port entries separated by commas or spaces.
func ParseAllow(v string) (map[string]bool, error) {
	out := map[string]bool{}
	for _, e := range strings.FieldsFunc(v, func(r rune) bool { return r == ',' || r == ' ' || r == '\t' || r == '\n' }) {
		k, err := key(e)
		if err != nil {
			return nil, err
		}
		out[k] = true
	}
	return out, nil
}

func key(addr string) (string, error) {
	host, port, err := net.SplitHostPort(addr)
	if err == nil {
		if n, e := strconv.Atoi(port); e != nil || n < 1 || n > 65535 || host == "" {
			err = errors.New("invalid port")
		}
	}
	if err != nil {
		return "", fmt.Errorf("%q must look like host:port", addr)
	}
	return net.JoinHostPort(strings.ToLower(strings.TrimSuffix(host, ".")), port), nil
}

// Handler serves CONNECT to the allowed addresses.
func Handler(allow map[string]bool, log *slog.Logger) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.Method != http.MethodConnect {
			plain(w, r, allow, log)
			return
		}
		k, err := key(r.Host)
		if err != nil || !allow[k] {
			log.Warn("egress: refused, not in PHOTORACK_EGRESS_ALLOW", "address", r.Host)
			http.Error(w, "address not allowed", http.StatusForbidden)
			return
		}
		up, err := net.DialTimeout("tcp", k, dialTimeout)
		if err != nil {
			log.Warn("egress: cannot connect", "address", k, "err", err)
			http.Error(w, "cannot connect", http.StatusBadGateway)
			return
		}
		defer up.Close()
		down, buf, err := http.NewResponseController(w).Hijack()
		if err != nil {
			return
		}
		defer down.Close()
		down.SetDeadline(time.Time{})
		if _, err := io.WriteString(down, "HTTP/1.1 200 Connection established\r\n\r\n"); err != nil {
			return
		}
		done := make(chan struct{}, 2)
		go func() { io.Copy(up, buf); closeWrite(up); done <- struct{}{} }()
		go func() { io.Copy(down, up); closeWrite(down); done <- struct{}{} }()
		<-done
		<-done
	})
}

// plain forwards a request for an http:// address (storage in the local network without TLS).
func plain(w http.ResponseWriter, r *http.Request, allow map[string]bool, log *slog.Logger) {
	host := r.URL.Host
	if r.URL.Scheme != "http" || host == "" {
		http.Error(w, "this is a proxy", http.StatusBadRequest)
		return
	}
	if r.URL.Port() == "" {
		host = net.JoinHostPort(r.URL.Hostname(), "80")
	}
	if k, err := key(host); err != nil || !allow[k] {
		log.Warn("egress: refused, not in PHOTORACK_EGRESS_ALLOW", "address", host)
		http.Error(w, "address not allowed", http.StatusForbidden)
		return
	}
	(&httputil.ReverseProxy{Rewrite: func(*httputil.ProxyRequest) {}, FlushInterval: -1, Transport: direct}).ServeHTTP(w, r)
}

var direct = &http.Transport{DialContext: (&net.Dialer{Timeout: dialTimeout}).DialContext, MaxIdleConnsPerHost: 8, IdleConnTimeout: time.Minute}

func closeWrite(c net.Conn) {
	if t, ok := c.(*net.TCPConn); ok {
		t.CloseWrite()
	}
}

// ErrNotAllowed means the proxy refused the address.
var ErrNotAllowed = errors.New("the address is not in PHOTORACK_EGRESS_ALLOW")

// Dial connects to addr, through the proxy when proxy (http://host:port) is set.
func Dial(ctx context.Context, proxy, addr string) (net.Conn, error) {
	d := &net.Dialer{Timeout: dialTimeout}
	if proxy == "" {
		return d.DialContext(ctx, "tcp", addr)
	}
	u, err := url.Parse(proxy)
	if err != nil {
		return nil, err
	}
	c, err := d.DialContext(ctx, "tcp", u.Host)
	if err != nil {
		return nil, err
	}
	c.SetDeadline(time.Now().Add(dialTimeout + 5*time.Second))
	req := &http.Request{Method: http.MethodConnect, URL: &url.URL{Opaque: addr}, Host: addr, Header: http.Header{}}
	if err := req.Write(c); err != nil {
		c.Close()
		return nil, err
	}
	br := bufio.NewReader(c)
	resp, err := http.ReadResponse(br, req)
	if err != nil {
		c.Close()
		return nil, err
	}
	if resp.StatusCode != 200 {
		c.Close()
		if resp.StatusCode == http.StatusForbidden {
			return nil, ErrNotAllowed
		}
		return nil, fmt.Errorf("cannot connect to %s", addr)
	}
	c.SetDeadline(time.Time{})
	return &conn{Conn: c, r: br}, nil // br may already hold the first bytes of the other side
}

type conn struct {
	net.Conn
	r *bufio.Reader
}

func (c *conn) Read(p []byte) (int, error) { return c.r.Read(p) }
