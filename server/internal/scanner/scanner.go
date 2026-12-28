// Package scanner keeps the media index in sync with the filesystem:
// full scans, directory scans, move detection and the recursive watcher.
package scanner

import (
	"context"
	"database/sql"
	"log/slog"
	"os"
	"path/filepath"
	"sort"
	"strconv"
	"strings"
	"sync"
	"sync/atomic"
	"time"

	"photorack/internal/db"
	"photorack/internal/library"
	"photorack/internal/media"
	"photorack/internal/vfs"
)

const stableAfter = 2 * time.Second

// Guard protects the index against an unavailable or replaced library (see internal/storage).
// A nil Guard allows everything.
type Guard interface {
	// Refresh re-verifies the library identity; false = storage unavailable, do nothing.
	Refresh(ctx context.Context) bool
	// Blocked is the cached "storage unavailable" state.
	Blocked() bool
	// AllowRemovals decides whether a scan may remove `removed` of `total` indexed files.
	AllowRemovals(removed, total int) bool
}

// Scanner indexes the data directory.
type Scanner struct {
	Guard Guard

	DB   *db.DB
	Res  *vfs.Resolver
	Lib  *library.Lib
	Log  *slog.Logger
	Root string

	// ThumbExists reports whether a small thumbnail already exists for a fingerprint.
	ThumbExists func(fp string) bool
	// OnChange is called with the real relative directories whose contents changed.
	OnChange func(dirs []string)
	// Wake nudges background workers after new rows were created.
	Wake func()

	mu    sync.Mutex // serializes index writes
	stash map[string]stashed

	running      atomic.Bool
	lastFullAt   atomic.Int64
	lastDuration atomic.Int64

	w *watcher
}

type stashed struct {
	item library.Item
	at   time.Time
}

// New creates a scanner.
func New(d *db.DB, res *vfs.Resolver, log *slog.Logger) *Scanner {
	s := &Scanner{DB: d, Res: res, Lib: &library.Lib{DB: d}, Log: log, Root: res.Root, stash: map[string]stashed{}}
	var v string
	if err := d.R.QueryRow(`SELECT value FROM kv WHERE key='last_full_scan'`).Scan(&v); err == nil {
		if t, err := time.Parse(time.RFC3339, v); err == nil {
			s.lastFullAt.Store(t.Unix())
		}
	}
	if err := d.R.QueryRow(`SELECT value FROM kv WHERE key='last_scan_ms'`).Scan(&v); err == nil {
		var n int64
		for _, c := range v {
			if c >= '0' && c <= '9' {
				n = n*10 + int64(c-'0')
			}
		}
		s.lastDuration.Store(n)
	}
	return s
}

// Status returns scan state for the admin dashboard.
func (s *Scanner) Status() (running bool, lastFull time.Time, lastMs int64) {
	t := time.Time{}
	if u := s.lastFullAt.Load(); u > 0 {
		t = time.Unix(u, 0).UTC()
	}
	return s.running.Load(), t, s.lastDuration.Load()
}

type fileInfo struct {
	rel     string
	dir     string
	name    string
	ext     string
	size    int64
	mtimeNs int64
	id      int64 // existing row id for changed files
	fp      string
}

func (f *fileInfo) unstable(now time.Time) bool {
	return now.Sub(time.Unix(0, f.mtimeNs)) < stableAfter
}

type dirListing struct {
	files []fileInfo
	dirs  []string // names
}

func validEntryName(n string) bool {
	if vfs.IsIgnoredName(n) {
		return false
	}
	// Same rules as names created through the API (control chars, backslash, bidi overrides).
	return len(n) <= 255 && !vfs.HasBadChars(n)
}

// plausibleContent rejects files whose extension promises a video but whose content is not a
// recognised binary container (e.g. a DASH manifest or playlist renamed to .mp4). Such files
// must never reach ffmpeg.
func (s *Scanner) plausibleContent(path, ext string) bool {
	if media.Category(ext) != media.CatVideo {
		return true
	}
	_, err := media.VideoDemuxer(path)
	return err == nil
}

// vaultMarker marks the root directory of a vault (see internal/vault).
const vaultMarker = ".photorack-vault"

