package api

import (
	"crypto/rand"
	"encoding/json"
	"io"
	"log/slog"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"testing"
	"time"

	"photorack/internal/auth"
	"photorack/internal/backup"
	"photorack/internal/db"
)

type backupEnv struct {
	*env
	admin, bob *client
	restarted  chan struct{}
}

// newBackupEnv is newEnv with backups to a folder. The tests need restic 0.17 or newer (CI installs it).
func newBackupEnv(t *testing.T) *backupEnv {
	t.Helper()
	restic, err := exec.LookPath("restic")
	if err != nil {
		t.Skip("restic is not installed")
	}
	e := &backupEnv{env: newEnv(t), restarted: make(chan struct{}, 1)}
	cfg := e.srv.Cfg
	e.srv.Backup = &backup.Service{DB: e.srv.DB, Log: e.srv.Log, Key: cfg.SecretKey, DBPath: filepath.Join(cfg.StateDir, "t.db"), DataDir: e.srv.Res.Root,
		StateDir: cfg.StateDir, FolderRoot: t.TempDir(), Restic: restic, Rescan: e.srv.Scan.FullScanWait, Restart: func() { e.restarted <- struct{}{} }}
	e.srv.initBackup()
	e.admin, e.bob = e.login("alice"), e.login("bob")
	return e
}

// put writes a library file that is old enough to be indexed.
func (e *backupEnv) put(rel, content string) {
	e.t.Helper()
	p := filepath.Join(e.root, rel)
	os.MkdirAll(filepath.Dir(p), 0o755)
	if err := os.WriteFile(p, []byte(content), 0o644); err != nil {
		e.t.Fatal(err)
	}
	old := time.Now().Add(-time.Hour)
	os.Chtimes(p, old, old)
}

func (e *backupEnv) scan() {
	e.t.Helper()
	if err := e.srv.Scan.FullScan(e.t.Context()); err != nil {
		e.t.Fatal(err)
	}
}

func (e *backupEnv) read(rel string) string {
	b, err := os.ReadFile(filepath.Join(e.root, rel))
	if err != nil {
		return "-"
	}
	return string(b)
}

func (e *backupEnv) rm(rel string) { os.RemoveAll(filepath.Join(e.root, rel)) }

func (e *backupEnv) id(rel string) int64 {
	e.t.Helper()
	var id int64
	if err := e.srv.DB.R.QueryRow(`SELECT id FROM media WHERE path=?`, rel).Scan(&id); err != nil {
		e.t.Fatalf("%s: %v", rel, err)
	}
	return id
}

func (e *backupEnv) count(q string, a ...any) int { return countIn(e.t, e.srv.DB, q, a...) }

func countIn(t *testing.T, d *db.DB, q string, a ...any) (n int) {
	t.Helper()
	if err := d.R.QueryRow(q, a...).Scan(&n); err != nil {
		t.Fatal(err)
	}
	return n
}

func task(extra map[string]any) map[string]any {
	m := map[string]any{"name": "Night", "enabled": true, "kind": "folder", "target": map[string]any{"path": "nas"}, "photos": true, "vaults": true,
		"at": "03:00", "weekday": -1, "keepDaily": 7}
	for k, v := range extra {
		m[k] = v
	}
	return m
}

// wait blocks until the run is over and returns it.
func (e *backupEnv) wait() backup.Run {
	e.t.Helper()
	for i := 0; e.srv.Backup.Running() != nil; i++ {
		if i > 600 {
			e.t.Fatal("the run does not end")
		}
		time.Sleep(50 * time.Millisecond)
	}
	rs, err := e.srv.Backup.Runs(e.t.Context(), 0, 1)
	if err != nil || len(rs) == 0 {
		e.t.Fatal(rs, err)
	}
	return rs[0]
}

func (e *backupEnv) backup(id string) string {
	e.t.Helper()
	e.admin.mustJSON("POST", "/admin/server-backup/tasks/"+id+"/run", nil, 202)
	r := e.wait()
	if r.Status != "ok" || r.Snapshot == "" {
		e.t.Fatalf("backup: %+v", r)
	}
	return r.Snapshot
}

func (e *backupEnv) create(extra map[string]any) string {
	e.t.Helper()
	out := e.admin.mustJSON("POST", "/admin/server-backup/tasks", task(extra), 200)
	return itoa64(int64(out["task"].(map[string]any)["id"].(float64)))
}

