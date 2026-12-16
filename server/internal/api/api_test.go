package api

import (
	"bytes"
	"crypto/sha1"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"io"
	"log/slog"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"strings"
	"testing"

	"photorack/internal/audit"
	"photorack/internal/auth"
	"photorack/internal/config"
	"photorack/internal/db"
	"photorack/internal/jobs"
	"photorack/internal/library"
	"photorack/internal/media"
	"photorack/internal/scanner"
	"photorack/internal/vfs"
)

type env struct {
	t    *testing.T
	srv  *Server
	ts   *httptest.Server
	root string
}

func newEnv(t *testing.T) *env {
	t.Helper()
	data, state := t.TempDir(), t.TempDir()
	for _, d := range []string{"users/alice", "users/bob", "shared/Family", ".photorack/trash", ".photorack/uploads", ".photorack/tmp"} {
		os.MkdirAll(filepath.Join(data, d), 0o755)
	}
	cfg := &config.Config{BaseURL: "http://example.test", BaseOrigin: "http://example.test", DataDir: data, StateDir: state, WebDir: state,
		SecretKey: make([]byte, 32), InsecureCookies: true, Workers: 1, MaxUploadBytes: 1 << 30}
	d, err := db.Open(filepath.Join(state, "t.db"))
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { d.Close() })
	res, _ := vfs.NewResolver(data)
	log := slog.New(slog.NewTextHandler(io.Discard, nil))
	tools := &media.Tools{Versions: map[string]string{}}
	thumbs := media.NewThumbs(tools, state, 1)
	wk := &jobs.Workers{DB: d, Tools: tools, Thumbs: thumbs, Trans: media.NewTranscoder(tools, state, thumbs.TmpDir(), 1), Log: log, Root: res.Root}
	wk.Init()
	sc := scanner.New(d, res, log)
	srv := NewServer(&Server{Cfg: cfg, DB: d, Auth: auth.NewService(d, cfg.SecretKey, "test", false), Audit: audit.New(d), Res: res,
		Lib: &library.Lib{DB: d}, Scan: sc, Tools: tools, Thumbs: thumbs, Trans: wk.Trans, Jobs: wk, Log: log})
	sc.OnChange = srv.Hub.Publish
	e := &env{t: t, srv: srv, ts: httptest.NewServer(srv.Handler()), root: data}
	t.Cleanup(e.ts.Close)
	for _, u := range []string{"alice", "bob"} {
		if _, err := srv.Auth.CreateUser(t.Context(), u, u+"-password-1", "", u == "alice", nil); err != nil {
			t.Fatal(err)
		}
	}
	return e
}

type client struct {
	e     *env
	token string
}

func (e *env) login(user string) *client {
	e.t.Helper()
	c := &client{e: e}
	code, body := c.do("POST", "/auth/login", map[string]any{"username": user, "password": user + "-password-1", "client": "mobile"}, nil)
	if code != 200 {
		e.t.Fatalf("login %s: %d %s", user, code, body)
	}
	var out struct{ Token string }
	json.Unmarshal(body, &out)
	c.token = out.Token
	return c
}

func (c *client) do(method, path string, body any, hdr map[string]string) (int, []byte) {
	var rd io.Reader
	switch b := body.(type) {
	case nil:
	case []byte:
		rd = bytes.NewReader(b)
	default:
		j, _ := json.Marshal(b)
		rd = bytes.NewReader(j)
	}
	req, _ := http.NewRequest(method, c.e.ts.URL+"/api/v1"+path, rd)
	req.Header.Set("Content-Type", "application/json")
	if c.token != "" {
		req.Header.Set("Authorization", "Bearer "+c.token)
	}
	for k, v := range hdr {
		req.Header.Set(k, v)
	}
	resp, err := http.DefaultClient.Do(req)
	if err != nil {
		c.e.t.Fatal(err)
	}
	defer resp.Body.Close()
	b, _ := io.ReadAll(resp.Body)
	return resp.StatusCode, b
}

func jpegBytes() []byte {
	return append([]byte{0xff, 0xd8, 0xff, 0xe0}, bytes.Repeat([]byte("abcdefgh"), 2000)...)
}