// legacyVaultMarker is the pre-rename descriptor name; a vault whose descriptor was not migrated
// yet must still never be indexed.
const legacyVaultMarker = ".photofolder-vault"

func (s *Scanner) isVaultRoot(rel string) bool {
	for _, m := range []string{vaultMarker, legacyVaultMarker} {
		if _, err := os.Lstat(filepath.Join(s.abs(rel), m)); err == nil {
			return true
		}
	}
	return false
}

// insideVault reports whether a strict ancestor of rel (within the personal space) is a vault.
func (s *Scanner) insideVault(rel string) bool {
	for p := rel; ; {
		i := strings.LastIndexByte(p, '/')
		if i < 0 {
			return false
		}
		p = p[:i]
		if !strings.Contains(p, "/") { // users/<name> and above are never vaults
			return false
		}
		if s.isVaultRoot(p) {
			return true
		}
	}
}

func (s *Scanner) abs(rel string) string { return filepath.Join(s.Root, filepath.FromSlash(rel)) }

// listDir reads a real directory. Symlinked directories are never followed; symlinked
// files are accepted only if they resolve inside the data root.
func (s *Scanner) listDir(rel string) (*dirListing, error) {
	entries, err := os.ReadDir(s.abs(rel))
	if err != nil {
		return nil, err
	}
	dl := &dirListing{}
	if s.isVaultRoot(rel) {
		return dl, nil // locked & encrypted folder: nothing inside is ever indexed
	}
	for _, e := range entries {
		name := e.Name()
		if strings.HasPrefix(name, ".pfv-exp-") || strings.HasPrefix(name, ".pfv-dec-") {
			// Plaintext partial of an interrupted vault export/decrypt: sweep stale ones.
			if info, err := e.Info(); err == nil && info.Mode().IsRegular() && time.Since(info.ModTime()) > time.Hour {
				os.Remove(filepath.Join(s.abs(rel), name))
			}
			continue
		}
		if !validEntryName(name) {
			continue
		}
		child := rel + "/" + name
		if rel == "" {
			child = name
		}
		typ := e.Type()
		if typ&os.ModeSymlink != 0 {
			// A symlinked file is only accepted when it points to a file in the very same folder:
			// that guarantees the same permission root and the same effective ACL as the link.
			res, err := filepath.EvalSymlinks(s.abs(child))
			dirReal, derr := filepath.EvalSymlinks(s.abs(rel))
			if err != nil || derr != nil || filepath.Dir(res) != dirReal {
				continue
			}
			st, err := os.Stat(res)
			if err != nil || !st.Mode().IsRegular() || !media.Supported(name) || !s.plausibleContent(res, media.ExtOf(name)) {
				continue
			}
			dl.files = append(dl.files, fileInfo{rel: child, dir: rel, name: name, ext: media.ExtOf(name), size: st.Size(), mtimeNs: st.ModTime().UnixNano()})
			continue
		}
		if e.IsDir() {
			dl.dirs = append(dl.dirs, name)
			continue
		}
		if !typ.IsRegular() || !media.Supported(name) {
			continue
		}
		info, err := e.Info()
		if err != nil || !s.plausibleContent(s.abs(child), media.ExtOf(name)) {
			continue
		}
		dl.files = append(dl.files, fileInfo{rel: child, dir: rel, name: name, ext: media.ExtOf(name), size: info.Size(), mtimeNs: info.ModTime().UnixNano()})
	}
	return dl, nil
}

type dbRef struct {
	id      int64
	path    string
	dir     string
	size    int64
	mtimeNs int64
	fp      string
}

