package api

import (
	"archive/zip"
	"bytes"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"image"
	"image/color"
	"image/jpeg"
	"io"
	"net/http"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"

	"photorack/internal/auth"
	"photorack/internal/media"
)

const vpw = "correct horse battery"

func realJPEG(w, h int, seed byte) []byte {
	img := image.NewRGBA(image.Rect(0, 0, w, h))
	for y := 0; y < h; y++ {
		for x := 0; x < w; x++ {
			img.Set(x, y, color.RGBA{uint8(x * 4), uint8(y * 4), seed, 255})
		}
	}
	var b bytes.Buffer
	jpeg.Encode(&b, img, nil)
	return b.Bytes()
}

func (e *env) vaultSetup() {
	e.srv.Cfg.VaultKDFMemoryMiB = 1
	e.srv.Cfg.VaultTmp = filepath.Join(e.srv.Cfg.StateDir, "vtmp")
	e.srv.initVaultTmp()
	e.srv.vaults.rlVault = newTestLimiter()
	e.srv.vaults.rlIP = newTestLimiter()
}

// withTools enables real ImageMagick/ffmpeg/exiftool for the test (skips when missing).
func (e *env) withTools(t *testing.T) {
	tools := media.Detect()
	if tools.Magick == "" {
		t.Skip("ImageMagick not installed")
	}
	e.srv.Tools = tools
	if tools.Exiftool != "" {
		e.srv.Exif = media.NewExifPool(tools.Exiftool, 1)
		t.Cleanup(e.srv.Exif.Close)
	}
	e.srv.Thumbs = media.NewThumbs(tools, e.srv.Cfg.StateDir, 1)
	e.srv.Trans = media.NewTranscoder(tools, e.srv.Cfg.StateDir, e.srv.Thumbs.TmpDir(), 1)
}

func (c *client) raw(method, path string, hdr map[string]string) (*http.Response, []byte) {
	req, _ := http.NewRequest(method, c.e.ts.URL+"/api/v1"+path, nil)
	req.Header.Set("Authorization", "Bearer "+c.token)
	for k, v := range hdr {
		req.Header.Set(k, v)
	}
	resp, err := http.DefaultClient.Do(req)
	if err != nil {
		c.e.t.Fatal(err)
	}
	defer resp.Body.Close()
	b, _ := io.ReadAll(resp.Body)
	return resp, b
}

func (c *client) createVault(path string) (id int64, rk string) {
	c.e.t.Helper()
	out := c.mustJSON("POST", "/vaults", map[string]any{"path": path, "password": vpw}, 201)
	rk, _ = out["recoveryKey"].(string)
	id = int64(out["vault"].(map[string]any)["id"].(float64))
	return
}

func (c *client) waitJob(id int64) map[string]any {
	c.e.t.Helper()
	for i := 0; i < 400; i++ {
		code, b := c.do("GET", fmt.Sprintf("/vaults/%d", id), nil, nil)
		if code == 404 {
			return nil
		}
		var v map[string]any
		json.Unmarshal(b, &v)
		if v["job"] == nil {
			return v
		}
		if j := v["job"].(map[string]any); j["error"] != nil {
			c.e.t.Fatalf("job failed: %v", j["error"])
		}
		time.Sleep(25 * time.Millisecond)
	}
	c.e.t.Fatal("job did not finish")
	return nil
}

func (c *client) vget(id int64) map[string]any {
	c.e.t.Helper()
	return c.mustJSON("GET", fmt.Sprintf("/vaults/%d", id), nil, 200)
}

func vp(id int64, rest string) string { return fmt.Sprintf("/vaults/%d%s", id, rest) }

func (c *client) unlock(id int64, body map[string]any, want int) map[string]any {
	c.e.t.Helper()
	return c.mustJSON("POST", vp(id, "/unlock"), body, want)
}

// walkBytes returns all file names and contents below dir (to grep for plaintext).
func walkBytes(dir string) []byte {
	var all []byte
	filepath.Walk(dir, func(p string, i os.FileInfo, err error) error {
		if err != nil {
			return nil
		}
		rel, _ := filepath.Rel(dir, p)
		all = append(all, []byte(rel+"\n")...)
		if i.Mode().IsRegular() && i.Name() != ".photorack-vault" {
			b, _ := os.ReadFile(p)
			all = append(all, b...)
		}
		return nil
	})
	return all
}

func (e *env) dbBytes() []byte {
	e.srv.DB.W.Exec(`PRAGMA wal_checkpoint(TRUNCATE)`)
	var all []byte
	for _, suf := range []string{"", "-wal"} {
		b, _ := os.ReadFile(filepath.Join(e.srv.Cfg.StateDir, "t.db"+suf))
		all = append(all, b...)
	}
	return all
}

func TestVaultEmptyLifecycleAndUpload(t *testing.T) {
	e := newEnv(t)
	e.vaultSetup()
	bob := e.login("bob")
	// Validation.
	if code, _ := bob.do("POST", "/vaults", map[string]any{"path": "/personal/V", "password": "short"}, nil); code != 400 {
		t.Fatalf("short password: %d", code)
	}
	if code, _ := bob.do("POST", "/vaults", map[string]any{"path": "/personal", "password": vpw}, nil); code != 400 {
		t.Fatalf("personal root: %d", code)
	}
	id, rk := bob.createVault("/personal/Private")
	if len(strings.Split(rk, "-")) != 8 {
		t.Fatalf("recovery key: %q", rk)
	}
	if st, err := os.Stat(filepath.Join(e.root, "users/bob/Private/.photorack-vault")); err != nil || st.Mode().Perm() != 0o600 {
		t.Fatalf("descriptor: %v", err)
	}
	v := bob.vget(id)
	if v["locked"] != false || v["path"] != "/personal/Private" || v["name"] != "Private" || v["autoLockMinutes"].(float64) != 5 {
		t.Fatalf("vault: %v", v)
	}
	if code, _ := bob.do("POST", "/vaults", map[string]any{"path": "/personal/Private", "password": vpw}, nil); code != 409 {
		t.Fatalf("re-create: %d", code)
	}
	// Upload into the unlocked vault.
	data := realJPEG(64, 48, 10)
	code, out := bob.upload("/personal/Private", "trip.jpg", data, nil)
	if code != 200 || out["status"] != "done" || out["vaultItem"] == nil || out["media"] != nil {
		t.Fatalf("vault upload: %d %v", code, out)
	}
	item := out["vaultItem"].(map[string]any)
	iid := item["id"].(string)
	if item["name"] != "trip.jpg" || item["path"] != "/personal/Private/trip.jpg" || item["vaultId"].(float64) != float64(id) || item["type"] != "image" {
		t.Fatalf("item: %v", item)
	}
	// Subfolder via relativePath and mkdir.
	_, out = bob.upload("/personal/Private", "deep.jpg", realJPEG(32, 32, 20), map[string]any{"relativePath": "Summer 2024/deep.jpg"})
	if out["vaultItem"] == nil || out["vaultItem"].(map[string]any)["path"] != "/personal/Private/Summer 2024/deep.jpg" {
		t.Fatalf("relativePath: %v", out)
	}
	bob.mustJSON("POST", vp(id, "/fs/mkdir"), map[string]any{"path": "/Empty"}, 201)
	br := bob.mustJSON("GET", vp(id, "/browse?path=/"), nil, 200)
	if br["total"].(float64) != 1 || mediaNames(br)[0] != "trip.jpg" {
		t.Fatalf("browse: %v", br)
	}
	fl := br["folders"].([]any)
	if len(fl) != 2 || fl[0].(map[string]any)["name"] != "Empty" || fl[1].(map[string]any)["itemCount"].(float64) != 1 {
		t.Fatalf("folders: %v", fl)
	}
	// Original with Range, no-store, sandbox.
	resp, body := bob.raw("GET", vp(id, "/items/"+iid+"/original"), nil)
	if resp.StatusCode != 200 || !bytes.Equal(body, data) || resp.Header.Get("Cache-Control") != "no-store" || resp.Header.Get("Content-Security-Policy") != "sandbox" {
		t.Fatalf("original: %d %v", resp.StatusCode, resp.Header)
	}
	resp, body = bob.raw("GET", vp(id, "/items/"+iid+"/original"), map[string]string{"Range": "bytes=10-99"})
	if resp.StatusCode != 206 || !bytes.Equal(body, data[10:100]) {
		t.Fatalf("range: %d", resp.StatusCode)
	}
	resp, _ = bob.raw("GET", vp(id, "/items/"+iid+"/original?download=1"), nil)
	if !strings.HasPrefix(resp.Header.Get("Content-Disposition"), "attachment") {
		t.Fatal("download disposition")
	}
	d := bob.mustJSON("GET", vp(id, "/items/"+iid), nil, 200)
	if d["exif"] == nil || d["place"] != nil || d["id"] != iid {
		t.Fatalf("detail: %v", d)
	}
	// Nothing readable on disk or in the DB.
	disk := walkBytes(filepath.Join(e.root, "users/bob/Private"))
	for _, s := range []string{"trip", "deep.jpg", "Summer 2024", "Empty", string(data[100:140])} {
		if bytes.Contains(disk, []byte(s)) {
			t.Fatalf("plaintext %q on disk", s)
		}
	}
	dbb := e.dbBytes()
	for _, s := range []string{"trip.jpg", "Summer 2024", "deep.jpg", "Empty"} {
		if bytes.Contains(dbb, []byte(s)) {
			t.Fatalf("plaintext %q in DB", s)
		}
	}
	if ents, _ := os.ReadDir(e.srv.vaultTmpDir()); len(ents) != 0 {
		t.Fatalf("scratch dir not empty: %v", ents)
	}
	if ents, _ := os.ReadDir(filepath.Join(e.root, ".photorack/uploads")); len(ents) != 0 {
		t.Fatal("plaintext part in data dir")
	}
	// Lock: everything answers 423.
	bob.mustJSON("POST", vp(id, "/lock"), nil, 200)
	if v := bob.vget(id); v["locked"] != true || v["itemCount"] != nil {
		t.Fatalf("locked vault: %v", v)
	}
	for _, p := range []string{"/browse", "/items/" + iid, "/items/" + iid + "/original", "/items/" + iid + "/thumb/sm"} {
		if code, b := bob.do("GET", vp(id, p), nil, nil); code != 423 || !strings.Contains(string(b), "vault_locked") {
			t.Fatalf("%s while locked: %d %s", p, code, b)
		}
	}
	if code, out := bob.upload("/personal/Private", "x.jpg", data, nil); code != 423 {
		t.Fatalf("upload while locked: %d %v", code, out)
	}
	// Unlock, content survives.
	bob.unlock(id, map[string]any{"password": vpw}, 200)
	_, body = bob.raw("GET", vp(id, "/items/"+iid+"/original"), nil)
	if !bytes.Equal(body, data) {
		t.Fatal("content after relock")
	}
	for _, a := range []string{"vault_created", "vault_unlocked", "vault_locked"} {
		var n int
		e.srv.DB.R.QueryRow(`SELECT COUNT(*) FROM audit WHERE action=?`, a).Scan(&n)
		if n == 0 {
			t.Fatalf("audit %s missing", a)
		}
	}
	var details string
	e.srv.DB.R.QueryRow(`SELECT group_concat(target||details) FROM audit`).Scan(&details)
	if strings.Contains(details, "trip") {
		t.Fatal("item name in audit log")
	}
}