func (c *client) upload(dir, name string, data []byte, extra map[string]any) (int, map[string]any) {
	sum := sha1.Sum(data)
	req := map[string]any{"directory": dir, "filename": name, "size": len(data), "sha1": hex.EncodeToString(sum[:])}
	for k, v := range extra {
		req[k] = v
	}
	code, body := c.do("POST", "/uploads", req, nil)
	var out map[string]any
	json.Unmarshal(body, &out)
	if code != 200 || out["status"] != "created" {
		return code, out
	}
	id := out["uploadId"].(string)
	half := len(data) / 2
	for _, r := range [][2]int{{0, half}, {half, len(data)}} {
		c.e.t.Helper()
		code, b := c.do("PUT", "/uploads/"+id, data[r[0]:r[1]], map[string]string{"Content-Range": fmt.Sprintf("bytes %d-%d/%d", r[0], r[1]-1, len(data))})
		if code != 200 {
			c.e.t.Fatalf("chunk: %d %s", code, b)
		}
	}
	code, body = c.do("POST", "/uploads/"+id+"/complete", nil, nil)
	out = nil
	json.Unmarshal(body, &out)
	return code, out
}

func TestUploadFlow(t *testing.T) {
	e := newEnv(t)
	alice := e.login("alice")
	data := jpegBytes()
	code, out := alice.upload("/personal", "a.jpg", data, nil)
	if code != 200 || out["status"] != "done" {
		t.Fatalf("complete: %d %v", code, out)
	}
	m := out["media"].(map[string]any)
	if m["path"] != "/personal/a.jpg" || m["permission"] != "write" {
		t.Fatalf("media %v", m)
	}
	got, err := os.ReadFile(filepath.Join(e.root, "users/alice/a.jpg"))
	if err != nil || !bytes.Equal(got, data) {
		t.Fatalf("file content mismatch: %v", err)
	}
	if ents, _ := os.ReadDir(filepath.Join(e.root, ".photorack/uploads")); len(ents) != 0 {
		t.Fatal("part file left behind")
	}
	// Conflict: rename, skip, overwrite.
	_, out = alice.upload("/personal", "a.jpg", data, nil)
	if out["media"].(map[string]any)["name"] != "a (1).jpg" {
		t.Fatalf("rename conflict: %v", out)
	}
	if code, out = alice.upload("/personal", "a.jpg", data, map[string]any{"conflict": "skip"}); out["status"] != "skipped" {
		t.Fatalf("skip: %d %v", code, out)
	}
	data2 := append(append([]byte{}, data...), 'z')
	_, out = alice.upload("/personal", "a.jpg", data2, map[string]any{"conflict": "overwrite"})
	if out["status"] != "done" {
		t.Fatalf("overwrite: %v", out)
	}
	if b, _ := os.ReadFile(filepath.Join(e.root, "users/alice/a.jpg")); !bytes.Equal(b, data2) {
		t.Fatal("overwrite content")
	}
	_, tb := alice.do("GET", "/trash", nil, nil)
	if !strings.Contains(string(tb), `"a.jpg"`) {
		t.Fatalf("overwritten original not in trash: %s", tb)
	}
	// Dedupe by sha1 (computed from the upload).
	code, out = alice.upload("/personal", "dup.jpg", data2, map[string]any{"dedupe": true})
	if out["status"] != "exists" {
		t.Fatalf("dedupe: %d %v", code, out)
	}
	// Folder upload creates intermediate directories.
	code, out = alice.upload("/personal", "p.jpg", data, map[string]any{"relativePath": "x/y/p.jpg"})
	if out["media"].(map[string]any)["path"] != "/personal/x/y/p.jpg" {
		t.Fatalf("relativePath: %d %v", code, out)
	}
	// Rejections.
	if code, _ := alice.do("POST", "/uploads", map[string]any{"directory": "/personal", "filename": "evil.php", "size": 5}, nil); code != 415 {
		t.Fatalf("unsupported type: %d", code)
	}
	if code, _ := alice.do("POST", "/uploads", map[string]any{"directory": "/personal", "filename": "../x.jpg", "size": 5}, nil); code != 400 {
		t.Fatalf("bad filename: %d", code)
	}
	if code, _ := alice.do("POST", "/uploads", map[string]any{"directory": "/personal/../../etc", "filename": "x.jpg", "size": 5}, nil); code != 400 {
		t.Fatalf("traversal directory: %d", code)
	}
	if code, _ := alice.do("POST", "/uploads", map[string]any{"directory": "/personal", "filename": "x.jpg", "size": 1 << 40}, nil); code != 413 {
		t.Fatalf("too large: %d", code)
	}
	_, out = alice.upload("/personal", "html.jpg", []byte("<html><script>alert(1)</script></html>"), nil)
	if out["error"] == nil {
		t.Fatalf("html content accepted as jpg: %v", out)
	}
	// Resume semantics: wrong offset gives 409 with the current offset.
	_, body := alice.do("POST", "/uploads", map[string]any{"directory": "/personal", "filename": "r.jpg", "size": 100}, nil)
	var cr map[string]any
	json.Unmarshal(body, &cr)
	id := cr["uploadId"].(string)
	if code, b := alice.do("PUT", "/uploads/"+id, bytes.Repeat([]byte("x"), 10), map[string]string{"Content-Range": "bytes 5-14/100"}); code != 409 || !strings.Contains(string(b), `"offset":0`) {
		t.Fatalf("offset mismatch: %d %s", code, b)
	}
	if code, _ := alice.do("POST", "/uploads/"+id+"/complete", nil, nil); code != 400 {
		t.Fatalf("incomplete complete: %d", code)
	}
	// Another user cannot touch this upload or write into alice's space.
	bob := e.login("bob")
	if code, _ := bob.do("GET", "/uploads/"+id, nil, nil); code != 404 {
		t.Fatalf("foreign upload visible: %d", code)
	}
	if code, _ := bob.do("POST", "/uploads", map[string]any{"directory": "/personal", "filename": "b.jpg", "size": 5}, nil); code != 200 {
		t.Fatalf("bob own space: %d", code)
	}
	if code, _ := alice.do("DELETE", "/uploads/"+id, nil, nil); code != 204 {
		t.Fatalf("delete upload: %d", code)
	}
}