// SyncDir synchronizes one directory (non-recursive). force ignores the
// "file still being written" rule (used for API-initiated writes).
// It returns true when some file looked unstable and a retry is advisable.
func (s *Scanner) SyncDir(ctx context.Context, rel string, force bool) (retry bool, err error) {
	if s.Guard != nil && s.Guard.Blocked() {
		return false, nil
	}
	if !s.indexable(ctx, rel) {
		return false, nil
	}
	dl, err := s.listDir(rel)
	if err != nil {
		if os.IsNotExist(err) {
			return false, s.purge(ctx, rel)
		}
		return false, err
	}
	rows, err := s.DB.R.QueryContext(ctx, `SELECT id,path,dir,size,mtime_ns,fp FROM media WHERE dir=?`, rel)
	if err != nil {
		return false, err
	}
	have := map[string]dbRef{}
	for rows.Next() {
		var r dbRef
		if err := rows.Scan(&r.id, &r.path, &r.dir, &r.size, &r.mtimeNs, &r.fp); err != nil {
			rows.Close()
			return false, err
		}
		have[r.path] = r
	}
	rows.Close()
	now := time.Now()
	var added, changed []fileInfo
	seen := map[string]bool{}
	for _, f := range dl.files {
		seen[f.rel] = true
		r, ok := have[f.rel]
		if ok && r.size == f.size && r.mtimeNs == f.mtimeNs {
			continue
		}
		if !force && f.unstable(now) {
			retry = true
			continue
		}
		if ok {
			f.id = r.id
			changed = append(changed, f)
		} else {
			added = append(added, f)
		}
	}
	var removed []dbRef
	for p, r := range have {
		if !seen[p] {
			removed = append(removed, r)
		}
	}
	if err := s.apply(ctx, added, changed, removed, true); err != nil {
		return retry, err
	}
	return retry, nil
}

// SyncTree synchronizes a directory and everything below it.
func (s *Scanner) SyncTree(ctx context.Context, rel string, force bool) error {
	var err error
	var walk func(r string) error
	walk = func(r string) error {
		if ctx.Err() != nil {
			return ctx.Err()
		}
		if _, e := s.SyncDir(ctx, r, force); e != nil && !os.IsNotExist(e) {
			return e
		}
		dl, e := s.listDir(r)
		if e != nil {
			return nil
		}
		for _, d := range dl.dirs {
			if e := walk(r + "/" + d); e != nil {
				return e
			}
		}
		return nil
	}
	err = walk(rel)
	if s.w != nil {
		s.w.addTree(rel)
	}
	return err
}

// IndexFile (re)indexes a single file path immediately and returns its row id.
func (s *Scanner) IndexFile(ctx context.Context, rel string) (int64, error) {
	dir := rel[:strings.LastIndexByte(rel, '/')]
	if _, err := s.SyncDir(ctx, dir, true); err != nil {
		return 0, err
	}
	var id int64
	err := s.DB.R.QueryRowContext(ctx, `SELECT id FROM media WHERE path=?`, rel).Scan(&id)
	return id, err
}

// ContentRestored records that a file got its original bytes back (its place, blanked out on the
// phone): the same picture with another fingerprint. The row keeps its id and the faces found in
// it; only the metadata is read again.
func (s *Scanner) ContentRestored(ctx context.Context, id int64, oldFP, fp, sum string) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	return s.DB.Tx(ctx, func(tx *sql.Tx) error {
		if _, err := tx.ExecContext(ctx, `UPDATE media SET fp=?, sha1=?, meta_state=0 WHERE id=?`, fp, sum, id); err != nil {
			return err
		}
		for _, t := range []string{"faces", "face_scans"} {
			if _, err := tx.ExecContext(ctx, `UPDATE `+t+` SET fp=? WHERE media_id=? AND fp=?`, fp, id, oldFP); err != nil {
				return err
			}
		}
		return nil
	})
}

func (s *Scanner) purge(ctx context.Context, rel string) error {
	return s.removePrefix(ctx, rel)
}

// RemovePath deletes index rows for a file or a whole directory tree.
func (s *Scanner) RemovePath(ctx context.Context, rel string) error {
	return s.removePrefix(ctx, rel)
}

func (s *Scanner) removePrefix(ctx context.Context, rel string) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	items, err := s.Lib.List(ctx, library.Filter{}, library.Query{Where: "m.path = ? OR (m.path >= ? AND m.path < ?)", Args: []any{rel, rel + "/", rel + "0"}, NoFilter: true})
	if err != nil {
		return err
	}
	if len(items) == 0 {
		return nil
	}
	dirs := map[string]bool{}
	for _, it := range items {
		s.stash[it.FP+":"+itoa(it.Size)] = stashed{item: it, at: time.Now()}
		dirs[it.Dir] = true
	}
	err = s.DB.Tx(ctx, func(tx *sql.Tx) error {
		_, err := tx.ExecContext(ctx, `DELETE FROM media WHERE path = ? OR (path >= ? AND path < ?)`, rel, rel+"/", rel+"0")
		return err
	})
	if err == nil {
		s.emit(dirs)
	}
	return err
}