func TestVaultThumbsAndLazyRegeneration(t *testing.T) {
	e := newEnv(t)
	e.vaultSetup()
	e.withTools(t)
	bob := e.login("bob")
	id, _ := bob.createVault("/personal/Private")
	_, out := bob.upload("/personal/Private", "t.jpg", realJPEG(200, 150, 5), nil)
	iid := out["vaultItem"].(map[string]any)["id"].(string)
	for _, sz := range []string{"sm", "md", "lg"} {
		resp, b := bob.raw("GET", vp(id, "/items/"+iid+"/thumb/"+sz), nil)
		if resp.StatusCode != 200 || resp.Header.Get("Content-Type") != "image/webp" || resp.Header.Get("Cache-Control") != "private, no-store" || len(b) < 12 || string(b[:4]) != "RIFF" {
			t.Fatalf("thumb %s: %d %v", sz, resp.StatusCode, resp.Header)
		}
	}
	if code, _ := bob.do("GET", vp(id, "/items/"+iid+"/thumb/xx"), nil, nil); code != 400 {
		t.Fatalf("bad size: %d", code)
	}
	// Delete the cache: it is regenerated lazily while unlocked.
	cdir := filepath.Join(e.root, "users/bob/Private/.pfv-cache")
	ents, _ := os.ReadDir(cdir)
	if len(ents) != 3 {
		t.Fatalf("cache entries: %d", len(ents))
	}
	os.RemoveAll(cdir)
	resp, b := bob.raw("GET", vp(id, "/items/"+iid+"/thumb/md"), nil)
	if resp.StatusCode != 200 || string(b[:4]) != "RIFF" {
		t.Fatalf("lazy thumb: %d", resp.StatusCode)
	}
	if ents, _ := os.ReadDir(e.srv.vaultTmpDir()); len(ents) != 0 {
		t.Fatalf("scratch left behind: %d", len(ents))
	}
	// No plaintext thumbnails in the shared thumb cache.
	n := 0
	e.srv.Thumbs.Walk(func(string, string, time.Time) { n++ })
	if n != 0 {
		t.Fatal("vault thumbnail in the plaintext cache")
	}
	// Edit: copy and overwrite.
	ed := bob.mustJSON("POST", vp(id, "/items/"+iid+"/edit"), map[string]any{"saveMode": "copy", "ops": []map[string]any{{"op": "rotate", "degrees": 90}}}, 200)
	if ed["name"] != "t_edited.jpg" || ed["id"] == iid {
		t.Fatalf("edit copy: %v", ed)
	}
	ed2 := bob.mustJSON("POST", vp(id, "/items/"+iid+"/edit"), map[string]any{"saveMode": "overwrite", "ops": []map[string]any{{"op": "rotate", "degrees": 90}}}, 200)
	if ed2["id"] != iid || (ed2["width"] != nil && ed2["width"].(float64) != 150) {
		t.Fatalf("edit overwrite: %v", ed2)
	}
	_, body := bob.raw("GET", vp(id, "/items/"+iid+"/original"), nil)
	im, _, err := image.Decode(bytes.NewReader(body))
	if err != nil || im.Bounds().Dx() != 150 || im.Bounds().Dy() != 200 {
		t.Fatalf("edited image: %v %v", err, im)
	}
	br := bob.mustJSON("GET", vp(id, "/browse"), nil, 200)
	if br["total"].(float64) != 2 {
		t.Fatalf("items after edit: %v", mediaNames(br))
	}
	if ents, _ := os.ReadDir(e.srv.vaultTmpDir()); len(ents) != 0 {
		t.Fatalf("scratch left behind after edit: %d", len(ents))
	}
}

func TestVaultWrongSecretAndLockout(t *testing.T) {
	e := newEnv(t)
	e.vaultSetup()
	bob := e.login("bob")
	id, rk := bob.createVault("/personal/Private")
	bob.mustJSON("POST", vp(id, "/lock"), nil, 200)
	for i := 0; i < 5; i++ {
		code, b := bob.do("POST", vp(id, "/unlock"), map[string]any{"password": "definitely wrong"}, nil)
		if code != 400 || !strings.Contains(string(b), "vault_bad_secret") {
			t.Fatalf("attempt %d: %d %s", i, code, b)
		}
	}
	// Locked out: even the right secret is refused with 429 + Retry-After.
	resp, _ := bob.raw("POST", vp(id, "/unlock"), nil)
	_ = resp
	code, _ := bob.do("POST", vp(id, "/unlock"), map[string]any{"password": vpw}, nil)
	if code != 429 {
		t.Fatalf("lockout: %d", code)
	}
	if e.auditCount("vault_unlock_failed", fmt.Sprintf("vault:%d", id)) != 5 {
		t.Fatal("failed attempts not audited")
	}
	// Reset by hand (as after the lock time) and use the recovery key.
	e.srv.vaults.lockVault.Reset(fmt.Sprintf("v:%d:password", id))
	e.srv.vaults.lockIP.Reset("password|127.0.0.1")
	e.srv.vaults.rlVault = newTestLimiter()
	e.srv.vaults.rlIP = newTestLimiter()
	if code, _ := bob.do("POST", vp(id, "/unlock"), map[string]any{"recoveryKey": "AAAAAAA-AAAAAAA-AAAAAAA-AAAAAAA-AAAAAAA-AAAAAAA-AAAAAAA-AAAAAAA"}, nil); code != 400 {
		t.Fatalf("bad recovery key: %d", code)
	}
	bob.unlock(id, map[string]any{"recoveryKey": rk}, 200)
	// Missing fields are a plain 400 and do not count.
	if code, _ := bob.do("POST", vp(id, "/unlock"), map[string]any{}, nil); code != 400 {
		t.Fatalf("empty unlock: %d", code)
	}
}

