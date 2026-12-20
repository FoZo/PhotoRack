package api

import (
	"encoding/json"
	"io"
	"log/slog"
	"net/http"
	"os"
	"path/filepath"
	"strings"
	"testing"

	"photorack/internal/config"
	"photorack/internal/storage"
)

func TestMetaInfoVersionAndHealth(t *testing.T) {
	e := newEnv(t)
	resp, err := http.Get(e.ts.URL + "/api/v1/meta/info")
	if err != nil {
		t.Fatal(err)
	}
	b, _ := io.ReadAll(resp.Body)
	resp.Body.Close()
	s := string(b)
	for _, want := range []string{`"version":"` + config.Version + `"`, `"commit"`, `"buildDate"`, `"apiMajor":1`, `"storageOk":true`, `"require2fa"`, `"features"`} {
		if !strings.Contains(s, want) {
			t.Errorf("meta/info lacks %s: %s", want, s)
		}
	}
	var info struct {
		ServerID string `json:"serverId"`
	}
	json.Unmarshal(b, &info)
	if len(info.ServerID) != 32 {
		t.Errorf("serverId %q", info.ServerID)
	}
	if r2, err := http.Get(e.ts.URL + "/api/v1/meta/info"); err == nil {
		b2, _ := io.ReadAll(r2.Body)
		r2.Body.Close()
		if !strings.Contains(string(b2), `"serverId":"`+info.ServerID+`"`) {
			t.Errorf("serverId changed: %s", b2)
		}
	}
	if strings.Contains(s, e.root) || strings.Contains(s, "/photos") {
		t.Fatal("paths must not leak")
	}
	if !strings.Contains(resp.Header.Get("Content-Security-Policy"), "connect-src 'self' https://api.github.com;") {
		t.Fatalf("csp: %s", resp.Header.Get("Content-Security-Policy"))
	}
	if strings.Count(resp.Header.Get("Content-Security-Policy"), "github") != 1 {
		t.Fatal("only api.github.com may be added")
	}
	hr, _ := http.Get(e.ts.URL + "/api/v1/meta/health")
	hb, _ := io.ReadAll(hr.Body)
	hr.Body.Close()
	if hr.StatusCode != 200 || !strings.Contains(string(hb), `"ok"`) {
		t.Fatalf("health %d %s", hr.StatusCode, hb)
	}
}

func TestStorageSafeModeAPI(t *testing.T) {
	e := newEnv(t)
	log := slog.New(slog.NewTextHandler(io.Discard, nil))
	e.srv.Storage = storage.New(storage.Config{DataDir: e.root, StateDir: e.srv.Cfg.StateDir, WarnFreePct: 0, ScanMaxMissingPct: 50, Version: "t", Log: log}, e.srv.DB)
	admin, bob := e.login("alice"), e.login("bob")

	st := admin.mustJSON("GET", "/admin/storage", nil, 200)
	if st["safeMode"].(map[string]any)["active"] != false || st["data"].(map[string]any)["path"] != e.root {
		t.Fatalf("status %v", st)
	}
	if code, _ := bob.do("GET", "/admin/storage", nil, nil); code != 403 {
		t.Fatalf("non-admin got %d", code)
	}
	if code, _ := bob.do("POST", "/admin/storage/adopt", map[string]any{"confirm": true}, nil); code != 403 {
		t.Fatalf("non-admin adopt got %d", code)
	}

	// The library volume disappears.
	os.Remove(storage.DataMarkerPath(e.root))
	st = admin.mustJSON("POST", "/admin/storage/check", nil, 200)
	if st["safeMode"].(map[string]any)["active"] != true || st["level"] != "error" {
		t.Fatalf("expected safe mode: %v", st)
	}
	var info map[string]any
	_, b := bob.do("GET", "/meta/info", nil, nil)
	if !strings.Contains(string(b), `"storageOk":false`) || strings.Contains(string(b), e.root) {
		t.Fatalf("info: %s", b)
	}
	_ = info
	hr, _ := http.Get(e.ts.URL + "/api/v1/meta/health")
	hr.Body.Close()
	if hr.StatusCode != 503 {
		t.Fatalf("health %d", hr.StatusCode)
	}
	// Writes to the library are refused, reads and admin/auth keep working.
	code, body := bob.do("POST", "/fs/mkdir", map[string]any{"path": "/personal/x"}, nil)
	if code != 503 || !strings.Contains(string(body), "storage_unavailable") {
		t.Fatalf("mkdir in safe mode: %d %s", code, body)
	}
	if code, _ := bob.do("GET", "/browse?path=/personal", nil, nil); code != 200 {
		t.Fatalf("browse %d", code)
	}
	if code, _ := admin.do("GET", "/admin/status", nil, nil); code != 200 {
		t.Fatal("admin status")
	}
	// Adopt needs an explicit confirmation and ends the mode.
	if code, _ := admin.do("POST", "/admin/storage/adopt", map[string]any{}, nil); code != 400 {
		t.Fatalf("adopt without confirm: %d", code)
	}
	st = admin.mustJSON("POST", "/admin/storage/adopt", map[string]any{"confirm": true}, 200)
	if st["safeMode"].(map[string]any)["active"] != false {
		t.Fatalf("adopt: %v", st)
	}
	if code, _ := admin.do("POST", "/admin/storage/confirm-scan", nil, nil); code != 409 {
		t.Fatalf("nothing pending: %d", code)
	}
}

