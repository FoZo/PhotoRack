package api

import (
	"io"
	"net/http"
	"strings"
	"testing"
	"time"
)

// castGet fetches a cast link the way a TV does: no cookie, no token.
func castGet(t *testing.T, e *env, link string) (*http.Response, []byte) {
	t.Helper()
	path := strings.TrimPrefix(link, e.srv.Cfg.BaseURL)
	resp, err := http.Get(e.ts.URL + path)
	if err != nil {
		t.Fatal(err)
	}
	defer resp.Body.Close()
	b, _ := io.ReadAll(resp.Body)
	return resp, b
}

func TestCastLinks(t *testing.T) {
	e := newEnv(t)
	bob := e.login("bob")
	code, out := bob.upload("/personal", "beach.jpg", jpegBytes(), nil)
	if code != 200 {
		t.Fatalf("upload: %d %v", code, out)
	}
	id := int64(out["media"].(map[string]any)["id"].(float64))
	idS := itoa64(id)

	r := bob.mustJSON("POST", "/media/"+idS+"/cast", nil, 200)
	link, _ := r["url"].(string)
	if r["status"] != "ready" || r["image"] != true || r["mime"] != "image/webp" || r["title"] != "beach.jpg" ||
		!strings.HasPrefix(link, "http://example.test/api/v1/cast/") || "http://example.test"+r["path"].(string) != link {
		t.Fatalf("cast: %v", r)
	}

	// The TV can fetch it without signing in (the test has no image tools: the preview itself
	// fails with 415, which still shows the link was accepted).
	resp, _ := castGet(t, e, link)
	if resp.StatusCode == 404 || resp.StatusCode == 401 {
		t.Fatalf("cast link refused: %d", resp.StatusCode)
	}
	if resp.Header.Get("Cross-Origin-Resource-Policy") != "cross-origin" {
		t.Fatalf("CORP: %q", resp.Header.Get("Cross-Origin-Resource-Policy"))
	}

	// A changed token, a link for another item or kind, and an expired link do not work.
	tampered := link[:len(link)-2] + "xx"
	if resp, _ := castGet(t, e, tampered); resp.StatusCode != 404 {
		t.Fatalf("tampered: %d", resp.StatusCode)
	}
	claim, ok := e.srv.castParse(link[strings.LastIndex(link, "/")+1:])
	if !ok || claim.mediaID != id || claim.kind != castImage {
		t.Fatalf("claim: %+v %v", claim, ok)
	}
	expired := e.srv.castToken(claim.sessID, claim.userID, id, castImage, time.Now().Add(-time.Second))
	if resp, _ := castGet(t, e, "/api/v1/cast/"+expired); resp.StatusCode != 404 {
		t.Fatalf("expired: %d", resp.StatusCode)
	}

	// Another user cannot cast bob's photo.
	alice := e.login("alice")
	if code, _ := alice.do("POST", "/media/"+idS+"/cast", nil, nil); code != 404 && code != 403 {
		t.Fatalf("other user cast: %d", code)
	}

	// A link made for bob stops working for a photo bob can no longer see, and after he signs out.
	other := e.srv.castToken(claim.sessID, claim.userID, id+1000, castImage, time.Now().Add(time.Hour))
	if resp, _ := castGet(t, e, "/api/v1/cast/"+other); resp.StatusCode != 404 {
		t.Fatalf("unknown item: %d", resp.StatusCode)
	}
	if code, _ := bob.do("POST", "/auth/logout", nil, nil); code != 204 {
		t.Fatalf("logout: %d", code)
	}
	if resp, _ := castGet(t, e, link); resp.StatusCode != 404 {
		t.Fatalf("after logout: %d", resp.StatusCode)
	}
}

// A video browsers cannot play but a Google TV can (HEVC) is cast as it is, unless the client
// asks for the converted copy after the TV refused it.
func TestCastVideoOriginalFirst(t *testing.T) {
	e := newEnv(t)
	bob := e.login("bob")
	// Uploads are checked by content: a photo becomes the "video" in the database.
	data := append(jpegBytes(), []byte("clip")...)
	code, out := bob.upload("/personal", "clip.jpg", data, nil)
	if code != 200 {
		t.Fatalf("upload: %d %v", code, out)
	}
	idS := itoa64(int64(out["media"].(map[string]any)["id"].(float64)))
	set := func(vc string) {
		if _, err := e.srv.DB.W.Exec(`UPDATE media SET category='video', ext='mp4', vcodec=?, acodec='aac', duration_ms=5000 WHERE id=?`, vc, idS); err != nil {
			t.Fatal(err)
		}
	}

	set("hevc")
	r := bob.mustJSON("POST", "/media/"+idS+"/cast", nil, 200)
	link, _ := r["url"].(string)
	claim, ok := e.srv.castParse(link[strings.LastIndex(link, "/")+1:])
	if r["status"] != "ready" || r["direct"] != true || r["image"] != false || r["mime"] != "video/mp4" || !ok || claim.kind != castOriginal {
		t.Fatalf("hevc cast: %v %+v", r, claim)
	}
	resp, body := castGet(t, e, link)
	if resp.StatusCode != 200 || string(body) != string(data) {
		t.Fatalf("original over the cast link: %d %q", resp.StatusCode, body)
	}
	// After the TV refused it: the converted copy (no ffmpeg in the test: it cannot be made).
	if code, b := bob.do("POST", "/media/"+idS+"/cast?convert=1", nil, nil); code != 415 || strings.Contains(string(b), `"direct"`) {
		t.Fatalf("convert=1: %d %s", code, b)
	}

	// H.264 plays everywhere: the original, nothing to fall back to.
	set("h264")
	if r := bob.mustJSON("POST", "/media/"+idS+"/cast", nil, 200); r["direct"] != nil || r["status"] != "ready" {
		t.Fatalf("h264 cast: %v", r)
	}
	// A codec TVs do not play either (MPEG-2) goes straight to the conversion.
	set("mpeg2video")
	if code, b := bob.do("POST", "/media/"+idS+"/cast", nil, nil); code != 415 || strings.Contains(string(b), `"direct"`) {
		t.Fatalf("mpeg2 cast: %d %s", code, b)
	}
}