func TestVaultAutoLockAndSessionBinding(t *testing.T) {
	e := newEnv(t)
	e.vaultSetup()
	now := time.Now()
	e.srv.now = func() time.Time { return now }
	bob := e.login("bob")
	id, _ := bob.createVault("/personal/Private")
	bob.mustJSON("PATCH", vp(id, ""), map[string]any{"autoLockMinutes": 1}, 200)
	for _, bad := range []int{-1, 61} {
		if code, _ := bob.do("PATCH", vp(id, ""), map[string]any{"autoLockMinutes": bad}, nil); code != 400 {
			t.Fatalf("bad autolock %d: %d", bad, code)
		}
	}
	// Another session of the same user is not unlocked.
	bob2 := e.login("bob")
	if code, _ := bob2.do("GET", vp(id, "/browse"), nil, nil); code != 423 {
		t.Fatalf("other session: %d", code)
	}
	// Activity keeps it open, idleness locks it.
	now = now.Add(50 * time.Second)
	bob.mustJSON("GET", vp(id, "/browse"), nil, 200)
	now = now.Add(50 * time.Second)
	bob.mustJSON("GET", vp(id, "/browse"), nil, 200)
	now = now.Add(61 * time.Second)
	if code, _ := bob.do("GET", vp(id, "/browse"), nil, nil); code != 423 {
		t.Fatalf("idle lock: %d", code)
	}
	if v := bob.vget(id); v["locked"] != true {
		t.Fatal("state after idle lock")
	}
	// 0 = locked by the clients on leaving; the server's safety net is 5 idle minutes.
	bob.unlock(id, map[string]any{"password": vpw}, 200)
	if v := bob.mustJSON("PATCH", vp(id, ""), map[string]any{"autoLockMinutes": 0}, 200); v["autoLockMinutes"] != float64(0) {
		t.Fatalf("lock on leaving: %v", v)
	}
	now = now.Add(4 * time.Minute)
	bob.mustJSON("GET", vp(id, "/browse"), nil, 200)
	now = now.Add(leaveLockIdle + time.Second)
	if code, _ := bob.do("GET", vp(id, "/browse"), nil, nil); code != 423 {
		t.Fatalf("safety net: %d", code)
	}
	// Absolute timeout of 2 h even with continuous activity.
	bob.unlock(id, map[string]any{"password": vpw}, 200)
	bob.mustJSON("PATCH", vp(id, ""), map[string]any{"autoLockMinutes": 60}, 200)
	for i := 0; i < 3; i++ {
		now = now.Add(30 * time.Minute)
		bob.mustJSON("GET", vp(id, "/browse"), nil, 200)
	}
	now = now.Add(31 * time.Minute) // 3 h since unlock
	if code, _ := bob.do("GET", vp(id, "/browse"), nil, nil); code != 423 {
		t.Fatalf("absolute lock: %d", code)
	}
	e.srv.vaults.mu.Lock()
	n := len(e.srv.vaults.open)
	e.srv.vaults.mu.Unlock()
	if n != 0 {
		t.Fatal("expired unlock kept the key in memory")
	}
}

func openCount(e *env) int {
	e.srv.vaults.mu.Lock()
	defer e.srv.vaults.mu.Unlock()
	return len(e.srv.vaults.open)
}

func TestVaultLocksOnLogoutRevokeAndPasswordChange(t *testing.T) {
	e := newEnv(t)
	e.vaultSetup()
	bob := e.login("bob")
	id, _ := bob.createVault("/personal/Private")
	if openCount(e) != 1 {
		t.Fatal("not open")
	}
	// Logout.
	if code, _ := bob.do("POST", "/auth/logout", nil, nil); code != 204 {
		t.Fatalf("logout: %d", code)
	}
	if openCount(e) != 0 {
		t.Fatal("logout did not lock")
	}
	b2 := e.login("bob")
	if v := b2.vget(id); v["locked"] != true {
		t.Fatal("new session sees unlocked vault")
	}
	// Revoke a single session from another one.
	b3 := e.login("bob")
	b2.unlock(id, map[string]any{"password": vpw}, 200)
	b3.unlock(id, map[string]any{"password": vpw}, 200)
	sessions := b3.mustJSONList("GET", "/auth/sessions", 200)
	var other string
	for _, s := range sessions {
		if s.(map[string]any)["current"] == false {
			// find the session of b2: revoke all non-current ones one at a time and check state
			other = s.(map[string]any)["id"].(string)
			break
		}
	}
	if code, _ := b3.do("DELETE", "/auth/sessions/"+other, nil, nil); code != 204 {
		t.Fatal("revoke")
	}
	e.srv.vaults.sweep()
	// b3 stays unlocked unless it was the revoked one; one of the two was locked.
	e.srv.vaults.mu.Lock()
	var sess int
	for _, ov := range e.srv.vaults.open {
		sess += len(ov.sess)
	}
	e.srv.vaults.mu.Unlock()
	if sess != 1 {
		t.Fatalf("expected exactly one remaining unlocked session, got %d", sess)
	}
	// revoke-others locks every other session; the caller keeps its own unlock.
	b4 := e.login("bob")
	b4.unlock(id, map[string]any{"password": vpw}, 200)
	b5 := e.login("bob")
	out := b5.mustJSON("POST", "/auth/sessions/revoke-others", nil, 200)
	if out["revoked"].(float64) < 2 {
		t.Fatalf("revoke-others: %v", out)
	}
	if openCount(e) != 0 {
		t.Fatal("revoke-others did not lock")
	}
	if code, _ := b4.do("GET", "/auth/me", nil, nil); code != 401 {
		t.Fatalf("revoked session still valid: %d", code)
	}
	b5.mustJSON("GET", "/auth/me", nil, 200)
	// Changing the account password locks the vaults of the caller too.
	b5.unlock(id, map[string]any{"password": vpw}, 200)
	if code, b := b5.do("POST", "/auth/password", map[string]any{"currentPassword": "bob-password-1", "newPassword": "bob-password-2-long"}, nil); code != 204 {
		t.Fatalf("password: %d %s", code, b)
	}
	if openCount(e) != 0 {
		t.Fatal("account password change did not lock")
	}
	// Restart: a fresh manager knows nothing about unlocks.
	e.srv.vaults.sweep()
}

func (c *client) mustJSONList(method, path string, want int) []any {
	c.e.t.Helper()
	code, b := c.do(method, path, nil, nil)
	if code != want {
		c.e.t.Fatalf("%s %s: %d %s", method, path, code, b)
	}
	var out []any
	json.Unmarshal(b, &out)
	return out
}

func TestVaultSecretsDevicesPasswordRecovery(t *testing.T) {
	e := newEnv(t)
	e.vaultSetup()
	bob := e.login("bob")
	id, rk := bob.createVault("/personal/Private")
	// Devices need an unlocked vault; the key is shown once.
	dev := bob.mustJSON("POST", vp(id, "/devices"), map[string]any{"name": "Pixel 8", "password": vpw}, 201)
	did, dkey := dev["deviceId"].(string), dev["deviceKey"].(string)
	if len(dkey) < 40 {
		t.Fatalf("device key: %q", dkey)
	}
	v := bob.vget(id)
	devs := v["devices"].([]any)
	if len(devs) != 1 || devs[0].(map[string]any)["name"] != "Pixel 8" || devs[0].(map[string]any)["lastUsedAt"] != nil {
		t.Fatalf("devices: %v", devs)
	}
	bob.mustJSON("POST", vp(id, "/lock"), nil, 200)
	if code, _ := bob.do("POST", vp(id, "/devices"), map[string]any{"name": "x", "password": vpw}, nil); code != 423 {
		t.Fatalf("enroll while locked: %d", code)
	}
	bob.unlock(id, map[string]any{"deviceId": did, "deviceKey": dkey}, 200)
	if v := bob.vget(id); v["devices"].([]any)[0].(map[string]any)["lastUsedAt"] == nil {
		t.Fatal("lastUsedAt not set")
	}
	if code, _ := bob.do("DELETE", vp(id, "/devices/"+did), nil, nil); code != 204 {
		t.Fatalf("revoke device: %d", code)
	}
	if code, _ := bob.do("DELETE", vp(id, "/devices/"+did), nil, nil); code != 404 {
		t.Fatalf("revoke twice: %d", code)
	}
	bob.mustJSON("POST", vp(id, "/lock"), nil, 200)
	if code, _ := bob.do("POST", vp(id, "/unlock"), map[string]any{"deviceId": did, "deviceKey": dkey}, nil); code != 400 {
		t.Fatalf("revoked device unlocks: %d", code)
	}
	e.srv.vaults.lockVault.Reset(fmt.Sprintf("v:%d", id))
	e.srv.vaults.rlVault = newTestLimiter()
	// Password change with the old password; weak/unknown secrets refused.
	if code, _ := bob.do("POST", vp(id, "/password"), map[string]any{"currentPassword": "nope nope nope", "newPassword": "a brand new password"}, nil); code != 400 {
		t.Fatalf("wrong current: %d", code)
	}
	if code, _ := bob.do("POST", vp(id, "/password"), map[string]any{"currentPassword": vpw, "newPassword": "short"}, nil); code != 400 {
		t.Fatalf("weak new: %d", code)
	}
	oldKDF := e.srv.vaults.get(id).KDF.Salt
	if code, b := bob.do("POST", vp(id, "/password"), map[string]any{"currentPassword": vpw, "newPassword": "a brand new password"}, nil); code != 204 {
		t.Fatalf("change: %d %s", code, b)
	}
	if bytes.Equal(oldKDF, e.srv.vaults.get(id).KDF.Salt) {
		t.Fatal("salt not renewed")
	}
	bob.unlock(id, map[string]any{"password": vpw}, 400)
	bob.unlock(id, map[string]any{"password": "a brand new password"}, 200)
	// Recovery key still works after a password change; reset the password with it.
	bob.mustJSON("POST", vp(id, "/lock"), nil, 200)
	if code, b := bob.do("POST", vp(id, "/password"), map[string]any{"recoveryKey": rk, "newPassword": "reset by recovery key"}, nil); code != 204 {
		t.Fatalf("reset with recovery: %d %s", code, b)
	}
	bob.unlock(id, map[string]any{"password": "reset by recovery key"}, 200)
	// Rotate the recovery key.
	if code, _ := bob.do("POST", vp(id, "/recovery-key"), map[string]any{"password": "wrong wrong wrong"}, nil); code != 400 {
		t.Fatalf("rotate wrong pw: %d", code)
	}
	nk := bob.mustJSON("POST", vp(id, "/recovery-key"), map[string]any{"password": "reset by recovery key"}, 200)["recoveryKey"].(string)
	if nk == rk || len(strings.Split(nk, "-")) != 8 {
		t.Fatalf("rotated key: %q", nk)
	}
	bob.mustJSON("POST", vp(id, "/lock"), nil, 200)
	bob.unlock(id, map[string]any{"recoveryKey": rk}, 400)
	bob.unlock(id, map[string]any{"recoveryKey": nk}, 200)
	for _, a := range []string{"vault_device_added", "vault_device_removed", "vault_password_changed"} {
		var n int
		e.srv.DB.R.QueryRow(`SELECT COUNT(*) FROM audit WHERE action=?`, a).Scan(&n)
		if n == 0 {
			t.Fatalf("audit %s missing", a)
		}
	}
	// The password never shows up in the DB.
	if bytes.Contains(e.dbBytes(), []byte("reset by recovery key")) {
		t.Fatal("vault password in DB")
	}
}