func TestAdminSettingsAndStatusSchema(t *testing.T) {
	e := newEnv(t)
	admin, bob := e.login("alice"), e.login("bob")
	if s := admin.mustJSON("GET", "/admin/settings", nil, 200); s["checkUpdates"] != true {
		t.Fatalf("default must be on: %v", s)
	}
	if s := admin.mustJSON("PATCH", "/admin/settings", map[string]any{"checkUpdates": false}, 200); s["checkUpdates"] != false {
		t.Fatalf("%v", s)
	}
	if s := admin.mustJSON("GET", "/admin/settings", nil, 200); s["checkUpdates"] != false {
		t.Fatalf("not persisted: %v", s)
	}
	if code, _ := admin.do("PATCH", "/admin/settings", map[string]any{"checkUpdates": "x"}, nil); code != 400 {
		t.Fatalf("bad value %d", code)
	}
	// Faces in videos: off by default, kept, and checkUpdates is left alone.
	if s := admin.mustJSON("GET", "/admin/settings", nil, 200); s["faceVideos"] != false {
		t.Fatalf("faceVideos default must be off: %v", s)
	}
	if s := admin.mustJSON("PATCH", "/admin/settings", map[string]any{"faceVideos": true}, 200); s["faceVideos"] != true || s["checkUpdates"] != false {
		t.Fatalf("%v", s)
	}
	if s := admin.mustJSON("GET", "/admin/settings", nil, 200); s["faceVideos"] != true {
		t.Fatalf("faceVideos not persisted: %v", s)
	}
	if code, _ := admin.do("PATCH", "/admin/settings", map[string]any{"faceVideos": 1}, nil); code != 400 {
		t.Fatalf("bad faceVideos value %d", code)
	}
	if code, _ := bob.do("GET", "/admin/settings", nil, nil); code != 403 {
		t.Fatalf("non-admin %d", code)
	}
	st := admin.mustJSON("GET", "/admin/status", nil, 200)
	sc := st["schema"].(map[string]any)
	if sc["current"].(float64) < 10 || sc["current"] != sc["latest"] || st["commit"] == nil {
		t.Fatalf("schema %v", sc)
	}
}

func TestAPKPrefersHigherBundled(t *testing.T) {
	e := newEnv(t)
	app, bundled := t.TempDir(), t.TempDir()
	e.srv.Cfg.AppDir, e.srv.Cfg.BundledAppDir = app, bundled
	write := func(dir, ver string, code int) {
		os.WriteFile(filepath.Join(dir, "photorack.apk"), []byte("apk-"+ver), 0o644)
		os.WriteFile(filepath.Join(dir, "photorack.apk.json"), []byte(`{"version":"`+ver+`","versionCode":`+string(rune('0'+code))+`}`), 0o644)
	}
	get := func() string {
		_, b := e.login("bob").do("GET", "/meta/app", nil, nil)
		return string(b)
	}
	if !strings.Contains(get(), `"available":false`) {
		t.Fatal("no apk yet")
	}
	write(bundled, "1.3.0", 6)
	if !strings.Contains(get(), `"version":"1.3.0"`) {
		t.Fatalf("bundled only: %s", get())
	}
	write(app, "1.2.0", 5) // stale copy on the state volume must not win
	if !strings.Contains(get(), `"version":"1.3.0"`) {
		t.Fatalf("older state apk won: %s", get())
	}
	write(app, "1.3.0", 6) // tie -> AppDir
	if e.srv.apkDir() != app {
		t.Fatal("tie goes to AppDir")
	}
	write(app, "1.4.0", 7)
	if !strings.Contains(get(), `"version":"1.4.0"`) {
		t.Fatalf("newer state apk: %s", get())
	}
}
