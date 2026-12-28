package api

import (
	"bytes"
	"crypto/sha1"
	"encoding/hex"
	"encoding/json"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"

	"photorack/internal/dedupe"
)

func sumOf(b []byte) string { s := sha1.Sum(b); return hex.EncodeToString(s[:]) }

func photo(tag string) []byte { return append(jpegBytes(), []byte(tag)...) }

func (c *client) json(method, path string, body any) (int, map[string]any) {
	code, b := c.do(method, path, body, nil)
	var out map[string]any
	json.Unmarshal(b, &out)
	return code, out
}

func TestBackupPlacesExistingFiles(t *testing.T) {
	e := newEnv(t)
	alice := e.login("alice")
	old := photo("synology")
	// The copy from the old NAS, somewhere else in the personal space.
	if _, out := alice.upload("/personal", "IMG_1.jpg", old, map[string]any{"relativePath": "Synology/2016/IMG_1.jpg"}); out["status"] != "done" {
		t.Fatalf("seed: %v", out)
	}
	sum := sumOf(old)
	check := func(dir string) []any {
		t.Helper()
		body := map[string]any{"sha1s": []string{sum}}
		if dir != "" {
			body["directory"] = dir
		}
		code, out := alice.json("POST", "/backup/check", body)
		if code != 200 {
			t.Fatalf("check: %d %v", code, out)
		}
		return out["existing"].([]any)
	}
	// Older apps: anywhere in the personal space counts. Newer apps: only inside the folder.
	if len(check("")) != 1 || len(check("/personal/MobileBackup")) != 0 {
		t.Fatal("check results")
	}
	// The copy outside the folder is reported as "elsewhere": the upload will place it.
	if _, out := alice.json("POST", "/backup/check", map[string]any{"sha1s": []string{sum}, "directory": "/personal/MobileBackup"}); len(out["elsewhere"].([]any)) != 1 {
		t.Fatalf("elsewhere: %v", out)
	}
	os.MkdirAll(filepath.Join(e.root, "users/alice/MobileBackup"), 0o755) // the app creates it first
	backup := map[string]any{"dedupe": true, "relativePath": "Phone/2016/01/IMG_1.jpg"}
	code, out := alice.upload("/personal/MobileBackup", "IMG_1.jpg", old, backup)
	if code != 200 || out["status"] != "exists" || out["placed"] == nil {
		t.Fatalf("expected the old copy placed into the backup folder: %d %v", code, out)
	}
	if m := out["media"].(map[string]any); m["path"] != "/personal/MobileBackup/Phone/2016/01/IMG_1.jpg" {
		t.Fatalf("placed at %v", m["path"])
	}
	placed := filepath.Join(e.root, "users/alice/MobileBackup/Phone/2016/01/IMG_1.jpg")
	if b, err := os.ReadFile(placed); err != nil || !bytes.Equal(b, old) {
		t.Fatalf("placed file: %v", err)
	}
	if len(check("/personal/MobileBackup")) != 1 {
		t.Fatal("placed file not found inside the backup folder")
	}
	// Again: already there, nothing new.
	if _, out := alice.upload("/personal/MobileBackup", "IMG_1.jpg", old, backup); out["status"] != "exists" || out["placed"] != nil {
		t.Fatalf("second time: %v", out)
	}
	if ents, _ := os.ReadDir(filepath.Dir(placed)); len(ents) != 1 {
		t.Fatalf("expected one file, got %d", len(ents))
	}
	// Deleting the original keeps the placed file.
	os.Remove(filepath.Join(e.root, "users/alice/Synology/2016/IMG_1.jpg"))
	if b, err := os.ReadFile(placed); err != nil || !bytes.Equal(b, old) {
		t.Fatal("placed file lost with the original")
	}

	// A copy in a readable shared folder is placed too.
	fam := photo("family")
	alice.upload("/shared/Family", "f.jpg", fam, nil)
	if _, out := alice.upload("/personal/MobileBackup", "f.jpg", fam, map[string]any{"dedupe": true}); out["placed"] == nil {
		t.Fatalf("shared copy not placed: %v", out)
	}

	// Reuse (sharing a phone photo to an album): any readable copy is the answer, the own one
	// first, and nothing is placed.
	reuse := map[string]any{"dedupe": true, "reuse": true, "relativePath": "New/f.jpg"}
	alice.upload("/shared/Family", "both.jpg", old, nil)
	if _, out := alice.upload("/personal/MobileBackup", "f.jpg", old, reuse); out["status"] != "exists" || out["placed"] != nil ||
		!strings.HasPrefix(out["media"].(map[string]any)["path"].(string), "/personal/") {
		t.Fatalf("reuse of an own copy: %v", out)
	}
	seen := photo("only shared")
	alice.upload("/shared/Family", "seen.jpg", seen, nil)
	if _, out := alice.upload("/personal/MobileBackup", "f.jpg", seen, reuse); out["status"] != "exists" || out["placed"] != nil ||
		out["media"].(map[string]any)["path"] != "/shared/Family/seen.jpg" {
		t.Fatalf("reuse of a shared copy: %v", out)
	}
	if ents, _ := os.ReadDir(filepath.Join(e.root, "users/alice/MobileBackup/New")); len(ents) != 0 {
		t.Fatalf("reuse placed %d files", len(ents))
	}
	if _, out := alice.upload("/personal/MobileBackup", "new.jpg", photo("never seen"), map[string]any{"dedupe": true, "reuse": true}); out["status"] != "done" {
		t.Fatalf("reuse without a copy must upload: %v", out)
	}
	// Bob does not learn about files he cannot read.
	secret := photo("private to alice")
	alice.upload("/personal", "secret.jpg", secret, nil)
	if _, out := e.login("bob").upload("/personal", "s.jpg", secret, map[string]any{"dedupe": true, "reuse": true}); out["status"] != "done" {
		t.Fatalf("reuse of a foreign private file: %v", out)
	}

	// The timeline shows identical files once.
	month := time.Now().Format("2006-01")
	_, tl := alice.json("GET", "/timeline?month="+month, nil)
	n := 0
	for _, m := range tl["media"].([]any) {
		if m.(map[string]any)["name"] == "f.jpg" {
			n++
		}
	}
	if n != 1 {
		t.Fatalf("f.jpg shown %d times in the timeline", n)
	}

	// Switched off: nothing is placed; a copy only in a shared folder does not count, one in the
	// personal space still does.
	if code, _ := alice.json("PUT", "/admin/dedupe", map[string]any{"mode": "off"}); code != 200 {
		t.Fatal("settings")
	}
	other := photo("shared only")
	alice.upload("/shared/Family", "o.jpg", other, nil)
	if _, out := alice.upload("/personal/MobileBackup", "o.jpg", other, map[string]any{"dedupe": true}); out["status"] != "done" {
		t.Fatalf("shared-only copy with placing off must be uploaded: %v", out)
	}
	mine := photo("mine")
	alice.upload("/personal", "mine.jpg", mine, nil)
	if _, out := alice.upload("/personal/MobileBackup", "mine.jpg", mine, map[string]any{"dedupe": true}); out["status"] != "exists" || out["placed"] != nil {
		t.Fatalf("personal copy with placing off: %v", out)
	}
	if code, out := alice.json("PUT", "/admin/dedupe", map[string]any{"mode": "sometimes"}); code != 400 {
		t.Fatalf("bad mode: %d %v", code, out)
	}
	bob := e.login("bob")
	if code, _ := bob.json("GET", "/admin/dedupe", nil); code != 403 {
		t.Fatal("admin only")
	}
}