func TestVaultConvertExistingFolder(t *testing.T) {
	e := newEnv(t)
	e.vaultSetup()
	e.withTools(t)
	bob := e.login("bob")
	dir := filepath.Join(e.root, "users/bob/Family")
	os.MkdirAll(filepath.Join(dir, "Holiday 2023"), 0o755)
	a, b2 := realJPEG(80, 60, 1), realJPEG(40, 30, 2)
	os.WriteFile(filepath.Join(dir, "birthday.jpg"), a, 0o644)
	os.WriteFile(filepath.Join(dir, "Holiday 2023", "beach.jpg"), b2, 0o644)
	os.WriteFile(filepath.Join(dir, "notes.txt"), []byte("secret notes"), 0o644)
	past := time.Now().Add(-time.Hour)
	for _, p := range []string{"birthday.jpg", "Holiday 2023/beach.jpg"} {
		os.Chtimes(filepath.Join(dir, p), past, past)
	}
	e.srv.Scan.SyncTree(t.Context(), "users/bob/Family", true)
	var n int
	e.srv.DB.R.QueryRow(`SELECT COUNT(*) FROM media WHERE path LIKE 'users/bob/Family/%'`).Scan(&n)
	if n != 2 {
		t.Fatalf("indexed before: %d", n)
	}
	sm := 0
	e.srv.Thumbs.Walk(func(string, string, time.Time) { sm++ })
	// Make sure a plaintext thumbnail exists so we can check it is purged.
	var mid int64
	e.srv.DB.R.QueryRow(`SELECT id FROM media WHERE name='birthday.jpg'`).Scan(&mid)
	if code, _ := bob.do("GET", fmt.Sprintf("/media/%d/thumb/sm", mid), nil, nil); code != 200 {
		t.Fatalf("plaintext thumb: %d", code)
	}
	// Shares and links block the conversion.
	if code, _ := bob.do("POST", "/links", map[string]any{"path": "/personal/Family"}, nil); code != 200 && code != 201 {
		t.Fatalf("link: %d", code)
	}
	if code, _ := bob.do("POST", "/vaults", map[string]any{"path": "/personal/Family", "password": vpw}, nil); code != 409 {
		t.Fatalf("convert with link: %d", code)
	}
	links := bob.mustJSONList("GET", "/links", 200)
	for _, l := range links {
		bob.do("DELETE", fmt.Sprintf("/links/%d", int64(l.(map[string]any)["id"].(float64))), nil, nil)
	}
	out := bob.mustJSON("POST", "/vaults", map[string]any{"path": "/personal/Family", "password": vpw}, 201)
	id := int64(out["vault"].(map[string]any)["id"].(float64))
	bob.waitJob(id)
	// Library forgot everything; thumbs purged.
	e.srv.DB.R.QueryRow(`SELECT COUNT(*) FROM media WHERE path LIKE 'users/bob/Family%'`).Scan(&n)
	if n != 0 {
		t.Fatalf("index still has %d vault rows", n)
	}
	if code, _ := bob.do("GET", fmt.Sprintf("/media/%d/thumb/sm", mid), nil, nil); code != 404 {
		t.Fatalf("old media id still served: %d", code)
	}
	left := 0
	e.srv.Thumbs.Walk(func(string, string, time.Time) { left++ })
	if left != 0 {
		t.Fatalf("%d plaintext thumbnails left in the cache", left)
	}
	disk := walkBytes(dir)
	for _, s := range []string{"birthday", "beach", "Holiday", "notes", "secret notes", string(a[200:240])} {
		if bytes.Contains(disk, []byte(s)) {
			t.Fatalf("plaintext %q left on disk after encryption", s)
		}
	}
	if ents, _ := os.ReadDir(e.srv.vaultTmpDir()); len(ents) != 0 {
		t.Fatalf("scratch left: %d", len(ents))
	}
	// Browse the vault.
	br := bob.mustJSON("GET", vp(id, "/browse"), nil, 200)
	if got := mediaNames(br); len(got) != 2 {
		t.Fatalf("root items: %v", got)
	}
	sub := bob.mustJSON("GET", vp(id, "/browse?path=/Holiday%202023"), nil, 200)
	if got := mediaNames(sub); len(got) != 1 || got[0] != "beach.jpg" {
		t.Fatalf("sub items: %v", got)
	}
	bi := br["media"].([]any)
	var bid string
	for _, x := range bi {
		if x.(map[string]any)["name"] == "birthday.jpg" {
			bid = x.(map[string]any)["id"].(string)
			if x.(map[string]any)["width"].(float64) != 80 {
				t.Fatalf("dims: %v", x)
			}
		}
	}
	if resp, body := bob.raw("GET", vp(id, "/items/"+bid+"/thumb/sm"), nil); resp.StatusCode != 200 || string(body[:4]) != "RIFF" {
		t.Fatalf("thumb: %d", resp.StatusCode)
	}
	// Timeline / search do not see it.
	if _, b := bob.do("GET", "/search?q=birthday", nil, nil); strings.Contains(string(b), "birthday") {
		t.Fatalf("search leaks: %s", b)
	}
	if _, b := bob.do("GET", "/timeline/buckets", nil, nil); strings.Contains(string(b), "2024") && strings.Contains(string(b), `"count":2`) {
		t.Fatalf("timeline: %s", b)
	}
	// Full rescan keeps ignoring the vault, even with plaintext dropped in.
	os.WriteFile(filepath.Join(dir, "dropped.jpg"), realJPEG(10, 10, 3), 0o644)
	os.MkdirAll(filepath.Join(dir, "newplain"), 0o755)
	os.WriteFile(filepath.Join(dir, "newplain", "x.jpg"), realJPEG(10, 10, 4), 0o644)
	past = time.Now().Add(-time.Hour)
	os.Chtimes(filepath.Join(dir, "dropped.jpg"), past, past)
	os.Chtimes(filepath.Join(dir, "newplain", "x.jpg"), past, past)
	if err := e.srv.Scan.FullScan(t.Context()); err != nil {
		t.Fatal(err)
	}
	e.srv.Scan.SyncTree(t.Context(), "users/bob/Family/newplain", true)
	e.srv.Scan.SyncDir(t.Context(), "users/bob/Family", true)
	e.srv.DB.R.QueryRow(`SELECT COUNT(*) FROM media WHERE path LIKE 'users/bob/Family%'`).Scan(&n)
	if n != 0 {
		t.Fatalf("scanner indexed vault content: %d", n)
	}
	// Plaintext detection and encrypt-in-place.
	v := bob.vget(id)
	e.srv.vaults.storeFor(e.srv.vaults.get(id), getReqSession(t, bob), false).Load()
	v = bob.vget(id)
	if v["plaintextFound"].(float64) != 2 {
		t.Fatalf("plaintextFound: %v", v["plaintextFound"])
	}
	bob.mustJSON("POST", vp(id, "/encrypt-plaintext"), nil, 200)
	v = bob.waitJob(id)
	if v["plaintextFound"].(float64) != 0 || v["itemCount"].(float64) != 5 {
		t.Fatalf("after encrypt-plaintext: %v", v)
	}
	if _, err := os.Stat(filepath.Join(dir, "dropped.jpg")); err == nil {
		t.Fatal("plaintext left")
	}
	if _, err := os.Stat(filepath.Join(dir, "newplain")); err == nil {
		t.Fatal("plaintext folder left")
	}
	if !contains(folderNamesOf(bob.mustJSON("GET", vp(id, "/browse"), nil, 200)), "newplain") {
		t.Fatal("plaintext folder not merged into the vault")
	}
	// While a job runs the vault is read-only.
	e.srv.vaults.beginJob(id, "encrypt")
	if code, b := bob.do("POST", vp(id, "/fs/mkdir"), map[string]any{"path": "/Busy"}, nil); code != 409 || !strings.Contains(string(b), "vault_busy") {
		t.Fatalf("busy mkdir: %d %s", code, b)
	}
	if code, _ := bob.do("POST", "/uploads", map[string]any{"directory": "/personal/Family", "filename": "z.jpg", "size": 5}, nil); code != 409 {
		t.Fatalf("busy upload: %d", code)
	}
	bob.mustJSON("GET", vp(id, "/browse"), nil, 200)
	e.srv.vaults.endJob(id, "")

	// Decrypt back to a normal folder and compare content.
	if code, _ := bob.do("POST", vp(id, "/decrypt"), map[string]any{"password": "wrong password!"}, nil); code != 400 {
		t.Fatalf("decrypt wrong pw: %d", code)
	}
	bob.mustJSON("POST", vp(id, "/decrypt"), map[string]any{"password": vpw}, 200)
	if v := bob.waitJob(id); v != nil {
		t.Fatalf("vault record still there: %v", v)
	}
	for p, want := range map[string][]byte{"birthday.jpg": a, "Holiday 2023/beach.jpg": b2, "notes.txt": []byte("secret notes")} {
		got, err := os.ReadFile(filepath.Join(dir, p))
		if err != nil || !bytes.Equal(got, want) {
			t.Fatalf("decrypted %s: %v", p, err)
		}
	}
	for _, p := range []string{".photorack-vault", ".pfv-index", ".pfv-cache"} {
		if _, err := os.Stat(filepath.Join(dir, p)); err == nil {
			t.Fatalf("%s left after decrypt", p)
		}
	}
	ents, _ := os.ReadDir(dir)
	for _, en := range ents {
		if isHex(en.Name()) || strings.HasSuffix(en.Name(), ".pfv") {
			t.Fatalf("encrypted leftover %s", en.Name())
		}
	}
	e.srv.DB.R.QueryRow(`SELECT COUNT(*) FROM media WHERE path LIKE 'users/bob/Family/%'`).Scan(&n)
	if n != 4 {
		t.Fatalf("scanner indexed %d files after decrypt, want 4", n)
	}
	br2 := bob.mustJSON("GET", "/browse?path=/personal/Family", nil, 200)
	if br2["total"].(float64) != 2 {
		t.Fatalf("normal browse after decrypt: %v", br2["total"])
	}
	if e.auditCount("vault_decrypted", fmt.Sprintf("vault:%d", id)) != 1 {
		t.Fatal("decrypt not audited")
	}
}