// RenamePath updates index rows after a file or directory was renamed/moved on disk,
// preserving ids (favorites, thumbnails, metadata).
func (s *Scanner) RenamePath(ctx context.Context, oldRel, newRel string) error {
	return s.RenamePathWith(ctx, oldRel, newRel, nil)
}

// RenamePathWith is RenamePath plus an optional callback that runs in the same
// transaction (used to rewrite ACL, share and link paths atomically).
func (s *Scanner) RenamePathWith(ctx context.Context, oldRel, newRel string, extra func(tx *sql.Tx) error) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	newDir := newRel[:strings.LastIndexByte(newRel, '/')]
	oldDir := oldRel[:strings.LastIndexByte(oldRel, '/')]
	name := newRel[strings.LastIndexByte(newRel, '/')+1:]
	renameRows := func(tx *sql.Tx) error {
		// File case.
		if media.Supported(name) {
			res, err := tx.ExecContext(ctx, `UPDATE media SET path=?, dir=?, name=?, stem=?, ext=?, category=? WHERE path=?`,
				newRel, newDir, name, media.StemOf(name), media.ExtOf(name), media.Category(media.ExtOf(name)), oldRel)
			if err != nil {
				return err
			}
			if n, _ := res.RowsAffected(); n > 0 {
				return nil
			}
		}
		// Directory case.
		_, err := tx.ExecContext(ctx, `UPDATE media SET path = ? || substr(path, ?), dir = CASE WHEN dir = ? THEN ? ELSE ? || substr(dir, ?) END
			WHERE path >= ? AND path < ?`,
			newRel, len(oldRel)+1, oldRel, newRel, newRel, len(oldRel)+1, oldRel+"/", oldRel+"0")
		return err
	}
	err := s.DB.Tx(ctx, func(tx *sql.Tx) error {
		if err := renameRows(tx); err != nil {
			return err
		}
		if extra != nil {
			return extra(tx)
		}
		return nil
	})
	if err == nil {
		s.emit(map[string]bool{oldDir: true, newDir: true})
	}
	return err
}

func itoa(n int64) string { return strconv.FormatInt(n, 10) }

func (s *Scanner) emit(dirs map[string]bool) {
	if s.OnChange == nil || len(dirs) == 0 {
		return
	}
	out := make([]string, 0, len(dirs))
	for d := range dirs {
		out = append(out, d)
	}
	sort.Strings(out)
	s.OnChange(out)
}

