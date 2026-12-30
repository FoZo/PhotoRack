package backup

import (
	"context"
	"crypto/rand"
	"database/sql"
	"encoding/hex"
	"errors"
	"fmt"
	"io/fs"
	"log/slog"
	"os"
	"path/filepath"
	"sort"
	"strings"
	"time"

	"photorack/internal/auth"
	"photorack/internal/db"
	"photorack/internal/vault"
	"photorack/internal/vfs"
)

// RestoreOptions says what comes back.
type RestoreOptions struct {
	Snapshot string
	// Replace makes everything as it was; otherwise the snapshot is merged into what is there.
	Replace bool
	// Files: the photo library too (when the snapshot has it).
	Files bool

	// Merge only: records of the database.
	Albums, Favorites, People, Shares bool

	UserID int64 // who asked: owner of what goes to the trash and has no other owner
}

// ErrNoSnapshot means the chosen version does not exist (any more).
var ErrNoSnapshot = errors.New("this version does not exist any more")

// Restore brings a snapshot of task id back in the background.
//
// Vaults that exist are never touched, in either mode: they are encrypted, so an older and a newer state
// cannot be told apart or combined. Vaults that are gone come back.
func (s *Service) Restore(ctx context.Context, id int64, opt RestoreOptions) (*Run, error) {
	t, err := s.Task(ctx, id)
	if err != nil {
		return nil, err
	}
	kind := RunMerge
	if opt.Replace {
		kind = RunReplace
	}
	return s.start(t, kind, opt.Snapshot, false, func(ctx context.Context, r *Run, w *warnings) error {
		if s.Blocked != nil && s.Blocked() {
			return errors.New("the photo library is not available (storage safe mode)")
		}
		rp, err := s.repo(t)
		if err != nil {
			return err
		}
		if err := s.ready(ctx, rp, t, false); err != nil {
			return err
		}
		all, err := rp.snapshots(ctx)
		if err != nil {
			return err
		}
		var snap *Snapshot
		for i := range all {
			if all[i].ID == opt.Snapshot {
				snap = &all[i]
			}
		}
		if snap == nil {
			return ErrNoSnapshot
		}
		opt.Files = opt.Files && snap.Photos

		dir := filepath.Join(s.dir(), "restore")
		os.RemoveAll(dir)
		defer os.RemoveAll(dir)
		if _, err := rp.restore(ctx, snap.ID, snap.stage, dir, "always", nil, func(progress) {}); err != nil {
			return fmt.Errorf("fetch the database: %w", err)
		}
		// Opening it brings an older schema up to date, and refuses one from a newer release.
		old, err := db.Open(filepath.Join(dir, stageDB))
		if err != nil {
			return fmt.Errorf("open the database of the backup: %w", err)
		}
		defer old.Close()
		if opt.Replace {
			return s.replace(ctx, rp, t, snap, old, dir, opt, r, w)
		}
		return s.merge(ctx, rp, snap, old, opt, r, w)
	})
}

// ---- merge ----

func (s *Service) merge(ctx context.Context, rp *repo, snap *Snapshot, old *db.DB, opt RestoreOptions, r *Run, w *warnings) error {
	m := &merger{s: s, old: old, r: r, opt: opt}
	if err := m.load(ctx); err != nil {
		return err
	}
	if opt.Files {
		skip, err := s.keptVaults(ctx, old, false)
		if err != nil {
			return err
		}
		if err := m.missingRules(ctx); err != nil {
			return err
		}
		s.phase("files")
		sum, err := rp.restore(ctx, snap.ID, snap.library, s.DataDir, "never", skip, s.progress)
		// Rules first, whatever happened: a folder that is back must not be more open than it was.
		if e := m.addMissingRules(); e != nil {
			return e
		}
		if err != nil {
			return fmt.Errorf("restore files: %w", err)
		}
		r.Result["files"] = sum.Restored
		if err := s.addVaults(ctx, old, w); err != nil {
			return err
		}
		if s.Rescan != nil {
			s.phase("scan")
			if err := s.Rescan(ctx); err != nil {
				return err
			}
		}
	}
	s.phase("data")
	if err := m.run(ctx); err != nil {
		return err
	}
	if s.Merged != nil {
		s.Merged()
	}
	return nil
}

type vaultRow struct {
	id                         int64
	uid, owner, path, kdf      string
	lock, createdAt, updatedAt int64
	devices                    *table
}

