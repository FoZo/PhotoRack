package egress

import (
	"errors"
	"io"
	"log/slog"
	"net"
	"net/http/httptest"
	"testing"
)

func TestProxy(t *testing.T) {
	ln, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	defer ln.Close()
	go func() {
		for {
			c, err := ln.Accept()
			if err != nil {
				return
			}
			io.WriteString(c, "hello ") // speaks first, like SSH
			io.Copy(c, c)
			c.Close()
		}
	}()
	allow, err := ParseAllow(" " + ln.Addr().String() + ", s3.Example.com:443")
	if err != nil || !allow["s3.example.com:443"] || len(allow) != 2 {
		t.Fatalf("%v %v", allow, err)
	}
	p := httptest.NewServer(Handler(allow, slog.New(slog.DiscardHandler)))
	defer p.Close()

	c, err := Dial(t.Context(), p.URL, ln.Addr().String())
	if err != nil {
		t.Fatal(err)
	}
	defer c.Close()
	io.WriteString(c, "world")
	buf := make([]byte, 11)
	if _, err := io.ReadFull(c, buf); err != nil || string(buf) != "hello world" {
		t.Fatalf("%q %v", buf, err)
	}
	if _, err := Dial(t.Context(), p.URL, "127.0.0.1:1"); !errors.Is(err, ErrNotAllowed) {
		t.Fatalf("an address that is not listed: %v", err)
	}
	for _, bad := range []string{"host", "host:0", ":22", "host:x"} {
		if _, err := ParseAllow(bad); err == nil {
			t.Errorf("%q accepted", bad)
		}
	}
}