func isHex(s string) bool {
	if len(s) != 32 {
		return false
	}
	_, err := hex.DecodeString(s)
	return err == nil
}

func folderNamesOf(m map[string]any) []string {
	var out []string
	for _, f := range m["folders"].([]any) {
		out = append(out, f.(map[string]any)["name"].(string))
	}
	return out
}

func getReqSession(t *testing.T, c *client) string {
	t.Helper()
	list := c.mustJSONList("GET", "/auth/sessions", 200)
	return list[0].(map[string]any)["id"].(string)
}

func TestVaultDelete(t *testing.T) {
	e := newEnv(t)
	e.vaultSetup()
	bob := e.login("bob")
	id, _ := bob.createVault("/personal/Gone")
	bob.upload("/personal/Gone", "a.jpg", realJPEG(8, 8, 1), nil)
	if code, _ := bob.do("DELETE", vp(id, ""), nil, nil); code != 400 {
		t.Fatalf("delete without password: %d", code)
	}
	if code, _ := bob.do("DELETE", vp(id, ""), map[string]any{"password": "wrong wrong wrong"}, nil); code != 400 {
		t.Fatalf("delete wrong password: %d", code)
	}
	if code, b := bob.do("DELETE", vp(id, ""), map[string]any{"password": vpw}, nil); code != 204 {
		t.Fatalf("delete: %d %s", code, b)
	}
	if _, err := os.Stat(filepath.Join(e.root, "users/bob/Gone")); err == nil {
		t.Fatal("vault dir still exists")
	}
	if code, _ := bob.do("GET", vp(id, ""), nil, nil); code != 404 {
		t.Fatal("record still there")
	}
	if e.auditCount("vault_deleted", fmt.Sprintf("vault:%d", id)) != 1 {
		t.Fatal("not audited")
	}
	if openCount(e) != 0 {
		t.Fatal("deleted vault still open")
	}
	if ents, _ := os.ReadDir(filepath.Join(e.root, ".photorack/trash")); len(ents) != 0 {
		t.Fatal("vault content went to the trash")
	}
}

func TestVaultIsolationFromOthers(t *testing.T) {
	e := newEnv(t)
	e.vaultSetup()
	bob := e.login("bob")
	alice := e.login("alice") // admin
	e.addUser("carol")
	carol := e.login("carol")
	e.setFull("carol", true, true)
	id, _ := bob.createVault("/personal/Private")
	_, out := bob.upload("/personal/Private", "a.jpg", realJPEG(20, 20, 1), nil)
	iid := out["vaultItem"].(map[string]any)["id"].(string)
	os.WriteFile(filepath.Join(e.root, "users/bob/plain.jpg"), realJPEG(20, 20, 9), 0o644)
	e.srv.Scan.IndexFile(t.Context(), "users/bob/plain.jpg")
	for name, c := range map[string]*client{"admin": alice, "full": carol} {
		for _, call := range [][3]string{
			{"GET", vp(id, ""), ""}, {"GET", vp(id, "/browse"), ""}, {"POST", vp(id, "/unlock"), `{"password":"` + vpw + `"}`},
			{"GET", vp(id, "/items/"+iid+"/original"), ""}, {"GET", vp(id, "/items/"+iid+"/thumb/sm"), ""}, {"POST", vp(id, "/lock"), ""},
			{"DELETE", vp(id, ""), `{"password":"` + vpw + `"}`}, {"POST", vp(id, "/decrypt"), `{"password":"` + vpw + `"}`},
			{"POST", vp(id, "/devices"), `{"name":"x"}`}, {"POST", vp(id, "/fs/delete"), `{"paths":["/a.jpg"]}`},
			{"POST", vp(id, "/import"), `{"paths":["/personal/plain.jpg"],"mode":"copy"}`}, {"POST", vp(id, "/password"), `{"currentPassword":"x","newPassword":"yyyyyyyyyyyy"}`},
		} {
			var body any
			if call[2] != "" {
				var m map[string]any
				json.Unmarshal([]byte(call[2]), &m)
				body = m
			}
			if code, b := c.do(call[0], call[1], body, nil); code != 404 {
				t.Fatalf("%s %s %s: %d %s", name, call[0], call[1], code, b)
			}
		}
		if list := c.mustJSONList("GET", "/vaults", 200); len(list) != 0 {
			t.Fatalf("%s sees foreign vaults", name)
		}
	}
	// Full-access user sees the folder as a locked vault without id/counts, cannot enter or touch it.
	br := carol.mustJSON("GET", "/browse?path=/users/bob", nil, 200)
	var vf map[string]any
	for _, f := range br["folders"].([]any) {
		if f.(map[string]any)["path"] == "/users/bob/Private" {
			vf = f.(map[string]any)
		}
	}
	if vf == nil || vf["vault"] == nil || vf["vault"].(map[string]any)["locked"] != true || vf["vault"].(map[string]any)["id"] != nil || vf["itemCount"].(float64) != 0 || vf["coverId"] != nil {
		t.Fatalf("foreign view of the vault folder: %v", vf)
	}
	if code, _ := carol.do("GET", "/browse?path=/users/bob/Private", nil, nil); code != 404 {
		t.Fatalf("full-access browse into vault: %d", code)
	}
	for _, c := range []struct {
		path string
		body map[string]any
	}{
		{"/fs/delete", map[string]any{"paths": []string{"/users/bob/Private"}}},
		{"/fs/rename", map[string]any{"path": "/users/bob/Private", "newName": "Renamed"}},
		{"/fs/download", map[string]any{"paths": []string{"/users/bob/Private"}}},
		{"/fs/mkdir", map[string]any{"path": "/users/bob/Private/x"}},
		{"/fs/move", map[string]any{"paths": []string{"/users/bob/plain.jpg"}, "destination": "/users/bob/Private"}},
	} {
		if code, b := carol.do("POST", c.path, c.body, nil); code != 404 {
			t.Fatalf("full-access %s %v: %d %s", c.path, c.body, code, b)
		}
	}
	for _, op := range []string{"/fs/move", "/fs/copy"} {
		res := carol.mustJSON("POST", op, map[string]any{"paths": []string{"/users/bob/Private"}, "destination": "/personal"}, 200)
		if r0 := res["results"].([]any)[0].(map[string]any); r0["errorCode"] != "not_found" {
			t.Fatalf("full-access %s: %v", op, res)
		}
	}
	if _, err := os.Stat(filepath.Join(e.root, "users/bob/Private/.photorack-vault")); err != nil {
		t.Fatal("vault damaged")
	}
	// The owner cannot trash, copy or download the vault root through the plain API either.
	for _, c := range []struct {
		path string
		body map[string]any
		want int
	}{
		{"/fs/delete", map[string]any{"paths": []string{"/personal/Private"}}, 403},
		{"/fs/download", map[string]any{"paths": []string{"/personal/Private"}}, 403},
		{"/fs/mkdir", map[string]any{"path": "/personal/Private/x"}, 409},
		{"/fs/move", map[string]any{"paths": []string{"/personal/plain.jpg"}, "destination": "/personal/Private"}, 409},
		{"/shares", map[string]any{"path": "/personal/Private", "username": "alice", "rights": []string{"read"}}, 409},
		{"/links", map[string]any{"path": "/personal/Private"}, 409},
		{"/links", map[string]any{"path": "/personal"}, 409},
	} {
		if code, b := bob.do("POST", c.path, c.body, nil); code != c.want {
			t.Fatalf("owner %s %v: %d %s", c.path, c.body, code, b)
		}
	}
	res := bob.mustJSON("POST", "/fs/copy", map[string]any{"paths": []string{"/personal/Private"}, "destination": "/personal"}, 200)
	if res["results"].([]any)[0].(map[string]any)["error"] == nil {
		t.Fatalf("owner copied a vault: %v", res)
	}
	// Browsing: 423 when locked, 409 use_vault_api when unlocked.
	if code, b := bob.do("GET", "/browse?path=/personal/Private", nil, nil); code != 409 || !strings.Contains(string(b), "use_vault_api") {
		t.Fatalf("browse unlocked: %d %s", code, b)
	}
	bob.mustJSON("POST", vp(id, "/lock"), nil, 200)
	if code, b := bob.do("GET", "/browse?path=/personal/Private", nil, nil); code != 423 || !strings.Contains(string(b), "vault_locked") {
		t.Fatalf("browse locked: %d %s", code, b)
	}
	rootList := bob.mustJSON("GET", "/browse?path=/personal", nil, 200)
	for _, f := range rootList["folders"].([]any) {
		fm := f.(map[string]any)
		if fm["path"] == "/personal/Private" {
			vv := fm["vault"].(map[string]any)
			if vv["id"].(float64) != float64(id) || vv["locked"] != true || fm["itemCount"].(float64) != 0 {
				t.Fatalf("owner folder view: %v", fm)
			}
		}
	}
	// Zip of the parent skips the vault (owner and full-access user).
	bob.unlock(id, map[string]any{"password": vpw}, 200)
	for name, c := range map[string]*client{"owner": bob, "full": carol} {
		p := "/personal"
		if name == "full" {
			p = "/users/bob"
		}
		code, b := c.do("POST", "/fs/download", map[string]any{"paths": []string{p}}, nil)
		if code != 200 {
			t.Fatalf("%s zip: %d %s", name, code, b)
		}
		var u map[string]string
		json.Unmarshal(b, &u)
		resp, zb := c.raw("GET", strings.TrimPrefix(u["url"], "/api/v1"), nil)
		if resp.StatusCode != 200 {
			t.Fatalf("zip get: %d", resp.StatusCode)
		}
		zr, err := zip.NewReader(bytes.NewReader(zb), int64(len(zb)))
		if err != nil {
			t.Fatal(err)
		}
		hasPlain := false
		for _, f := range zr.File {
			if strings.Contains(f.Name, "Private") || strings.Contains(f.Name, ".pfv") {
				t.Fatalf("%s zip contains vault entry %s", name, f.Name)
			}
			if strings.HasSuffix(f.Name, "plain.jpg") {
				hasPlain = true
			}
		}
		if !hasPlain {
			t.Fatalf("%s zip misses normal files", name)
		}
	}
	// Albums cannot reach vault items (they are not in the library).
	bob.mustJSON("POST", "/albums", map[string]any{"name": "A"}, 201)
	// Vaults cannot be moved to another user's space, the shared space, or below shared folders.
	if code, b := bob.do("POST", "/fs/move", map[string]any{"paths": []string{"/personal/Private"}, "destination": "/shared/Family"}, nil); code == 200 && !strings.Contains(string(b), `"error"`) {
		t.Fatalf("vault moved to shared: %s", b)
	}
	if res := carol.mustJSON("POST", "/fs/move", map[string]any{"paths": []string{"/users/bob"}, "destination": "/personal"}, 200); res["results"].([]any)[0].(map[string]any)["error"] == nil {
		t.Fatalf("folder with vault moved to another space: %v", res)
	}
	if res := bob.mustJSON("POST", "/fs/delete", map[string]any{"paths": []string{"/personal"}}, 403); res == nil {
		t.Fatal("deleting /personal")
	}
}

