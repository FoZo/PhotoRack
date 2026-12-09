package api

import (
	"io"
	"net/http"
	"testing"
	"time"
)

func (c *client) openStream(t *testing.T) *http.Response {
	t.Helper()
	req, _ := http.NewRequest("GET", c.e.ts.URL+"/api/v1/events", nil)
	req.Header.Set("Authorization", "Bearer "+c.token)
	resp, err := http.DefaultClient.Do(req)
	if err != nil {
		t.Fatal(err)
	}
	return resp
}

func TestSSECapsAndLogoutClosesStream(t *testing.T) {
	e := newEnv(t)
	bob := e.login("bob")
	var open []*http.Response
	for i := 0; i < maxStreamsPerUser; i++ {
		r := bob.openStream(t)
		if r.StatusCode != 200 {
			t.Fatalf("stream %d = %d", i, r.StatusCode)
		}
		open = append(open, r)
	}
	r := bob.openStream(t)
	if r.StatusCode != 429 {
		t.Fatalf("stream over the per-user cap = %d", r.StatusCode)
	}
	r.Body.Close()
	// Logging out closes the streams of that session.
	done := make(chan struct{})
	go func() {
		io.Copy(io.Discard, open[0].Body)
		close(done)
	}()
	if code, _ := bob.do("POST", "/auth/logout", nil, nil); code != 204 {
		t.Fatalf("logout = %d", code)
	}
	select {
	case <-done:
	case <-time.After(5 * time.Second):
		t.Fatal("stream survived logout")
	}
	for _, r := range open {
		r.Body.Close()
	}
}