// library is the state both restore tests start from.
func (e *backupEnv) library() {
	e.put("users/bob/trip/a.jpg", "a")
	e.put("users/bob/trip/b [1].jpg", "b")
	e.put("users/bob/keep.jpg", "keep v1")
	e.put("shared/Family/Secret/s.jpg", "s")
	e.put("users/bob/vault/.photorack-vault", "{}")
	e.put("users/bob/vault/x.pfv", "sealed v1")
	e.scan()
	w := e.srv.DB.W
	for _, q := range []string{
		`INSERT INTO vaults(uid,owner_id,path,kdf,created_at,updated_at) SELECT 'uid1', id, 'users/bob/vault', '{}', 1, 1 FROM users WHERE username='bob'`,
		`INSERT INTO shared_rules(path,subject_type,subject_id,rights) SELECT 'shared/Family/Secret','user',id,0 FROM users WHERE username='bob'`,
		`INSERT INTO albums(owner_id,name,created_at,updated_at) SELECT id,'Trip',1,1 FROM users WHERE username='bob'`,
		`INSERT INTO album_items(album_id,media_id,added_at) SELECT 1,id,1 FROM media WHERE path LIKE 'users/bob/trip/%'`,
		`INSERT INTO favorites(user_id,media_id,created_at) SELECT u.id,m.id,1 FROM users u, media m WHERE u.username='bob' AND m.path='users/bob/trip/a.jpg'`,
		`INSERT INTO links(owner_id,token,path,created_at) SELECT id,'tok','users/bob/trip',1 FROM users WHERE username='bob'`,
		`INSERT INTO faces(id,media_id,fp,x,y,w,h,score,embedding) SELECT 1,id,fp,0.1,0.1,0.2,0.2,1,x'00' FROM media WHERE path='users/bob/keep.jpg'`,
		`INSERT INTO people(id,user_id,name,created_at) SELECT 5,id,'Grandma',1 FROM users WHERE username='bob'`,
		`INSERT INTO face_assign(user_id,face_id,person_id) SELECT id,1,5 FROM users WHERE username='bob'`,
	} {
		if _, err := w.Exec(q); err != nil {
			e.t.Fatal(q, err)
		}
	}
}

func TestBackupMerge(t *testing.T) {
	e := newBackupEnv(t)
	e.library()
	id := e.create(nil)
	snap := e.backup(id)

	// The library moves on: things are deleted, changed and added.
	e.rm("users/bob/trip")
	e.rm("shared/Family/Secret")
	e.put("users/bob/keep.jpg", "keep version 2")
	e.put("users/bob/new.jpg", "new")
	e.put("users/bob/vault/x.pfv", "sealed version 2")
	e.rm("users/bob/vault/y.pfv")
	e.scan()
	for _, q := range []string{`DELETE FROM albums`, `DELETE FROM favorites`, `DELETE FROM links`, `DELETE FROM shared_rules`, `UPDATE people SET name=''`} {
		if _, err := e.srv.DB.W.Exec(q); err != nil {
			t.Fatal(err)
		}
	}

	body := map[string]any{"snapshot": snap, "mode": "merge", "files": true, "albums": true, "favorites": true, "people": true, "password": "wrong"}
	if code, _ := e.admin.do("POST", "/admin/server-backup/tasks/"+id+"/restore", body, nil); code != 403 {
		t.Fatalf("wrong password: %d", code)
	}
	body["password"] = "alice-password-1"
	e.admin.mustJSON("POST", "/admin/server-backup/tasks/"+id+"/restore", body, 202)
	r := e.wait()
	if r.Status != "ok" || r.Kind != "merge" {
		t.Fatalf("merge: %+v", r)
	}
	for rel, want := range map[string]string{"users/bob/trip/a.jpg": "a", "users/bob/trip/b [1].jpg": "b", "shared/Family/Secret/s.jpg": "s",
		"users/bob/keep.jpg": "keep version 2", "users/bob/new.jpg": "new", "users/bob/vault/x.pfv": "sealed version 2"} {
		if got := e.read(rel); got != want {
			t.Errorf("%s: %q, want %q", rel, got, want)
		}
	}
	if n := e.count(`SELECT COUNT(*) FROM album_items i JOIN albums a ON a.id=i.album_id JOIN media m ON m.id=i.media_id WHERE a.name='Trip'`); n != 2 {
		t.Errorf("album items: %d", n)
	}
	if n := e.count(`SELECT COUNT(*) FROM favorites WHERE media_id=?`, e.id("users/bob/trip/a.jpg")); n != 1 {
		t.Errorf("favorites: %d", n)
	}
	if n := e.count(`SELECT COUNT(*) FROM people WHERE name='Grandma'`); n != 1 {
		t.Errorf("people: %d", n)
	}
	if n := e.count(`SELECT COUNT(*) FROM vaults`); n != 1 {
		t.Errorf("vaults: %d", n)
	}
	// A folder that comes back is not more open than it was, but a revoked link stays revoked.
	if n := e.count(`SELECT COUNT(*) FROM shared_rules WHERE path='shared/Family/Secret' AND rights=0`); n != 1 {
		t.Errorf("rule of the restored folder: %d", n)
	}
	if n := e.count(`SELECT COUNT(*) FROM links`); n != 0 {
		t.Errorf("links without asking for them: %d", n)
	}
	body["shares"] = true
	e.admin.mustJSON("POST", "/admin/server-backup/tasks/"+id+"/restore", body, 202)
	if r := e.wait(); r.Status != "ok" || r.Result["albums"] != 0 || r.Result["albumItems"] != 0 || r.Result["files"] != 0 {
		t.Errorf("a second merge changes nothing but the shares: %+v", r)
	}
	if n := e.count(`SELECT COUNT(*) FROM links WHERE token='tok'`); n != 1 {
		t.Errorf("links: %d", n)
	}
}