func TestAccessControl(t *testing.T) {
	e := newEnv(t)
	alice, bob := e.login("alice"), e.login("bob")
	_, out := alice.upload("/personal", "secret.jpg", jpegBytes(), nil)
	id := int64(out["media"].(map[string]any)["id"].(float64))
	for _, p := range []string{"", "/thumb/sm", "/original", "/playback", "/video"} {
		if code, _ := bob.do("GET", fmt.Sprintf("/media/%d%s", id, p), nil, nil); code != 404 {
			t.Errorf("bob GET media%s = %d, want 404", p, code)
		}
	}
	for _, m := range []string{"PUT", "DELETE"} {
		if code, _ := bob.do(m, fmt.Sprintf("/media/%d/favorite", id), nil, nil); code != 404 {
			t.Errorf("bob %s favorite = %d", m, code)
		}
	}
	if code, _ := bob.do("POST", fmt.Sprintf("/media/%d/edit", id), map[string]any{"ops": []any{map[string]any{"op": "mute"}}}, nil); code != 404 {
		t.Errorf("bob edit = %d", code)
	}
	if code, _ := bob.do("POST", "/fs/delete", map[string]any{"paths": []string{"/personal/secret.jpg"}}, nil); code != 404 {
		t.Errorf("bob delete own-space lookalike = %d", code)
	}
	// Real paths and other users' spaces are not addressable.
	for _, p := range []string{"/users/alice", "/personal/../alice", "/with-me/1", "/shared"} {
		if code, _ := bob.do("GET", "/browse?path="+p, nil, nil); code == 200 {
			t.Errorf("bob browse %q succeeded", p)
		}
	}
	// Share read-only: bob can see, not modify.
	if code, b := alice.do("POST", "/fs/mkdir", map[string]any{"path": "/personal/Shared1"}, nil); code != 201 {
		t.Fatalf("mkdir %d %s", code, b)
	}
	alice.upload("/personal/Shared1", "s.jpg", jpegBytes(), nil)
	if code, b := alice.do("POST", "/shares", map[string]any{"path": "/personal/Shared1", "username": "bob", "rights": []string{"read"}}, nil); code != 201 {
		t.Fatalf("share %d %s", code, b)
	}
	code, b := bob.do("GET", "/browse?path=/with-me/1", nil, nil)
	if code != 200 || !strings.Contains(string(b), `"/with-me/1/s.jpg"`) {
		t.Fatalf("received browse: %d %s", code, b)
	}
	if code, _ := bob.do("POST", "/fs/delete", map[string]any{"paths": []string{"/with-me/1/s.jpg"}}, nil); code != 403 {
		t.Fatalf("read-only delete = %d", code)
	}
	if code, _ := bob.do("POST", "/fs/mkdir", map[string]any{"path": "/with-me/1/new"}, nil); code != 403 {
		t.Fatalf("read-only mkdir = %d", code)
	}
	// Sharing the personal root or a shared path is refused.
	if code, _ := alice.do("POST", "/shares", map[string]any{"path": "/personal", "username": "bob", "rights": []string{"read"}}, nil); code != 400 {
		t.Fatalf("share root = %d", code)
	}
	// Admin endpoints for non-admins.
	if code, _ := bob.do("GET", "/admin/users", nil, nil); code != 403 {
		t.Fatalf("admin as user = %d", code)
	}
	if code, _ := (&client{e: e}).do("GET", "/browse?path=/", nil, nil); code != 401 {
		t.Fatalf("anonymous = %d", code)
	}
}