// apply writes the computed differences in batches.
// local=true enables stash handling (directory scans); full scans match globally.
func (s *Scanner) apply(ctx context.Context, added, changed []fileInfo, removed []dbRef, local bool) error {
	if len(added) == 0 && len(changed) == 0 && len(removed) == 0 {
		return nil
	}
	// Fingerprints, computed in parallel without holding the write lock.
	all := make([]*fileInfo, 0, len(added)+len(changed))
	for i := range added {
		all = append(all, &added[i])
	}
	for i := range changed {
		all = append(all, &changed[i])
	}
	var wg sync.WaitGroup
	sem := make(chan struct{}, 4)
	for _, f := range all {
		wg.Add(1)
		sem <- struct{}{}
		go func(f *fileInfo) {
			defer wg.Done()
			defer func() { <-sem }()
			fp, err := media.Fingerprint(s.abs(f.rel), f.size)
			if err != nil {
				fp = ""
			}
			f.fp = fp
		}(f)
	}
	wg.Wait()
	if ctx.Err() != nil {
		return ctx.Err()
	}

	s.mu.Lock()
	defer s.mu.Unlock()
	dirs := map[string]bool{}
	now := time.Now().Unix()

	// Match removed rows against added files (renames/moves).
	byFP := map[string][]int{}
	for i, r := range removed {
		if r.fp != "" {
			byFP[r.fp+":"+itoa(r.size)] = append(byFP[r.fp+":"+itoa(r.size)], i)
		}
	}
	usedRemoved := map[int]bool{}
	type move struct {
		f  fileInfo
		id int64
	}
	var moves []move
	var inserts []fileInfo
	var reinserts []struct {
		f    fileInfo
		item library.Item
	}
	for _, f := range added {
		if f.fp == "" {
			continue
		}
		key := f.fp + ":" + itoa(f.size)
		matched := false
		for _, i := range byFP[key] {
			if !usedRemoved[i] {
				usedRemoved[i] = true
				moves = append(moves, move{f, removed[i].id})
				dirs[removed[i].dir] = true
				matched = true
				break
			}
		}
		if matched {
			continue
		}
		if local {
			if st, ok := s.stash[key]; ok && time.Since(st.at) < 3*time.Minute {
				delete(s.stash, key)
				reinserts = append(reinserts, struct {
					f    fileInfo
					item library.Item
				}{f, st.item})
				continue
			}
			// Row elsewhere whose file vanished (the other half of a move seen first).
			if id, odir, ok := s.findVanished(ctx, f); ok {
				moves = append(moves, move{f, id})
				dirs[odir] = true
				continue
			}
		}
		inserts = append(inserts, f)
	}
	// Anything not matched in `added` with empty fp is inserted anyway.
	for _, f := range added {
		if f.fp == "" {
			inserts = append(inserts, f)
		}
	}
	var deletes []dbRef
	for i, r := range removed {
		if !usedRemoved[i] {
			deletes = append(deletes, r)
		}
	}
	// Remember deleted rows briefly so a move seen in two halves keeps its id.
	if local && len(deletes) > 0 {
		ids := make([]any, len(deletes))
		for i, r := range deletes {
			ids[i] = r.id
		}
		for i := 0; i < len(ids); i += 400 {
			end := min(i+400, len(ids))
			items, err := s.Lib.List(ctx, library.Filter{}, library.Query{Where: "m.id IN (" + db.Placeholders(end-i) + ")", Args: ids[i:end], NoFilter: true})
			if err == nil {
				for _, it := range items {
					s.stash[it.FP+":"+itoa(it.Size)] = stashed{item: it, at: time.Now()}
				}
			}
		}
		for k, v := range s.stash {
			if time.Since(v.at) > 5*time.Minute {
				delete(s.stash, k)
			}
		}
	}

	const batch = 400
	// Run a function over slices in transactions of bounded size.
	txn := func(n int, fn func(tx *sql.Tx, lo, hi int) error) error {
		for lo := 0; lo < n; lo += batch {
			hi := min(lo+batch, n)
			if err := s.DB.Tx(ctx, func(tx *sql.Tx) error { return fn(tx, lo, hi) }); err != nil {
				return err
			}
		}
		return nil
	}
	if err := txn(len(deletes), func(tx *sql.Tx, lo, hi int) error {
		for _, r := range deletes[lo:hi] {
			if _, err := tx.ExecContext(ctx, `DELETE FROM media WHERE id=? AND path=?`, r.id, r.path); err != nil {
				return err
			}
			dirs[r.dir] = true
		}
		return nil
	}); err != nil {
		return err
	}
	if err := txn(len(moves), func(tx *sql.Tx, lo, hi int) error {
		for _, m := range moves[lo:hi] {
			f := m.f
			if _, err := tx.ExecContext(ctx, `UPDATE media SET path=?, dir=?, name=?, stem=?, ext=?, category=?, size=?, mtime_ns=?, fp=? WHERE id=?`,
				f.rel, f.dir, f.name, media.StemOf(f.name), f.ext, media.Category(f.ext), f.size, f.mtimeNs, f.fp, m.id); err != nil {
				return err
			}
			dirs[f.dir] = true
		}
		return nil
	}); err != nil {
		return err
	}
	if err := txn(len(reinserts), func(tx *sql.Tx, lo, hi int) error {
		for _, ri := range reinserts[lo:hi] {
			it := ri.item
			f := ri.f
			it.Path, it.Dir, it.Name, it.Stem, it.Ext, it.Category = f.rel, f.dir, f.name, media.StemOf(f.name), f.ext, media.Category(f.ext)
			it.Size, it.MtimeNs = f.size, f.mtimeNs
			if err := insertItem(ctx, tx, &it, true); err != nil {
				return err
			}
			dirs[f.dir] = true
		}
		return nil
	}); err != nil {
		return err
	}
	woke := false
	if err := txn(len(inserts), func(tx *sql.Tx, lo, hi int) error {
		for _, f := range inserts[lo:hi] {
			it := newItem(f, now)
			if f.fp != "" && s.ThumbExists != nil && s.ThumbExists(f.fp) {
				it.ThumbState = 1
			}
			if err := insertItem(ctx, tx, &it, false); err != nil {
				return err
			}
			dirs[f.dir] = true
			woke = true
		}
		return nil
	}); err != nil {
		return err
	}
	if err := txn(len(changed), func(tx *sql.Tx, lo, hi int) error {
		for _, f := range changed[lo:hi] {
			ts := 0
			if f.fp != "" && s.ThumbExists != nil && s.ThumbExists(f.fp) {
				ts = 1
			}
			if _, err := tx.ExecContext(ctx, `UPDATE media SET size=?, mtime_ns=?, fp=?, sha1=NULL, meta_state=0, thumb_state=?, taken_at=? WHERE id=?`,
				f.size, f.mtimeNs, f.fp, ts, f.mtimeNs/1e9, f.id); err != nil {
				return err
			}
			dirs[f.dir] = true
			woke = true
		}
		return nil
	}); err != nil {
		return err
	}
	s.emit(dirs)
	if woke && s.Wake != nil {
		s.Wake()
	}
	return nil
}