func TestAdminDedupeScanAndMerge(t *testing.T) {
	e := newEnv(t)
	alice := e.login("alice")
	same := photo("twice")
	alice.upload("/personal", "d1.jpg", same, nil)
	alice.upload("/personal", "d2.jpg", same, nil) // a second copy, not deduplicated
	alice.upload("/shared/Family", "d3.jpg", same, nil)
	run := func(kind string) map[string]any {
		t.Helper()
		if code, out := alice.json("POST", "/admin/dedupe/run?kind="+kind, nil); code != 202 {
			t.Fatalf("start %s: %d %v", kind, code, out)
		}
		for i := 0; i < 200; i++ {
			_, st := alice.json("GET", "/admin/dedupe", nil)
			job := st["job"].(map[string]any)
			if job["running"] == false {
				return job
			}
			time.Sleep(20 * time.Millisecond)
		}
		t.Fatal("job did not finish")
		return nil
	}
	job := run("scan")
	if job["groups"].(float64) != 1 || job["files"].(float64) != 2 || job["bytes"].(float64) != float64(2*len(same)) {
		t.Fatalf("scan: %v", job)
	}
	job = run("merge")
	caps := dedupe.Probe(filepath.Join(e.root, ".photorack"))
	a, b := filepath.Join(e.root, "users/alice/d1.jpg"), filepath.Join(e.root, "users/alice/d2.jpg")
	if caps.Dedupe {
		// Uploads already share their blocks right after they finish (mergeUploads).
		if job["merged"].(float64)+job["already"].(float64) != 2 || job["skipped"].(float64) != 0 {
			t.Fatalf("merge on %s: %v", caps.FS, job)
		}
	} else {
		// Hard link within the personal space; the shared copy is another space: left alone.
		if job["merged"].(float64) != 1 || job["hardlinks"].(float64) != 1 || job["skipped"].(float64) != 1 || !dedupe.SameFile(a, b) {
			t.Fatalf("merge on %s: %v", caps.FS, job)
		}
	}
	if got, _ := os.ReadFile(b); !bytes.Equal(got, same) {
		t.Fatal("content changed")
	}
	if job = run("merge"); job["merged"].(float64) != 0 {
		t.Fatalf("second merge changed something: %v", job)
	}
}