// A deleted vault comes back whole and can be opened by its owner again.
func TestBackupMergeVault(t *testing.T) {
	e := newBackupEnv(t)
	e.library()
	id := e.create(nil)
	snap := e.backup(id)
	e.rm("users/bob/vault")
	e.srv.DB.W.Exec(`DELETE FROM vaults`)
	restore := map[string]any{"snapshot": snap, "mode": "merge", "files": true, "password": "alice-password-1"}

	// Its place is taken by an ordinary folder: sealed files must not end up in there.
	e.put("users/bob/vault/plain.jpg", "plain")
	e.admin.mustJSON("POST", "/admin/server-backup/tasks/"+id+"/restore", restore, 202)
	if r := e.wait(); r.Status != "ok" || e.read("users/bob/vault/x.pfv") != "-" || e.count(`SELECT COUNT(*) FROM vaults`) != 0 {
		t.Fatalf("restored into an ordinary folder: %+v", r)
	}
	e.rm("users/bob/vault")
	e.admin.mustJSON("POST", "/admin/server-backup/tasks/"+id+"/restore", restore, 202)
	if r := e.wait(); r.Status != "ok" || e.read("users/bob/vault/x.pfv") != "sealed v1" || e.count(`SELECT COUNT(*) FROM vaults WHERE uid='uid1'`) != 1 {
		t.Fatalf("vault did not come back: %+v", r)
	}
}