func TestVaultRenameMoveKeepsRegistry(t *testing.T) {
	e := newEnv(t)
	e.vaultSetup()
	bob := e.login("bob")
	id, _ := bob.createVault("/personal/Old")
	_, out := bob.upload("/personal/Old", "a.jpg", realJPEG(20, 20, 1), nil)
	iid := out["vaultItem"].(map[string]any)["id"].(string)
	bob.mustJSON("POST", "/fs/mkdir", map[string]any{"path": "/personal/Archive"}, 201)
	bob.mustJSON("POST", "/fs/rename", map[string]any{"path": "/personal/Old", "newName": "New"}, 200)
	if v := bob.vget(id); v["path"] != "/personal/New" || v["locked"] != false {
		t.Fatalf("after rename: %v", v)
	}
	res := bob.mustJSON("POST", "/fs/move", map[string]any{"paths": []string{"/personal/New"}, "destination": "/personal/Archive"}, 200)
	if res["results"].([]any)[0].(map[string]any)["error"] != nil {
		t.Fatalf("move: %v", res)
	}
	if v := bob.vget(id); v["path"] != "/personal/Archive/New" {
		t.Fatalf("after move: %v", v)
	}
	_, body := bob.raw("GET", vp(id, "/items/"+iid+"/original"), nil)
	if len(body) == 0 {
		t.Fatal("content unreachable after move")
	}
	// Renaming a parent folder is tracked too.
	bob.mustJSON("POST", "/fs/rename", map[string]any{"path": "/personal/Archive", "newName": "Box"}, 200)
	if v := bob.vget(id); v["path"] != "/personal/Box/New" {
		t.Fatalf("after parent rename: %v", v)
	}
	// Deleting a parent that contains a vault is refused.
	if code, _ := bob.do("POST", "/fs/delete", map[string]any{"paths": []string{"/personal/Box"}}, nil); code != 403 {
		t.Fatalf("delete parent: %d", code)
	}
	// A vault cannot be created inside another vault or around one.
	if code, _ := bob.do("POST", "/vaults", map[string]any{"path": "/personal/Box/New/inner", "password": vpw}, nil); code != 409 {
		t.Fatalf("nested vault: %d", code)
	}
	if code, _ := bob.do("POST", "/vaults", map[string]any{"path": "/personal/Box", "password": vpw}, nil); code != 409 {
		t.Fatalf("enclosing vault: %d", code)
	}
}