func TestBackupReports(t *testing.T) {
	e := newEnv(t)
	alice, bob := e.login("alice"), e.login("bob")
	rep := map[string]any{"device": "Pixel 8", "folder": "/personal/MobileBackup", "appVersion": "1.5.0", "status": "finished",
		"onDevice": 5000, "backedUp": 4990, "uploaded": 120, "already": 4870, "placed": 4800, "failed": 2,
		"errors": []map[string]any{{"name": "IMG_9.heic", "error": "original file unavailable"}}, "startedAt": "2026-12-15T10:00:00Z", "finishedAt": "2026-12-15T10:30:00Z"}
	if code, _ := bob.do("POST", "/backup/report", rep, nil); code != 204 {
		t.Fatalf("report: %d", code)
	}
	rep["uploaded"] = 3 // the next run replaces the last one
	if code, _ := bob.do("POST", "/backup/report", rep, nil); code != 204 {
		t.Fatal("second report")
	}
	if code, _ := bob.do("POST", "/backup/report", map[string]any{"device": "x", "status": "maybe"}, nil); code != 400 {
		t.Fatal("bad status accepted")
	}
	if code, _ := bob.json("GET", "/admin/backups", nil); code != 403 {
		t.Fatal("admin only")
	}
	_, out := alice.json("GET", "/admin/backups", nil)
	devs := out["devices"].([]any)
	if len(devs) != 1 {
		t.Fatalf("devices: %v", out)
	}
	d := devs[0].(map[string]any)
	if d["username"] != "bob" || d["uploaded"].(float64) != 3 || d["already"].(float64) != 4870 || len(d["errors"].([]any)) != 1 || d["finishedAt"] != "2026-12-15T10:30:00Z" {
		t.Fatalf("device row: %v", d)
	}
}

func TestBackupFolderIsCreated(t *testing.T) {
	e := newEnv(t)
	alice := e.login("alice")
	if code, out := alice.json("PUT", "/me/settings", map[string]any{"backupFolder": "Phones/MobileBackup"}); code != 200 || out["backupFolder"] != "Phones/MobileBackup" {
		t.Fatalf("save: %d %v", code, out)
	}
	if fi, err := os.Stat(filepath.Join(e.root, "users/alice/Phones/MobileBackup")); err != nil || !fi.IsDir() {
		t.Fatalf("folder not created: %v", err)
	}
	// Saving it again (folder exists) is fine; a file in the way is not.
	if code, _ := alice.json("PUT", "/me/settings", map[string]any{"backupFolder": "Phones/MobileBackup"}); code != 200 {
		t.Fatalf("save again: %d", code)
	}
	os.WriteFile(filepath.Join(e.root, "users/alice/note.txt"), []byte("x"), 0o644)
	if code, _ := alice.json("PUT", "/me/settings", map[string]any{"backupFolder": "note.txt/Backup"}); code != 409 {
		t.Fatalf("file in the way: %d", code)
	}
	if code, _ := alice.json("PUT", "/me/settings", map[string]any{"backupFolder": "../bob"}); code != 400 {
		t.Fatalf("escape: %d", code)
	}
}