func TestBackupReplace(t *testing.T) {
	e := newBackupEnv(t)
	e.library()
	id := e.create(map[string]any{"encrypted": true, "password": "repo-password"})
	snap := e.backup(id)

	e.rm("users/bob/trip/a.jpg")
	e.put("users/bob/keep.jpg", "keep version 2")
	e.put("users/bob/later/new.jpg", "new")
	e.put("users/bob/vault/x.pfv", "sealed version 2")
	e.put("users/bob/vault2/.photorack-vault", "{}")
	e.scan()
	for _, q := range []string{`DELETE FROM albums`, `INSERT INTO albums(owner_id,name,created_at,updated_at) SELECT id,'Later',1,1 FROM users WHERE username='bob'`,
		`INSERT INTO vaults(uid,owner_id,path,kdf,created_at,updated_at) SELECT 'uid2', id, 'users/bob/vault2', '{}', 1, 1 FROM users WHERE username='bob'`,
		`INSERT INTO kv(key,value) VALUES('instance_id','this-library')`} {
		if _, err := e.srv.DB.W.Exec(q); err != nil {
			t.Fatal(err)
		}
	}
	if code, _ := e.bob.do("POST", "/auth/logout", nil, nil); code >= 300 {
		t.Fatal(code)
	}

	e.admin.mustJSON("POST", "/admin/server-backup/tasks/"+id+"/restore", map[string]any{"snapshot": snap, "mode": "replace", "files": true, "password": "alice-password-1"}, 202)
	r := e.wait()
	if r.Status != "ok" {
		t.Fatalf("replace: %+v", r)
	}
	select {
	case <-e.restarted:
	case <-time.After(5 * time.Second):
		t.Fatal("no restart")
	}
	if code, b := e.admin.do("POST", "/albums", map[string]any{"name": "lost"}, nil); code != 503 || !strings.Contains(string(b), "restoring") {
		t.Errorf("a write before the restart: %d %s", code, b)
	}
	for rel, want := range map[string]string{"users/bob/trip/a.jpg": "a", "users/bob/keep.jpg": "keep v1", "users/bob/later/new.jpg": "-",
		"users/bob/vault/x.pfv": "sealed version 2", "users/bob/vault2/.photorack-vault": "{}"} {
		if got := e.read(rel); got != want {
			t.Errorf("%s: %q, want %q", rel, got, want)
		}
	}

	// The restart.
	state := e.srv.Cfg.StateDir
	e.srv.DB.Close()
	log := slog.New(slog.NewTextHandler(io.Discard, nil))
	for range 2 { // again after a crash: nothing left to do
		if err := backup.ApplyPending(state, "t.db", log); err != nil {
			t.Fatal(err)
		}
	}
	d, err := db.Open(filepath.Join(state, "t.db"))
	if err != nil {
		t.Fatal(err)
	}
	defer d.Close()
	for q, want := range map[string]int{
		`SELECT COUNT(*) FROM albums WHERE name='Trip'`:                                           1,
		`SELECT COUNT(*) FROM albums WHERE name='Later'`:                                          0,
		`SELECT COUNT(*) FROM vaults`:                                                             2,
		`SELECT COUNT(*) FROM kv WHERE key='instance_id' AND value='this-library'`:                1,
		`SELECT COUNT(*) FROM trash WHERE orig_path='users/bob/later' AND is_dir=1`:               1,
		`SELECT COUNT(*) FROM sessions s JOIN users u ON u.id=s.user_id WHERE u.username='alice'`: 1,
		`SELECT COUNT(*) FROM sessions s JOIN users u ON u.id=s.user_id WHERE u.username='bob'`:   0, // signed out since
		`SELECT COUNT(*) FROM backup_runs WHERE kind='replace' AND status='ok'`:                   1,
	} {
		if n := countIn(t, d, q); n != want {
			t.Errorf("%s: %d, want %d", q, n, want)
		}
	}
	var tid string
	d.R.QueryRow(`SELECT id FROM trash`).Scan(&tid)
	if e.read(".photorack/trash/"+tid+"/later/new.jpg") != "new" {
		t.Error("the later folder is not in the trash")
	}
	if m, _ := filepath.Glob(filepath.Join(state, "backups", "before-restore-*.db")); len(m) != 1 {
		t.Errorf("replaced database kept: %v", m)
	}

	// The tasks still work after the restart, and the state before the restore is a version too.
	b := &backup.Service{DB: d, Key: e.srv.Cfg.SecretKey, StateDir: state, FolderRoot: e.srv.Backup.FolderRoot, Restic: e.srv.Backup.Restic}
	b.Init()
	list, err := b.Snapshots(t.Context(), 1)
	if err != nil || len(list) != 2 || list[1].ID != snap {
		t.Fatalf("versions: %+v %v", list, err)
	}
}