func TestCSRFAndHeaders(t *testing.T) {
	e := newEnv(t)
	req, _ := http.NewRequest("POST", e.ts.URL+"/api/v1/auth/login", strings.NewReader(`{"username":"alice","password":"alice-password-1","client":"web"}`))
	req.Header.Set("Content-Type", "application/json")
	resp, _ := http.DefaultClient.Do(req)
	var cookie *http.Cookie
	for _, c := range resp.Cookies() {
		if c.Name == "photorack_session" {
			cookie = c
		}
	}
	resp.Body.Close()
	if cookie == nil || !cookie.HttpOnly || cookie.SameSite != http.SameSiteStrictMode {
		t.Fatalf("session cookie %+v", cookie)
	}
	post := func(hdr map[string]string) int {
		r, _ := http.NewRequest("POST", e.ts.URL+"/api/v1/fs/mkdir", strings.NewReader(`{"path":"/personal/csrf"}`))
		r.AddCookie(cookie)
		for k, v := range hdr {
			r.Header.Set(k, v)
		}
		rs, err := http.DefaultClient.Do(r)
		if err != nil {
			t.Fatal(err)
		}
		rs.Body.Close()
		return rs.StatusCode
	}
	if c := post(nil); c != 403 {
		t.Fatalf("cookie POST without header = %d", c)
	}
	if c := post(map[string]string{"X-PhotoRack-Request": "1", "Origin": "http://evil.test"}); c != 403 {
		t.Fatalf("foreign origin = %d", c)
	}
	if c := post(map[string]string{"X-PhotoRack-Request": "1", "Origin": "http://example.test"}); c != 201 {
		t.Fatalf("valid cookie POST = %d", c)
	}
	// GET works with the cookie alone; headers are present.
	r, _ := http.NewRequest("GET", e.ts.URL+"/api/v1/auth/me", nil)
	r.AddCookie(cookie)
	rs, _ := http.DefaultClient.Do(r)
	rs.Body.Close()
	if rs.StatusCode != 200 || rs.Header.Get("Content-Security-Policy") == "" || rs.Header.Get("X-Content-Type-Options") != "nosniff" ||
		rs.Header.Get("Referrer-Policy") != "no-referrer" || rs.Header.Get("Access-Control-Allow-Origin") != "" {
		t.Fatalf("headers: %d %v", rs.StatusCode, rs.Header)
	}
}

