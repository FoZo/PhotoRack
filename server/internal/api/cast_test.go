package api

import (
	"fmt"
	"io"
	"net/http"
	"os"
	"path/filepath"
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

// A client that can decode a video itself gets the original at once instead of waiting for a
// converted copy, and the copy when it asks without ?direct= after that failed.
func TestPlaybackDirect(t *testing.T) {
	e := newEnv(t)
	bob := e.login("bob")
	id := e.uploadID(bob, "/personal", "clip.jpg")
	var fp string
	if err := e.srv.DB.R.QueryRow(`SELECT fp FROM media WHERE id=?`, id).Scan(&fp); err != nil {
		t.Fatal(err)
	}
	play := func(ext, vc, ac, q string) map[string]any {
		t.Helper()
		if _, err := e.srv.DB.W.Exec(`UPDATE media SET category='video', ext=?, vcodec=?, acodec=? WHERE id=?`, ext, vc, ac, id); err != nil {
			t.Fatal(err)
		}
		return bob.mustJSON("GET", fmt.Sprintf("/media/%d/playback%s", id, q), nil, 200)
	}
	orig, conv := fmt.Sprintf("/api/v1/media/%d/original", id), fmt.Sprintf("/api/v1/media/%d/video", id)
	if r := play("mp4", "hevc", "aac", "?direct=hevc,av1"); r["status"] != "ready" || r["url"] != orig || r["direct"] != true {
		t.Fatalf("hevc: %v", r)
	}
	// No ffmpeg in the test: "failed" means a conversion was tried.
	for _, x := range [][4]string{
		{"mp4", "hevc", "aac", ""},             // older clients, and after the original did not play
		{"mp4", "hevc", "aac", "?direct=av1"},  // another codec
		{"mkv", "hevc", "aac", "?direct=hevc"}, // a container browsers do not open
		{"mp4", "hevc", "ac3", "?direct=hevc"}, // would play without sound
	} {
		if r := play(x[0], x[1], x[2], x[3]); r["status"] != "failed" || r["direct"] != nil {
			t.Errorf("%v: %v", x, r)
		}
	}
	if r := play("mp4", "h264", "aac", "?direct=hevc"); r["url"] != orig || r["direct"] != nil {
		t.Fatalf("h264: %v", r)
	}
	// A large video can be asked for in a lighter copy; without ffmpeg the original stays.
	if _, err := e.srv.DB.W.Exec(`UPDATE media SET width=2160, height=3840 WHERE id=?`, id); err != nil {
		t.Fatal(err)
	}
	if r := play("mp4", "h264", "aac", ""); r["url"] != orig || r["quality"] != "original" {
		t.Fatalf("large: %v", r)
	}
	if r := play("mp4", "h264", "aac", "?quality=1080"); r["url"] != orig || r["quality"] != nil {
		t.Fatalf("large without a copy: %v", r)
	}
	// A converted copy that is there is used only when asked for, or when the original does not play.
	p := e.srv.Trans.Path(fp)
	if err := os.MkdirAll(filepath.Dir(p), 0o750); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(p, []byte("x"), 0o640); err != nil {
		t.Fatal(err)
	}
	if r := play("mp4", "hevc", "aac", "?direct=hevc"); r["url"] != orig || r["direct"] != true || r["quality"] != "original" {
		t.Fatalf("with a copy: %v", r)
	}
	for _, x := range [][3]string{{"hevc", "", ""}, {"hevc", "?direct=hevc&quality=1080", "1080"}, {"h264", "?quality=1080", "1080"}, {"h264", "?quality=auto", "1080"}} {
		if r := play("mp4", x[0], "aac", x[1]); r["url"] != conv || r["direct"] != nil || (r["quality"] != nil) != (x[2] != "") || (x[2] != "" && r["quality"] != x[2]) {
			t.Fatalf("copy %v: %v", x, r)
		}
	}
	if r := bob.mustJSON("POST", fmt.Sprintf("/media/%d/cast", id), nil, 200); r["direct"] != nil {
		t.Fatalf("cast h264: %v", r)
	}
	play("mp4", "hevc", "aac", "")
	if r := bob.mustJSON("POST", fmt.Sprintf("/media/%d/cast", id), nil, 200); r["direct"] != true {
		t.Fatalf("cast with a copy: %v", r)
	}
	// Full HD has no lighter copy.
	if _, err := e.srv.DB.W.Exec(`UPDATE media SET width=1920, height=1080 WHERE id=?`, id); err != nil {
		t.Fatal(err)
	}
	if r := play("mp4", "h264", "aac", "?quality=1080"); r["url"] != orig || r["quality"] != nil {
		t.Fatalf("full hd: %v", r)
	}
}