func TestBackupTasks(t *testing.T) {
	e := newBackupEnv(t)
	if code, _ := e.bob.do("GET", "/admin/server-backup", nil, nil); code != 403 {
		t.Fatalf("not an administrator: %d", code)
	}
	for field, extra := range map[string]map[string]any{
		"path":     {"target": map[string]any{"path": "../state"}},
		"password": {"encrypted": true, "password": "short"},
		"at":       {"at": "25:00"},
		"keep":     {"keepDaily": 0},
		"limitMB":  {"limitMB": -1},
		"endpoint": {"kind": "s3", "target": map[string]any{"endpoint": "ftp://x", "bucket": "photos", "accessKey": "k"}, "secretKey": "s"},
		"host":     {"kind": "sftp", "target": map[string]any{"host": "a b", "user": "u", "path": "/x"}},
	} {
		code, b := e.admin.do("POST", "/admin/server-backup/tasks", task(extra), nil)
		if code != 400 || !strings.Contains(string(b), `"field":"`+field+`"`) {
			t.Errorf("%s: %d %s", field, code, b)
		}
	}

	e.put("users/bob/v/.photorack-vault", "{}")
	e.srv.DB.W.Exec(`INSERT INTO vaults(uid,owner_id,path,kdf,created_at,updated_at) SELECT 'u', id, 'users/bob/v', '{}', 1, 1 FROM users WHERE username='bob'`)
	id := e.create(map[string]any{"encrypted": true, "password": "repo-password", "vaults": false})
	e.backup(id)

	// Nothing secret comes out of the API.
	_, b := e.admin.do("GET", "/admin/server-backup", nil, nil)
	if strings.Contains(string(b), "repo-password") || !strings.Contains(string(b), `"sshKey":"ssh-ed25519 `) {
		t.Errorf("status: %s", b)
	}
	var st struct {
		Tasks []struct{ NextRunAt, LastSuccess *string }
	}
	if json.Unmarshal(b, &st); len(st.Tasks) != 1 || st.Tasks[0].NextRunAt == nil || st.Tasks[0].LastSuccess == nil {
		t.Errorf("status: %s", b)
	}

	// Forget the task, then find the backup again: only with the right password.
	if code, _ := e.admin.do("DELETE", "/admin/server-backup/tasks/"+id, nil, nil); code != 204 {
		t.Fatal(code)
	}
	if code, b := e.admin.do("POST", "/admin/server-backup/tasks", task(map[string]any{"encrypted": true, "password": "another-password"}), nil); code != 400 || !strings.Contains(string(b), "backup_wrong_password") {
		t.Errorf("wrong password: %d %s", code, b)
	}
	if code, b := e.admin.do("POST", "/admin/server-backup/tasks", task(nil), nil); code != 400 || !strings.Contains(string(b), "backup_wrong_password") {
		t.Errorf("no password: %d %s", code, b)
	}
	out := e.admin.mustJSON("POST", "/admin/server-backup/tasks", task(map[string]any{"encrypted": true, "password": "repo-password"}), 200)
	if out["existing"] != true {
		t.Errorf("existing backup not recognised: %v", out)
	}
	id = itoa64(int64(out["task"].(map[string]any)["id"].(float64)))
	l := e.admin.mustJSON("GET", "/admin/server-backup/tasks/"+id+"/snapshots", nil, 200)["snapshots"].([]any)
	if len(l) != 1 || l[0].(map[string]any)["photos"] != true {
		t.Errorf("versions: %v", l)
	}
	if code, b := e.admin.do("POST", "/admin/server-backup/tasks", task(map[string]any{"encrypted": true, "password": "repo-password"}), nil); code != 400 {
		t.Errorf("two tasks for one place: %d %s", code, b)
	}
}

// The secret columns are sealed with the server key.
func TestBackupSecretsSealed(t *testing.T) {
	e := newBackupEnv(t)
	e.create(map[string]any{"encrypted": true, "password": "repo-password"})
	var raw []byte
	e.srv.DB.R.QueryRow(`SELECT secrets_enc FROM backup_tasks`).Scan(&raw)
	if strings.Contains(string(raw), "repo-password") {
		t.Fatal("stored in the clear")
	}
	if b, err := auth.Decrypt(e.srv.Cfg.SecretKey, raw); err != nil || !strings.Contains(string(b), "repo-password") {
		t.Fatal(string(b), err)
	}
}

// The limit is stored, can be changed, and really slows the copy down.
func TestBackupLimit(t *testing.T) {
	e := newBackupEnv(t)
	noise := make([]byte, 6<<20)
	rand.Read(noise)
	e.put("users/bob/big.jpg", string(noise))
	id := e.create(map[string]any{"limitMB": 500})
	out := e.admin.mustJSON("PUT", "/admin/server-backup/tasks/"+id, task(map[string]any{"limitMB": 1}), 200)
	if out["limitMB"] != float64(1) {
		t.Fatalf("limit: %v", out["limitMB"])
	}
	start := time.Now()
	e.admin.mustJSON("POST", "/admin/server-backup/tasks/"+id+"/run", nil, 202)
	total := int64(0)
	for e.srv.Backup.Running() != nil {
		if c := e.srv.Backup.Running(); c != nil {
			total = max(total, c.Total)
		}
		time.Sleep(50 * time.Millisecond)
	}
	if r := e.wait(); r.Status != "ok" {
		t.Fatalf("%+v", r)
	}
	if d := time.Since(start); d < 4*time.Second {
		t.Errorf("6 MB at 1 MB/s took only %s", d)
	}
	if total < 6<<20 {
		t.Errorf("progress total %d", total)
	}
}