// findVanished looks for an indexed row with the same fingerprint whose file no longer exists.
func (s *Scanner) findVanished(ctx context.Context, f fileInfo) (int64, string, bool) {
	rows, err := s.DB.R.QueryContext(ctx, `SELECT id, path, dir FROM media WHERE fp=? AND size=? AND path<>? LIMIT 5`, f.fp, f.size, f.rel)
	if err != nil {
		return 0, "", false
	}
	defer rows.Close()
	for rows.Next() {
		var id int64
		var p, d string
		if rows.Scan(&id, &p, &d) != nil {
			continue
		}
		if _, err := os.Lstat(s.abs(p)); os.IsNotExist(err) {
			return id, d, true
		}
	}
	return 0, "", false
}

func newItem(f fileInfo, now int64) library.Item {
	return library.Item{
		Path: f.rel, Dir: f.dir, Name: f.name, Stem: media.StemOf(f.name), Ext: f.ext, Category: media.Category(f.ext),
		Size: f.size, MtimeNs: f.mtimeNs, FP: f.fp, TakenAt: f.mtimeNs / 1e9,
	}
}

func insertItem(ctx context.Context, tx *sql.Tx, it *library.Item, withMeta bool) error {
	if withMeta {
		_, err := tx.ExecContext(ctx, `INSERT OR REPLACE INTO media(id,path,dir,name,stem,ext,category,size,mtime_ns,fp,sha1,width,height,duration_ms,taken_at,make,model,lens,iso,exposure,fnumber,focal,lat,lon,vcodec,acodec,orientation,meta_state,thumb_state,created_at)
			VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,strftime('%s','now'))`,
			it.ID, it.Path, it.Dir, it.Name, it.Stem, it.Ext, it.Category, it.Size, it.MtimeNs, it.FP, it.SHA1, it.Width, it.Height, it.DurationMs,
			it.TakenAt, it.Make, it.Model, it.Lens, it.ISO, it.Exposure, it.FNumber, it.Focal, it.Lat, it.Lon, it.VCodec, it.ACodec, it.Orientation,
			it.MetaState, it.ThumbState)
		return err
	}
	_, err := tx.ExecContext(ctx, `INSERT INTO media(path,dir,name,stem,ext,category,size,mtime_ns,fp,taken_at,meta_state,thumb_state,created_at)
		VALUES(?,?,?,?,?,?,?,?,?,?,0,?,strftime('%s','now'))
		ON CONFLICT(path) DO UPDATE SET size=excluded.size, mtime_ns=excluded.mtime_ns, fp=excluded.fp, sha1=NULL, meta_state=0, thumb_state=excluded.thumb_state`,
		it.Path, it.Dir, it.Name, it.Stem, it.Ext, it.Category, it.Size, it.MtimeNs, it.FP, it.TakenAt, it.ThumbState)
	return err
}