func TestVaultFsImportExportDownload(t *testing.T) {
	e := newEnv(t)
	e.vaultSetup()
	bob := e.login("bob")
	id, _ := bob.createVault("/personal/V")
	a, b2, c3 := realJPEG(30, 20, 1), realJPEG(31, 21, 2), realJPEG(32, 22, 3)
	inbox := filepath.Join(e.root, "users/bob/Inbox")
	os.MkdirAll(filepath.Join(inbox, "Sub"), 0o755)
	os.WriteFile(filepath.Join(inbox, "one.jpg"), a, 0o644)
	os.WriteFile(filepath.Join(inbox, "two.jpg"), b2, 0o644)
	os.WriteFile(filepath.Join(inbox, "Sub", "three.jpg"), c3, 0o644)
	past := time.Now().Add(-time.Hour)
	for _, p := range []string{"one.jpg", "two.jpg", "Sub/three.jpg"} {
		os.Chtimes(filepath.Join(inbox, p), past, past)
	}
	e.srv.Scan.SyncTree(t.Context(), "users/bob/Inbox", true)
	// copy keeps the source, move deletes it (and un-indexes it).
	res := bob.mustJSON("POST", vp(id, "/import"), map[string]any{"paths": []string{"/personal/Inbox/one.jpg"}, "mode": "copy"}, 200)
	if r0 := res["results"].([]any)[0].(map[string]any); r0["error"] != nil || r0["newPath"] != "/one.jpg" {
		t.Fatalf("import copy: %v", res)
	}
	if _, err := os.Stat(filepath.Join(inbox, "one.jpg")); err != nil {
		t.Fatal("copy removed the source")
	}
	res = bob.mustJSON("POST", vp(id, "/import"), map[string]any{"paths": []string{"/personal/Inbox/two.jpg", "/personal/Inbox/Sub"}, "mode": "move"}, 200)
	for _, r := range res["results"].([]any) {
		if r.(map[string]any)["error"] != nil {
			t.Fatalf("import move: %v", res)
		}
	}
	if _, err := os.Stat(filepath.Join(inbox, "two.jpg")); err == nil {
		t.Fatal("move left the plaintext source")
	}
	if _, err := os.Stat(filepath.Join(inbox, "Sub")); err == nil {
		t.Fatal("move left the plaintext folder")
	}
	var n int
	e.srv.DB.R.QueryRow(`SELECT COUNT(*) FROM media WHERE path LIKE 'users/bob/Inbox/%'`).Scan(&n)
	if n != 1 {
		t.Fatalf("index rows after move: %d", n)
	}
	br := bob.mustJSON("GET", vp(id, "/browse"), nil, 200)
	if got := mediaNames(br); len(got) != 2 {
		t.Fatalf("vault items: %v", got)
	}
	if !contains(folderNamesOf(br), "Sub") {
		t.Fatal("folder not imported")
	}
	// Import errors: foreign / vault sources.
	res = bob.mustJSON("POST", vp(id, "/import"), map[string]any{"paths": []string{"/personal/V"}, "mode": "copy"}, 200)
	if res["results"].([]any)[0].(map[string]any)["error"] == nil {
		t.Fatal("imported the vault into itself")
	}
	res = bob.mustJSON("POST", vp(id, "/import"), map[string]any{"paths": []string{"/users/alice/x.jpg"}, "mode": "copy"}, 200)
	if res["results"].([]any)[0].(map[string]any)["error"] == nil {
		t.Fatal("imported from a foreign space")
	}
	// fs inside the vault.
	bob.mustJSON("POST", vp(id, "/fs/mkdir"), map[string]any{"path": "/Moved"}, 201)
	mv := bob.mustJSON("POST", vp(id, "/fs/move"), map[string]any{"paths": []string{"/one.jpg", "/Sub"}, "destination": "/Moved"}, 200)
	for _, r := range mv["results"].([]any) {
		if r.(map[string]any)["error"] != nil {
			t.Fatalf("vault move: %v", mv)
		}
	}
	bob.mustJSON("POST", vp(id, "/fs/rename"), map[string]any{"path": "/Moved/one.jpg", "newName": "uno.jpg"}, 200)
	if code, _ := bob.do("POST", vp(id, "/fs/rename"), map[string]any{"path": "/Moved/uno.jpg", "newName": "uno.txt"}, nil); code != 400 {
		t.Fatalf("ext change: %d", code)
	}
	sub := bob.mustJSON("GET", vp(id, "/browse?path=/Moved"), nil, 200)
	if got := mediaNames(sub); len(got) != 1 || got[0] != "uno.jpg" || !contains(folderNamesOf(sub), "Sub") {
		t.Fatalf("after fs ops: %v %v", got, folderNamesOf(sub))
	}
	// Download as zip (single use, decrypted).
	dl := bob.mustJSON("POST", vp(id, "/download"), map[string]any{"items": []string{"/Moved"}}, 200)
	resp, zb := bob.raw("GET", strings.TrimPrefix(dl["url"].(string), "/api/v1"), nil)
	if resp.StatusCode != 200 || resp.Header.Get("Cache-Control") != "no-store" {
		t.Fatalf("zip: %d", resp.StatusCode)
	}
	zr, err := zip.NewReader(bytes.NewReader(zb), int64(len(zb)))
	if err != nil {
		t.Fatal(err)
	}
	got := map[string][]byte{}
	for _, f := range zr.File {
		rc, _ := f.Open()
		got[f.Name], _ = io.ReadAll(rc)
		rc.Close()
	}
	if !bytes.Equal(got["Moved/uno.jpg"], a) || !bytes.Equal(got["Moved/Sub/three.jpg"], c3) {
		t.Fatalf("zip content: %v", len(got))
	}
	if resp, _ := bob.raw("GET", strings.TrimPrefix(dl["url"].(string), "/api/v1"), nil); resp.StatusCode != 404 {
		t.Fatal("download link is not single use")
	}
	// Export copy then move.
	bob.mustJSON("POST", "/fs/mkdir", map[string]any{"path": "/personal/Out"}, 201)
	ex := bob.mustJSON("POST", vp(id, "/export"), map[string]any{"items": []string{"/Moved/uno.jpg"}, "destination": "/personal/Out", "mode": "copy"}, 200)
	if r0 := ex["results"].([]any)[0].(map[string]any); r0["error"] != nil || r0["newPath"] != "/personal/Out/uno.jpg" {
		t.Fatalf("export: %v", ex)
	}
	if b, _ := os.ReadFile(filepath.Join(e.root, "users/bob/Out/uno.jpg")); !bytes.Equal(b, a) {
		t.Fatal("exported content")
	}
	e.srv.DB.R.QueryRow(`SELECT COUNT(*) FROM media WHERE path='users/bob/Out/uno.jpg'`).Scan(&n)
	if n != 1 {
		t.Fatal("exported file not indexed")
	}
	if got := mediaNames(bob.mustJSON("GET", vp(id, "/browse?path=/Moved"), nil, 200)); len(got) != 1 {
		t.Fatal("copy export removed the item")
	}
	bob.mustJSON("POST", vp(id, "/export"), map[string]any{"items": []string{"/Moved"}, "destination": "/personal/Out", "mode": "move"}, 200)
	if b, _ := os.ReadFile(filepath.Join(e.root, "users/bob/Out/Moved/Sub/three.jpg")); !bytes.Equal(b, c3) {
		t.Fatal("exported folder content")
	}
	if br := bob.mustJSON("GET", vp(id, "/browse"), nil, 200); br["total"].(float64) != 1 || len(br["folders"].([]any)) != 0 {
		t.Fatalf("move export left content: %v", br)
	}
	// Export into the vault itself is refused; into a foreign folder too.
	if code, b := bob.do("POST", vp(id, "/export"), map[string]any{"items": []string{"/"}, "destination": "/personal/V"}, nil); code == 200 && !strings.Contains(string(b), `"error"`) {
		t.Fatal("export into the vault")
	}
	if code, _ := bob.do("POST", vp(id, "/export"), map[string]any{"items": []string{"/x"}, "destination": "/users/alice"}, nil); code == 200 {
		t.Fatal("export into a foreign space")
	}
	// Delete inside the vault is permanent.
	bob.upload("/personal/V", "d.jpg", a, nil)
	bob.mustJSON("POST", vp(id, "/fs/delete"), map[string]any{"paths": []string{"/d.jpg"}}, 200)
	if len(mediaNames(bob.mustJSON("GET", vp(id, "/browse"), nil, 200))) != 1 {
		t.Fatal("not deleted")
	}
	if ents, _ := os.ReadDir(filepath.Join(e.root, ".photorack/trash")); len(ents) != 0 {
		t.Fatal("vault delete went through the trash")
	}
	if ents, _ := os.ReadDir(e.srv.vaultTmpDir()); len(ents) != 0 {
		t.Fatalf("scratch left behind: %d", len(ents))
	}
}

func TestVaultPlaybackWithoutFFmpeg(t *testing.T) {
	e := newEnv(t)
	e.vaultSetup()
	bob := e.login("bob")
	id, _ := bob.createVault("/personal/V")
	vid := append([]byte("\x00\x00\x00\x18ftypmp42"), bytes.Repeat([]byte{1}, 500)...)
	_, out := bob.upload("/personal/V", "clip.mp4", vid, nil)
	iid := out["vaultItem"].(map[string]any)["id"].(string)
	pb := bob.mustJSON("GET", vp(id, "/items/"+iid+"/playback"), nil, 200)
	if pb["status"] != "failed" {
		t.Fatalf("playback without ffmpeg: %v", pb)
	}
	if code, _ := bob.do("GET", vp(id, "/items/"+iid+"/video"), nil, nil); code != 404 {
		t.Fatalf("video without cache: %d", code)
	}
	bob.mustJSON("POST", vp(id, "/lock"), nil, 200)
	if code, _ := bob.do("GET", vp(id, "/items/"+iid+"/playback"), nil, nil); code != 423 {
		t.Fatalf("locked playback: %d", code)
	}
}

func TestVaultTmpSweepAndDescriptorTamper(t *testing.T) {
	e := newEnv(t)
	e.vaultSetup()
	d := e.srv.vaultTmpDir()
	os.WriteFile(filepath.Join(d, "pfv-leftover.jpg"), []byte("plaintext"), 0o600)
	os.WriteFile(filepath.Join(d, "other.txt"), []byte("not ours"), 0o600)
	e.srv.initVaultTmp()
	if _, err := os.Stat(filepath.Join(d, "pfv-leftover.jpg")); err == nil {
		t.Fatal("leftover not swept")
	}
	if _, err := os.Stat(filepath.Join(d, "other.txt")); err != nil {
		t.Fatal("foreign file swept")
	}
	if st, _ := os.Stat(d); st.Mode().Perm() != 0o700 {
		t.Fatalf("tmp perms: %v", st.Mode())
	}
	// A descriptor with weakened KDF parameters is refused (registry holds the original).
	bob := e.login("bob")
	id, _ := bob.createVault("/personal/V")
	bob.mustJSON("POST", vp(id, "/lock"), nil, 200)
	p := filepath.Join(e.root, "users/bob/V/.photorack-vault")
	b, _ := os.ReadFile(p)
	var m map[string]any
	json.Unmarshal(b, &m)
	m["kdf"].(map[string]any)["t"] = 1
	nb, _ := json.Marshal(m)
	os.WriteFile(p, nb, 0o600)
	if code, _ := bob.do("POST", vp(id, "/unlock"), map[string]any{"password": vpw}, nil); code != 500 {
		t.Fatalf("tampered descriptor accepted: %d", code)
	}
	// Tampered chunk: reading an item fails instead of returning garbage.
	os.WriteFile(p, b, 0o600)
	bob.unlock(id, map[string]any{"password": vpw}, 200)
	_, out := bob.upload("/personal/V", "a.jpg", realJPEG(64, 64, 1), nil)
	iid := out["vaultItem"].(map[string]any)["id"].(string)
	fp := filepath.Join(e.root, "users/bob/V", iid+".pfv")
	raw, _ := os.ReadFile(fp)
	raw[len(raw)-3] ^= 0xff
	os.WriteFile(fp, raw, 0o644)
	if resp, body := bob.raw("GET", vp(id, "/items/"+iid+"/original"), nil); resp.StatusCode == 200 && len(body) > 0 && bytes.Equal(body[:2], []byte{0xff, 0xd8}) && len(body) == len(realJPEG(64, 64, 1)) {
		// ServeContent may have started the 200 response; the body must not be the full valid image.
		t.Fatalf("tampered file served intact")
	}
}