func TestLoginLockoutAndGenericErrors(t *testing.T) {
	e := newEnv(t)
	c := &client{e: e}
	var msgs []string
	for i := 0; i < 5; i++ {
		code, b := c.do("POST", "/auth/login", map[string]any{"username": "alice", "password": "wrong-password"}, nil)
		if code != 401 {
			t.Fatalf("attempt %d: %d", i, code)
		}
		msgs = append(msgs, string(b))
	}
	_, ub := c.do("POST", "/auth/login", map[string]any{"username": "nobody", "password": "wrong-password"}, nil)
	msgs[1] = string(ub)
	if msgs[0] != msgs[1] {
		t.Fatalf("known and unknown users distinguishable: %s vs %s", msgs[0], msgs[1])
	}
	code, _ := c.do("POST", "/auth/login", map[string]any{"username": "alice", "password": "alice-password-1"}, nil)
	if code != 429 {
		t.Fatalf("locked login = %d", code)
	}
}

func TestTrashRestoreAndFS(t *testing.T) {
	e := newEnv(t)
	alice := e.login("alice")
	alice.upload("/personal", "t.jpg", jpegBytes(), nil)
	if code, _ := alice.do("POST", "/fs/mkdir", map[string]any{"path": "/personal/Dest"}, nil); code != 201 {
		t.Fatal("mkdir")
	}
	code, b := alice.do("POST", "/fs/move", map[string]any{"paths": []string{"/personal/t.jpg"}, "destination": "/personal/Dest"}, nil)
	if code != 200 || !strings.Contains(string(b), `"newPath":"/personal/Dest/t.jpg"`) {
		t.Fatalf("move: %d %s", code, b)
	}
	if code, b = alice.do("POST", "/fs/rename", map[string]any{"path": "/personal/Dest/t.jpg", "newName": "../evil.jpg"}, nil); code != 400 {
		t.Fatalf("rename traversal: %d %s", code, b)
	}
	if code, b = alice.do("POST", "/fs/rename", map[string]any{"path": "/personal/Dest/t.jpg", "newName": "t.exe"}, nil); code != 400 {
		t.Fatalf("rename to unsupported ext: %d %s", code, b)
	}
	if code, b = alice.do("POST", "/fs/delete", map[string]any{"paths": []string{"/personal"}}, nil); code == 200 {
		t.Fatalf("deleting the personal root allowed: %s", b)
	}
	if code, b = alice.do("POST", "/fs/delete", map[string]any{"paths": []string{"/personal/Dest"}}, nil); code != 200 || !strings.Contains(string(b), `"trashed":1`) {
		t.Fatalf("delete: %d %s", code, b)
	}
	if _, err := os.Stat(filepath.Join(e.root, "users/alice/Dest")); !os.IsNotExist(err) {
		t.Fatal("folder still on disk")
	}
	_, b = alice.do("GET", "/trash", nil, nil)
	var tr struct{ Items []map[string]any }
	json.Unmarshal(b, &tr)
	if len(tr.Items) != 1 || tr.Items[0]["isDir"] != true {
		t.Fatalf("trash list %s", b)
	}
	code, b = alice.do("POST", "/trash/restore", map[string]any{"ids": []string{tr.Items[0]["id"].(string)}}, nil)
	if code != 200 || !strings.Contains(string(b), `"restored":1`) {
		t.Fatalf("restore: %d %s", code, b)
	}
	if _, err := os.Stat(filepath.Join(e.root, "users/alice/Dest/t.jpg")); err != nil {
		t.Fatal("restored file missing")
	}
	_, b = alice.do("GET", "/search?q=t.jpg", nil, nil)
	if !strings.Contains(string(b), `"/personal/Dest/t.jpg"`) {
		t.Fatalf("restored file not indexed: %s", b)
	}
	// Zip download is single-use.
	_, b = alice.do("POST", "/fs/download", map[string]any{"paths": []string{"/personal/Dest"}}, nil)
	var dl struct{ URL string }
	json.Unmarshal(b, &dl)
	for i, want := range []int{200, 404} {
		resp, body := alice.raw("GET", strings.TrimPrefix(dl.URL, "/api/v1"), nil)
		if resp.StatusCode != want {
			t.Fatalf("download #%d = %d", i, resp.StatusCode)
		}
		if want == 200 && !bytes.HasPrefix(body, []byte("PK")) {
			t.Fatal("not a zip")
		}
	}
}