func loadVaults(ctx context.Context, d *db.DB) ([]vaultRow, error) {
	rows, err := d.R.QueryContext(ctx, `SELECT v.id, v.uid, u.username, v.path, v.kdf, v.auto_lock_minutes, v.created_at, v.updated_at FROM vaults v JOIN users u ON u.id = v.owner_id`)
	if err != nil {
		return nil, err
	}
	var out []vaultRow
	for rows.Next() {
		var v vaultRow
		if err := rows.Scan(&v.id, &v.uid, &v.owner, &v.path, &v.kdf, &v.lock, &v.createdAt, &v.updatedAt); err != nil {
			rows.Close()
			return nil, err
		}
		out = append(out, v)
	}
	rows.Close()
	if err := rows.Err(); err != nil {
		return nil, err
	}
	for i := range out {
		if out[i].devices, err = readTable(ctx, d.R, `SELECT * FROM vault_devices WHERE vault_id=?`, out[i].id); err != nil {
			return nil, err
		}
	}
	return out, nil
}

func insertVault(tx *sql.Tx, v vaultRow, owner int64) error {
	var id any // the same number when it is free: phones remember it
	var n int
	if tx.QueryRow(`SELECT COUNT(*) FROM vaults WHERE id=?`, v.id).Scan(&n) == nil && n == 0 {
		id = v.id
	}
	res, err := tx.Exec(`INSERT OR IGNORE INTO vaults(id,uid,owner_id,path,kdf,auto_lock_minutes,created_at,updated_at) VALUES(?,?,?,?,?,?,?,?)`,
		id, v.uid, owner, v.path, v.kdf, v.lock, v.createdAt, v.updatedAt)
	if err != nil {
		return err
	}
	if n, _ := res.RowsAffected(); n == 0 {
		return nil
	}
	nid, _ := res.LastInsertId()
	return v.devices.insert(tx, "vault_devices", func(row map[string]any) bool { row["vault_id"] = nid; return true })
}

// keptVaults lists the folders the restored files must stay out of: vaults that exist now, vaults of
// the snapshot that now live elsewhere, and (merge) vaults of the snapshot whose place is taken.
func (s *Service) keptVaults(ctx context.Context, old *db.DB, replace bool) ([]string, error) {
	now, err := loadVaults(ctx, s.DB)
	if err != nil {
		return nil, err
	}
	then, err := loadVaults(ctx, old)
	if err != nil {
		return nil, err
	}
	keep, uids := map[string]bool{}, map[string]bool{}
	for _, v := range now {
		if s.exists(v.path) {
			keep[v.path], uids[v.uid] = true, true
		}
	}
	for _, v := range then {
		if uids[v.uid] || (!replace && s.exists(v.path)) {
			keep[v.path] = true
		}
	}
	out := make([]string, 0, len(keep))
	for p := range keep {
		out = append(out, p)
	}
	sort.Strings(out)
	return out, nil
}

func (s *Service) abs(rel string) string { return filepath.Join(s.DataDir, filepath.FromSlash(rel)) }

func (s *Service) exists(rel string) bool {
	_, err := os.Lstat(s.abs(rel))
	return err == nil
}

func (s *Service) isVault(rel string) bool {
	return s.exists(rel + "/" + vault.MarkerName)
}

// addVaults registers vaults that came back with the files.
func (s *Service) addVaults(ctx context.Context, old *db.DB, w *warnings) error {
	then, err := loadVaults(ctx, old)
	if err != nil {
		return err
	}
	return s.DB.Tx(ctx, func(tx *sql.Tx) error {
		for _, v := range then {
			var n int
			if err := tx.QueryRow(`SELECT COUNT(*) FROM vaults WHERE uid=? OR path=?`, v.uid, v.path).Scan(&n); err != nil {
				return err
			}
			if n > 0 || !s.isVault(v.path) {
				continue
			}
			var owner int64
			if tx.QueryRow(`SELECT id FROM users WHERE username=?`, v.owner).Scan(&owner) != nil {
				w.add("a locked folder of the deleted user %s was restored but nobody can open it", v.owner)
				continue
			}
			if err := insertVault(tx, v, owner); err != nil {
				return err
			}
		}
		return nil
	})
}

// ---- replace ----