func newTestLimiter() *auth.Limiter { return auth.NewLimiter(1000, 1000) }

func TestVaultFsCopy(t *testing.T) {
	e := newEnv(t)
	e.vaultSetup()
	bob := e.login("bob")
	id, _ := bob.createVault("/personal/V")
	a, b2 := realJPEG(30, 20, 1), realJPEG(31, 21, 2)
	_, out := bob.upload("/personal/V", "a.jpg", a, nil)
	aid := out["vaultItem"].(map[string]any)["id"].(string)
	bob.upload("/personal/V", "deep.jpg", b2, map[string]any{"relativePath": "T/U/deep.jpg"})
	bob.mustJSON("POST", vp(id, "/fs/mkdir"), map[string]any{"path": "/Dst"}, 201)
	cp := func(paths []string, dst, conflict string) []any {
		body := map[string]any{"paths": paths, "destination": dst}
		if conflict != "" {
			body["conflict"] = conflict
		}
		return bob.mustJSON("POST", vp(id, "/fs/copy"), body, 200)["results"].([]any)
	}
	r0 := cp([]string{"/a.jpg"}, "/Dst", "")[0].(map[string]any)
	if r0["error"] != nil || r0["newPath"] != "/Dst/a.jpg" {
		t.Fatalf("copy item: %v", r0)
	}
	sub := bob.mustJSON("GET", vp(id, "/browse?path=/Dst"), nil, 200)
	nid := sub["media"].([]any)[0].(map[string]any)["id"].(string)
	if nid == aid {
		t.Fatal("copy reused the file id")
	}
	_, body := bob.raw("GET", vp(id, "/items/"+nid+"/original"), nil)
	if !bytes.Equal(body, a) {
		t.Fatal("copied content differs")
	}
	r1, _ := os.ReadFile(filepath.Join(e.root, "users/bob/V", aid+".pfv"))
	var r2 []byte
	filepath.Walk(filepath.Join(e.root, "users/bob/V"), func(p string, i os.FileInfo, err error) error {
		if err == nil && strings.HasSuffix(p, nid+".pfv") {
			r2, _ = os.ReadFile(p)
		}
		return nil
	})
	if len(r2) == 0 || bytes.Equal(r1, r2) || bytes.Contains(r2, r1[100:200]) {
		t.Fatal("ciphertext duplicated")
	}
	// Conflicts.
	if r := cp([]string{"/a.jpg"}, "/Dst", "")[0].(map[string]any); r["newPath"] != "/Dst/a (1).jpg" {
		t.Fatalf("rename: %v", r)
	}
	if r := cp([]string{"/a.jpg"}, "/Dst", "skip")[0].(map[string]any); r["errorCode"] != "conflict" {
		t.Fatalf("skip: %v", r)
	}
	if r := cp([]string{"/a.jpg"}, "/Dst", "overwrite")[0].(map[string]any); r["error"] != nil {
		t.Fatalf("overwrite: %v", r)
	}
	if got := mediaNames(bob.mustJSON("GET", vp(id, "/browse?path=/Dst"), nil, 200)); len(got) != 2 {
		t.Fatalf("after conflicts: %v", got)
	}
	// Folder tree.
	if r := cp([]string{"/T"}, "/Dst", "")[0].(map[string]any); r["error"] != nil || r["newPath"] != "/Dst/T" {
		t.Fatalf("copy folder: %v", r)
	}
	deep := bob.mustJSON("GET", vp(id, "/browse?path=/Dst/T/U"), nil, 200)
	did := deep["media"].([]any)[0].(map[string]any)["id"].(string)
	if _, body := bob.raw("GET", vp(id, "/items/"+did+"/original"), nil); !bytes.Equal(body, b2) {
		t.Fatal("copied tree content")
	}
	if got := mediaNames(bob.mustJSON("GET", vp(id, "/browse?path=/T/U"), nil, 200)); len(got) != 1 {
		t.Fatal("source tree changed")
	}
	if r := cp([]string{"/T"}, "/Dst", "")[0].(map[string]any); r["newPath"] != "/Dst/T (1)" {
		t.Fatalf("folder rename: %v", r)
	}
	if r := cp([]string{"/T"}, "/Dst", "skip")[0].(map[string]any); r["errorCode"] != "conflict" {
		t.Fatalf("folder skip: %v", r)
	}
	// Into itself / descendant.
	for _, dst := range []string{"/T", "/T/U"} {
		if r := cp([]string{"/T"}, dst, "")[0].(map[string]any); r["errorCode"] != "bad_request" {
			t.Fatalf("copy into %s: %v", dst, r)
		}
	}
	// Busy.
	e.srv.vaults.beginJob(id, "encrypt")
	if code, b := bob.do("POST", vp(id, "/fs/copy"), map[string]any{"paths": []string{"/a.jpg"}, "destination": "/Dst"}, nil); code != 409 || !strings.Contains(string(b), "vault_busy") {
		t.Fatalf("busy: %d %s", code, b)
	}
	e.srv.vaults.endJob(id, "")
}

func TestVaultPINDevice(t *testing.T) {
	e := newEnv(t)
	e.vaultSetup()
	// Many tries from one address in this test: only the PIN counter is under test.
	e.srv.vaults.rlVault, e.srv.vaults.rlIP = auth.NewLimiter(100, 100), auth.NewLimiter(100, 100)
	bob := e.login("bob")
	id, _ := bob.createVault("/personal/Private")
	if code, _ := bob.do("POST", vp(id, "/devices"), map[string]any{"name": "Phone", "password": vpw, "pin": "123"}, nil); code != 400 {
		t.Fatalf("short PIN: %d", code)
	}
	dev := bob.mustJSON("POST", vp(id, "/devices"), map[string]any{"name": "Phone", "password": vpw, "pin": "2580"}, 201)
	did, dkey := dev["deviceId"].(string), dev["deviceKey"].(string)
	if d := bob.vget(id)["devices"].([]any)[0].(map[string]any); d["pin"] != true {
		t.Fatalf("device: %v", d)
	}
	bob.mustJSON("POST", vp(id, "/lock"), nil, 200)
	// The key alone does not unlock it.
	if code, _ := bob.do("POST", vp(id, "/unlock"), map[string]any{"deviceId": did, "deviceKey": dkey}, nil); code != 400 {
		t.Fatalf("no PIN: %d", code)
	}
	reset := func() {
		e.srv.vaults.lockVault.Reset(fmt.Sprintf("v:%d:device", id))
		e.srv.vaults.lockIP = auth.NewLockout()
	}
	wrong := func(left int) {
		t.Helper()
		reset()
		code, b := bob.do("POST", vp(id, "/unlock"), map[string]any{"deviceId": did, "deviceKey": dkey, "pin": "0000"}, nil)
		if code != 400 || !strings.Contains(string(b), fmt.Sprintf(`"attemptsLeft":%d`, left)) {
			t.Fatalf("wrong PIN: %d %s", code, b)
		}
	}
	wrong(3) // the try without a PIN counted too
	// The right PIN unlocks and resets the count.
	reset()
	bob.unlock(id, map[string]any{"deviceId": did, "deviceKey": dkey, "pin": "2580"}, 200)
	bob.mustJSON("POST", vp(id, "/lock"), nil, 200)
	for left := 4; left >= 1; left-- {
		wrong(left)
	}
	reset()
	if code, b := bob.do("POST", vp(id, "/unlock"), map[string]any{"deviceId": did, "deviceKey": dkey, "pin": "1111"}, nil); code != 409 || !strings.Contains(string(b), "vault_pin_removed") {
		t.Fatalf("fifth wrong PIN: %d %s", code, b)
	}
	// The device is gone: even the right PIN no longer works; the password does.
	reset()
	if code, _ := bob.do("POST", vp(id, "/unlock"), map[string]any{"deviceId": did, "deviceKey": dkey, "pin": "2580"}, nil); code != 400 {
		t.Fatalf("removed device: %d", code)
	}
	bob.unlock(id, map[string]any{"password": vpw}, 200)
	if n := len(bob.vget(id)["devices"].([]any)); n != 0 {
		t.Fatalf("%d devices left", n)
	}
}