func TestSettingsLanguage(t *testing.T) {
	e := newEnv(t)
	c := e.login("alice")
	// In order: the last accepted value ("bg") must be the one stored.
	for _, x := range []struct {
		lang string
		want int
	}{{"de", 200}, {"pt-BR", 200}, {"bg", 200}, {"", 400}, {"EN", 400}, {"../x", 400}, {"a-very-long-code", 400}} {
		if code, b := c.do("PUT", "/me/settings", map[string]any{"language": x.lang}, nil); code != x.want {
			t.Errorf("language %q: %d %s, want %d", x.lang, code, b, x.want)
		}
	}
	code, b := c.do("GET", "/me/settings", nil, nil)
	if code != 200 || !strings.Contains(string(b), `"language":"bg"`) {
		t.Fatalf("settings after changes: %d %s", code, b)
	}
}

func TestSettingsRawPairs(t *testing.T) {
	e := newEnv(t)
	c := e.login("alice")
	_, b := c.do("GET", "/me/settings", nil, nil)
	if j := jsonOf(t, b); j["rawPairs"] != "jpeg" || j["hideRawDuplicates"] != true {
		t.Fatalf("default: %s", b)
	}
	for _, x := range []struct {
		body             map[string]any
		pairs            string
		hide, badRequest bool
	}{
		{map[string]any{"rawPairs": "raw"}, "raw", false, false},
		{map[string]any{"hideRawDuplicates": true}, "jpeg", true, false}, // an older app
		{map[string]any{"hideRawDuplicates": false}, "both", false, false},
		{map[string]any{"rawPairs": "jpeg"}, "jpeg", true, false},
		{map[string]any{"rawPairs": "tiff"}, "jpeg", true, true},
	} {
		code, b := c.do("PUT", "/me/settings", x.body, nil)
		if x.badRequest {
			if code != 400 {
				t.Errorf("%v: %d %s", x.body, code, b)
			}
			continue
		}
		if j := jsonOf(t, b); code != 200 || j["rawPairs"] != x.pairs || j["hideRawDuplicates"] != x.hide {
			t.Errorf("%v: %d %s", x.body, code, b)
		}
	}
}

func TestDecodeOldSettings(t *testing.T) {
	if st := auth.DecodeSettings(`{"hideRawDuplicates":false}`); st.RawPairs != auth.RawPairsBoth || st.HideRawDuplicates {
		t.Fatalf("old setting off: %+v", st)
	}
	if st := auth.DecodeSettings(`{}`); st.RawPairs != auth.RawPairsJPEG || !st.HideRawDuplicates {
		t.Fatalf("nothing stored: %+v", st)
	}
	if st := auth.DecodeSettings(`{"hideRawDuplicates":true,"rawPairs":"raw"}`); st.RawPairs != auth.RawPairsRAW || st.HideRawDuplicates {
		t.Fatalf("new value wins: %+v", st)
	}
}

func TestSettingsFilterAPI(t *testing.T) {
	e := newEnv(t)
	alice := e.login("alice")
	alice.upload("/personal", "p.jpg", jpegBytes(), nil)
	alice.upload("/personal", "q.png", append([]byte("\x89PNG\r\n\x1a\n"), make([]byte, 100)...), nil)
	_, b := alice.do("GET", "/browse?path=/personal", nil, nil)
	if !strings.Contains(string(b), "p.jpg") || !strings.Contains(string(b), "q.png") {
		t.Fatalf("both expected: %s", b)
	}
	if code, _ := alice.do("PUT", "/me/settings", map[string]any{"visibleExtensions": []string{"jpg"}}, nil); code != 200 {
		t.Fatal("settings")
	}
	_, b = alice.do("GET", "/browse?path=/personal", nil, nil)
	if strings.Contains(string(b), "q.png") || !strings.Contains(string(b), `"total":1`) {
		t.Fatalf("filter not applied in browse: %s", b)
	}
	_, b = alice.do("GET", "/search?q=q.png", nil, nil)
	if strings.Contains(string(b), "q.png") {
		t.Fatalf("filter not applied in search: %s", b)
	}
	if code, _ := alice.do("PUT", "/me/settings", map[string]any{"visibleExtensions": []string{"exe"}}, nil); code != 400 {
		t.Fatal("invalid extension accepted")
	}
}