func (s *Service) replace(ctx context.Context, rp *repo, t *Task, snap *Snapshot, old *db.DB, dir string, opt RestoreOptions, r *Run, w *warnings) error {
	keyFile := filepath.Join(dir, stageKey)
	newKey, err := readKey(keyFile)
	if err != nil {
		return fmt.Errorf("the server key in the backup is unreadable: %w", err)
	}
	if s.KeyFromEnv {
		if string(newKey) != string(s.Key) {
			w.add("PHOTORACK_SECRET_KEY differs from the key of the backup: put the old value back in .env, otherwise two-factor sign-in stops working")
		}
		newKey = s.Key
		os.Remove(keyFile)
	}

	// A way back: the present state becomes a version of its own. Old versions are not
	// cleaned up now, one of them is being restored.
	safe := *t
	safe.Photos, safe.Vaults = opt.Files, t.Vaults
	var sr Run
	sr.Result = map[string]int64{}
	if err := s.snapshot(ctx, rp, &safe, &sr, w); err != nil {
		return fmt.Errorf("save the present state first: %w", err)
	}
	s.phase("prepare")
	if err := ctx.Err(); err != nil {
		return err
	}

	s.flags(true, true)
	defer s.flags(true, false)
	ctx = context.WithoutCancel(ctx) // from here on stopping halfway would be worse than going on
	if opt.Files {
		skip, err := s.keptVaults(ctx, old, true)
		if err != nil {
			return err
		}
		have, err := rp.list(ctx, snap.ID, snap.library)
		if err != nil {
			return err
		}
		if len(have) == 0 {
			return errors.New("the photo library in this version is empty")
		}
		n, err := s.trashExtras(ctx, have, opt.UserID, w)
		r.Result["trashed"] = n
		if err != nil {
			return err
		}
		s.phase("files")
		sum, err := rp.restore(ctx, snap.ID, snap.library, s.DataDir, "if-changed", skip, s.progress)
		if err != nil {
			return fmt.Errorf("restore files: %w", err)
		}
		r.Result["files"] = sum.Restored
	}
	s.phase("data")
	r.finish(*w, nil, false, s.now())
	if err := s.carryOver(ctx, old, newKey, r, w); err != nil {
		return fmt.Errorf("prepare the database: %w", err)
	}
	return s.setPending(old, dir)
}

func readKey(file string) ([]byte, error) {
	b, err := os.ReadFile(file)
	if err != nil {
		return nil, err
	}
	k, err := hex.DecodeString(strings.TrimSpace(string(b)))
	if err == nil && len(k) != 32 {
		err = errors.New("wrong length")
	}
	return k, err
}

// trashExtras moves everything that is not in the snapshot (or is a file there and a folder here, or
// the other way round) to the trash. Vaults stay.
func (s *Service) trashExtras(ctx context.Context, have map[string]bool, userID int64, w *warnings) (int64, error) {
	users := map[string]int64{}
	rows, err := s.DB.R.QueryContext(ctx, `SELECT id, username FROM users`)
	if err != nil {
		return 0, err
	}
	for rows.Next() {
		var id int64
		var n string
		if rows.Scan(&id, &n) == nil {
			users[n] = id
		}
	}
	rows.Close()
	var count int64
	var walk func(rel string) error
	walk = func(rel string) error {
		ents, err := os.ReadDir(s.abs(rel))
		if err != nil {
			w.add("a folder could not be read: %v", err)
			return nil
		}
		for _, e := range ents {
			p := strings.TrimPrefix(rel+"/"+e.Name(), "/")
			if p == vfs.InternalDir || p == "users" || p == "shared" {
				if p != vfs.InternalDir {
					if err := walk(p); err != nil {
						return err
					}
				}
				continue
			}
			isDir, known := have[p]
			if e.IsDir() {
				if s.isVault(p) {
					continue
				}
				if (known && isDir) || s.holdsVault(p) {
					if err := walk(p); err != nil {
						return err
					}
					continue
				}
			} else if known && !isDir {
				continue
			}
			owner := userID
			if f := strings.SplitN(p, "/", 3); f[0] == "users" && len(f) > 1 && users[f[1]] != 0 {
				owner = users[f[1]]
			}
			n, err := s.trash(ctx, p, e, owner)
			if err != nil {
				w.add("could not be moved to the trash: %v", err)
				continue
			}
			count += n
		}
		return nil
	}
	return count, walk("")
}

func (s *Service) holdsVault(rel string) bool {
	found := false
	filepath.WalkDir(s.abs(rel), func(_ string, d fs.DirEntry, err error) error {
		if err == nil && !d.IsDir() && d.Name() == vault.MarkerName {
			found = true
			return fs.SkipAll
		}
		return nil
	})
	return found
}

// trash moves one entry and records it in the present database, from where carryOver takes it. It
// returns the number of files moved.
func (s *Service) trash(ctx context.Context, rel string, e fs.DirEntry, owner int64) (int64, error) {
	var size, files int64
	filepath.WalkDir(s.abs(rel), func(_ string, d fs.DirEntry, err error) error {
		if err == nil && !d.IsDir() {
			files++
			if i, err := d.Info(); err == nil {
				size += i.Size()
			}
		}
		return nil
	})
	b := make([]byte, 8)
	rand.Read(b)
	id := "t_" + hex.EncodeToString(b)
	var mtype, fp *string
	s.DB.R.QueryRowContext(ctx, `SELECT CASE category WHEN 'video' THEN 'video' ELSE 'image' END, fp FROM media WHERE path=?`, rel).Scan(&mtype, &fp)
	// The row first: a trash folder without one would be purged.
	if _, err := s.DB.W.ExecContext(ctx, `INSERT INTO trash(id,owner_id,name,orig_path,is_dir,size,deleted_at,media_type,fp) VALUES(?,?,?,?,?,?,?,?,?)`,
		id, owner, e.Name(), rel, e.IsDir(), size, s.now().Unix(), mtype, fp); err != nil {
		return 0, err
	}
	tdir := filepath.Join(s.DataDir, vfs.InternalDir, "trash", id)
	err := os.MkdirAll(tdir, 0o750)
	if err == nil {
		err = os.Rename(s.abs(rel), filepath.Join(tdir, e.Name()))
	}
	if err != nil {
		os.Remove(tdir)
		s.DB.W.ExecContext(ctx, `DELETE FROM trash WHERE id=?`, id)
		return 0, err
	}
	// The rules of a shared folder wait with it, as when it is deleted by hand.
	s.DB.W.ExecContext(ctx, `INSERT OR IGNORE INTO trash_rules(trash_id,suffix,subject_type,subject_id,rights)
		SELECT ?, substr(path, ?), subject_type, subject_id, rights FROM shared_rules WHERE path = ? OR (path >= ? AND path < ?)`,
		id, len(rel)+1, rel, rel+"/", rel+"0")
	return files, nil
}

// carryOver puts into the restored database what belongs to the present and not to the past: the
// trash, existing vaults, sessions, the backup tasks and the identity of the library.
func (s *Service) carryOver(ctx context.Context, old *db.DB, newKey []byte, r *Run, w *warnings) error {
	trash, err := readTable(ctx, s.DB.R, `SELECT * FROM trash`)
	if err != nil {
		return err
	}
	rules, err := readTable(ctx, s.DB.R, `SELECT * FROM trash_rules`)
	if err != nil {
		return err
	}
	sessions, err := readTable(ctx, s.DB.R, `SELECT s.*, u.username AS _user FROM sessions s JOIN users u ON u.id = s.user_id WHERE s.parent_id IS NULL`)
	if err != nil {
		return err
	}
	tasks, err := readTable(ctx, s.DB.R, `SELECT * FROM backup_tasks`)
	if err != nil {
		return err
	}
	runs, err := readTable(ctx, s.DB.R, `SELECT * FROM backup_runs`)
	if err != nil {
		return err
	}
	now, err := loadVaults(ctx, s.DB)
	if err != nil {
		return err
	}
	then, err := loadVaults(ctx, old)
	if err != nil {
		return err
	}
	users, err := idsByName(ctx, old.R, `SELECT id, username FROM users`)
	if err != nil {
		return err
	}
	var instance sql.NullString
	s.DB.R.QueryRowContext(ctx, `SELECT value FROM kv WHERE key='instance_id'`).Scan(&instance)

	return old.Tx(ctx, func(tx *sql.Tx) error {
		for _, q := range []string{`DELETE FROM trash`, `DELETE FROM trash_rules`, `DELETE FROM sessions`, `DELETE FROM uploads`, `DELETE FROM unlock_requests`,
			`DELETE FROM backup_runs`, `DELETE FROM backup_tasks`, `DELETE FROM vaults`, `DELETE FROM kv WHERE key IN ('scan_guard_pending','scan_confirm')`} {
			if _, err := tx.Exec(q); err != nil {
				return err
			}
		}
		if instance.Valid {
			if _, err := tx.Exec(`INSERT OR REPLACE INTO kv(key,value) VALUES('instance_id',?)`, instance.String); err != nil {
				return err
			}
		}
		if err := trash.insert(tx, "trash", nil); err != nil {
			return err
		}
		if err := rules.insert(tx, "trash_rules", nil); err != nil {
			return err
		}
		// Present sessions stay signed in; revoked ones must not come back to life.
		if err := sessions.insert(tx, "sessions", func(row map[string]any) bool {
			name, _ := row["_user"].(string)
			delete(row, "_user")
			row["user_id"] = users[name]
			return users[name] != 0
		}); err != nil {
			return err
		}
		if err := tasks.insert(tx, "backup_tasks", func(row map[string]any) bool {
			sec, _ := row["secrets_enc"].([]byte)
			if plain, err := auth.Decrypt(s.Key, sec); err == nil {
				if enc, err := auth.Encrypt(newKey, plain); err == nil {
					row["secrets_enc"] = enc
				}
			}
			return true
		}); err != nil {
			return err
		}
		if err := runs.insert(tx, "backup_runs", nil); err != nil {
			return err
		}
		if err := saveRun(tx, r); err != nil {
			return err
		}
		uids := map[string]bool{}
		for _, v := range now {
			if !s.isVault(v.path) {
				continue
			}
			uids[v.uid] = true
			if users[v.owner] == 0 {
				w.add("a locked folder belongs to %s, who did not exist then; the folder was left in place", v.owner)
				continue
			}
			if err := insertVault(tx, v, users[v.owner]); err != nil {
				return err
			}
		}
		for _, v := range then {
			if !uids[v.uid] && s.isVault(v.path) {
				if err := insertVault(tx, v, users[v.owner]); err != nil {
					return err
				}
			}
		}
		return nil
	})
}