// Hidden types can still be uploaded, and a folder with nothing but RAWs shows them.
func TestHiddenRawUploadAndFolder(t *testing.T) {
	e := newEnv(t)
	alice := e.login("alice")
	if code, _ := alice.do("PUT", "/me/settings", map[string]any{"visibleExtensions": []string{"jpg"}}, nil); code != 200 {
		t.Fatal("settings")
	}
	if code, b := alice.do("POST", "/fs/mkdir", map[string]any{"path": "/personal/Raws"}, nil); code >= 300 {
		t.Fatalf("mkdir: %d %s", code, b)
	}
	raw := append([]byte("II*\x00"), make([]byte, 200)...)
	if code, m := alice.upload("/personal/Raws", "x.nef", raw, nil); code >= 300 {
		t.Fatalf("hidden type refused: %d %v", code, m)
	}
	browse := func() string {
		_, b := alice.do("GET", "/browse?path=/personal/Raws", nil, nil)
		return string(b)
	}
	if b := browse(); !strings.Contains(b, "x.nef") || !strings.Contains(b, `"total":1`) {
		t.Fatalf("raw-only folder must show its RAWs: %s", b)
	}
	if f := folderEntry(alice, "/personal", "Raws"); f["itemCount"] != float64(1) {
		t.Fatalf("folder card: %v", f)
	}
	if _, b := alice.do("GET", "/search?q=x.nef", nil, nil); strings.Contains(string(b), "x.nef") {
		t.Fatalf("search must keep the filter: %s", b)
	}
	alice.upload("/personal/Raws", "y.jpg", jpegBytes(), nil)
	if b := browse(); strings.Contains(b, "x.nef") || !strings.Contains(b, "y.jpg") {
		t.Fatalf("mixed folder must hide RAWs: %s", b)
	}
}

// Messaging apps save WebP or HEIC pictures as .jpg: the upload is kept with the extension of what
// it really is; content that is no image at all is still refused.
func TestUploadMislabelledImage(t *testing.T) {
	e := newEnv(t)
	alice := e.login("alice")
	webp := append([]byte("RIFF\x00\x00\x00\x00WEBPVP8 "), bytes.Repeat([]byte("abcdefgh"), 2000)...)
	code, out := alice.upload("/personal", "IMG-664ea6-V.jpg", webp, nil)
	if code != 200 || out["status"] != "done" {
		t.Fatalf("webp as jpg: %d %v", code, out)
	}
	if p := out["media"].(map[string]any)["path"]; p != "/personal/IMG-664ea6-V.webp" {
		t.Fatalf("path %v", p)
	}
	if _, err := os.Stat(filepath.Join(e.root, "users/alice/IMG-664ea6-V.webp")); err != nil {
		t.Fatal(err)
	}
	heic := append([]byte("\x00\x00\x00\x18ftypheic"), bytes.Repeat([]byte("abcdefgh"), 2000)...)
	if code, out := alice.upload("/personal", "b.JPG", heic, nil); code != 200 || out["media"].(map[string]any)["path"] != "/personal/b.heic" {
		t.Fatalf("heic as jpg: %d %v", code, out)
	}
	if code, out := alice.upload("/personal", "c.jpg", jpegBytes(), nil); code != 200 || out["media"].(map[string]any)["path"] != "/personal/c.jpg" {
		t.Fatalf("real jpg: %d %v", code, out)
	}
	html := append([]byte("<html><script>alert(1)</script>"), bytes.Repeat([]byte(" "), 2000)...)
	if code, _ := alice.upload("/personal", "d.jpg", html, nil); code != 415 {
		t.Fatalf("html as jpg: %d", code)
	}
	if code, _ := alice.upload("/personal", "e.mp4", webp, nil); code != 415 {
		t.Fatalf("webp as mp4: %d", code)
	}
}