const pendingDir = "restore-pending"

// setPending leaves the finished database where ApplyPending finds it at the next start.
func (s *Service) setPending(old *db.DB, dir string) error {
	if _, err := old.W.Exec(`PRAGMA wal_checkpoint(TRUNCATE)`); err != nil {
		return err
	}
	if err := old.Close(); err != nil {
		return err
	}
	pend := filepath.Join(s.StateDir, pendingDir)
	os.RemoveAll(pend)
	if err := os.MkdirAll(pend, 0o700); err != nil {
		return err
	}
	for _, f := range []string{stageDB, stageKey} {
		if err := os.Rename(filepath.Join(dir, f), filepath.Join(pend, f)); err != nil && !(f == stageKey && errors.Is(err, os.ErrNotExist)) {
			return err
		}
	}
	return os.WriteFile(filepath.Join(pend, "ready"), []byte("1\n"), 0o600)
}

const beforePrefix = "before-restore-"

// ApplyPending puts a database prepared by a replacing restore in place. It must run before the
// database is opened. The replaced one goes to <state>/backups. It can be repeated after a crash.
func ApplyPending(stateDir, dbName string, log *slog.Logger) error {
	pend := filepath.Join(stateDir, pendingDir)
	if _, err := os.Stat(filepath.Join(pend, "ready")); err != nil {
		os.RemoveAll(pend)
		return nil
	}
	dst, src := filepath.Join(stateDir, dbName), filepath.Join(pend, stageDB)
	keep := filepath.Join(stateDir, "backups")
	if err := os.MkdirAll(keep, 0o700); err != nil {
		return err
	}
	base := filepath.Join(keep, beforePrefix+time.Now().UTC().Format("20060102T150405Z"))
	if _, err := os.Stat(src); err == nil {
		for _, x := range []string{"-wal", "-shm", ""} { // the main file last: without it nothing is left to move
			if err := os.Rename(dst+x, base+".db"+x); err != nil && !errors.Is(err, os.ErrNotExist) {
				return err
			}
		}
		if err := os.Rename(src, dst); err != nil {
			return err
		}
	}
	if k := filepath.Join(pend, stageKey); fileExists(k) {
		cur := filepath.Join(stateDir, "secret.key")
		if err := os.Rename(cur, base+".key"); err != nil && !errors.Is(err, os.ErrNotExist) {
			return err
		}
		if err := os.Rename(k, cur); err != nil {
			return err
		}
	}
	log.Info("restored database put in place", "previous", base+".db")
	pruneReplaced(keep, 3)
	return os.RemoveAll(pend)
}

func fileExists(p string) bool { _, err := os.Stat(p); return err == nil }

func pruneReplaced(dir string, keep int) {
	m, _ := filepath.Glob(filepath.Join(dir, beforePrefix+"*.db"))
	sort.Strings(m)
	for i := 0; i < len(m)-keep; i++ {
		for _, x := range []string{"", "-wal", "-shm"} {
			os.Remove(m[i] + x)
		}
		os.Remove(strings.TrimSuffix(m[i], ".db") + ".key")
	}
}
