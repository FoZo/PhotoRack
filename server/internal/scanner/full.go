package scanner

import (
	"context"
	"os"
	"strings"
	"time"
)

// indexable reports whether files directly inside rel belong to the library:
// shared/..., or users/<existing user>/...
func (s *Scanner) indexable(ctx context.Context, rel string) bool {
	if rel == "shared" || strings.HasPrefix(rel, "shared/") {
		return true
	}
	if strings.HasPrefix(rel, "users/") {
		name := strings.SplitN(rel[len("users/"):], "/", 2)[0]
		var one int
		err := s.DB.R.QueryRowContext(ctx, `SELECT 1 FROM users WHERE username=?`, name).Scan(&one)
		return err == nil && !s.insideVault(rel)
	}
	return false
}

func (s *Scanner) userNames(ctx context.Context) ([]string, error) {
	rows, err := s.DB.R.QueryContext(ctx, `SELECT username FROM users`)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	var out []string
	for rows.Next() {
		var n string
		if err := rows.Scan(&n); err != nil {
			return nil, err
		}
		out = append(out, n)
	}
	return out, rows.Err()
}

// Roots returns the real directories that are scanned.
func (s *Scanner) Roots(ctx context.Context) []string {
	roots := []string{"shared"}
	names, _ := s.userNames(ctx)
	for _, n := range names {
		roots = append(roots, "users/"+n)
	}
	return roots
}

// FullScanWait is FullScan that first waits for a scan already running: files that appeared after
// that one passed by are indexed for sure when it returns.
func (s *Scanner) FullScanWait(ctx context.Context) error {
	for s.running.Load() {
		select {
		case <-ctx.Done():
			return ctx.Err()
		case <-time.After(200 * time.Millisecond):
		}
	}
	return s.FullScan(ctx)
}

// FullScan walks the whole library and reconciles the index.
func (s *Scanner) FullScan(ctx context.Context) error {
	if !s.running.CompareAndSwap(false, true) {
		return nil
	}
	defer s.running.Store(false)
	if s.Guard != nil && !s.Guard.Refresh(ctx) {
		s.Log.Error("full scan skipped: storage unavailable (safe mode); nothing is changed")
		return nil
	}
	start := time.Now()
	s.Log.Info("full scan started")

	rows, err := s.DB.R.QueryContext(ctx, `SELECT id,path,dir,size,mtime_ns,fp FROM media`)
	if err != nil {
		return err
	}
	have := map[string]dbRef{}
	for rows.Next() {
		var r dbRef
		if err := rows.Scan(&r.id, &r.path, &r.dir, &r.size, &r.mtimeNs, &r.fp); err != nil {
			rows.Close()
			return err
		}
		have[r.path] = r
	}
	rows.Close()

	seen := make(map[string]bool, len(have))
	var added, changed []fileInfo
	failedRoots := []string{}
	retryDirs := map[string]bool{}
	now := time.Now()
	var walk func(rel string) error
	walk = func(rel string) error {
		if err := ctx.Err(); err != nil {
			return err
		}
		dl, err := s.listDir(rel)
		if err != nil {
			return err
		}
		for _, f := range dl.files {
			seen[f.rel] = true
			r, ok := have[f.rel]
			if ok && r.size == f.size && r.mtimeNs == f.mtimeNs {
				continue
			}
			if f.unstable(now) {
				retryDirs[rel] = true
				continue
			}
			if ok {
				f.id = r.id
				changed = append(changed, f)
			} else {
				added = append(added, f)
			}
		}
		for _, d := range dl.dirs {
			if err := walk(rel + "/" + d); err != nil {
				if ctx.Err() != nil {
					return ctx.Err()
				}
				s.Log.Warn("scan: cannot read directory", "dir", rel+"/"+d, "err", err)
			}
		}
		return nil
	}
	for _, root := range s.Roots(ctx) {
		if err := walk(root); err != nil {
			if ctx.Err() != nil {
				return ctx.Err()
			}
			if !os.IsNotExist(err) {
				s.Log.Warn("scan: cannot read root", "root", root, "err", err)
			}
			failedRoots = append(failedRoots, root)
		}
	}
	var removed []dbRef
	for p, r := range have {
		if seen[p] {
			continue
		}
		skip := false
		for _, fr := range failedRoots {
			if p == fr || strings.HasPrefix(p, fr+"/") {
				skip = true
			}
		}
		if !skip {
			removed = append(removed, r)
		}
	}
	// Safety net: an unmounted data volume must never wipe the index.
	if len(seen) == 0 && len(have) > 0 {
		s.Log.Warn("scan found no files but index is not empty; skipping removals (is the data volume mounted?)")
		removed = nil
	}
	// Mass-removal guard: a scan that would drop most of the index waits for an administrator.
	removalsOK := true
	if s.Guard != nil {
		removalsOK = s.Guard.AllowRemovals(len(removed), len(have))
		if !removalsOK {
			removed = nil
		}
	}
	const chunk = 1000
	for i := 0; i < len(added) || i < len(changed); i += chunk {
		a := added[min(i, len(added)):min(i+chunk, len(added))]
		c := changed[min(i, len(changed)):min(i+chunk, len(changed))]
		if err := s.apply(ctx, a, c, nil, true); err != nil {
			return err
		}
	}
	if err := s.apply(ctx, nil, nil, removed, true); err != nil {
		return err
	}
	if removalsOK {
		s.gc(ctx)
	}
	dur := time.Since(start)
	s.lastFullAt.Store(time.Now().Unix())
	s.lastDuration.Store(dur.Milliseconds())
	s.DB.W.ExecContext(ctx, `INSERT OR REPLACE INTO kv(key,value) VALUES('last_full_scan', ?), ('last_scan_ms', ?)`,
		time.Now().UTC().Format(time.RFC3339), itoa(dur.Milliseconds()))
	if s.w != nil {
		for d := range retryDirs {
			s.w.schedule(d, 3*time.Second)
		}
	}
	s.Log.Info("full scan finished", "files", len(seen), "added", len(added), "changed", len(changed), "removed", len(removed), "ms", dur.Milliseconds())
	return nil
}

// gc removes rows that no longer make sense (favorites of deleted media).
func (s *Scanner) gc(ctx context.Context) {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.DB.W.ExecContext(ctx, `DELETE FROM favorites WHERE media_id NOT IN (SELECT id FROM media)`)
	s.pruneFolderFavorites(ctx)
}

// pruneFolderFavorites drops favorite folders and folder covers whose directory no longer
// exists on disk. A row is only pruned when the directory is definitely gone (ENOENT) while the
// library root itself is readable, so an unmounted data volume never wipes them.
func (s *Scanner) pruneFolderFavorites(ctx context.Context) {
	if st, err := os.Stat(s.Root); err != nil || !st.IsDir() {
		return
	}
	for _, table := range []string{"folder_favorites", "folder_covers"} {
		rows, err := s.DB.R.QueryContext(ctx, `SELECT DISTINCT path FROM `+table)
		if err != nil {
			continue
		}
		var gone []string
		for rows.Next() {
			var p string
			if rows.Scan(&p) != nil {
				continue
			}
			top := strings.SplitN(p, "/", 2)[0]
			if st, err := os.Stat(s.abs(top)); err != nil || !st.IsDir() {
				continue // the whole top-level space is unreadable: do not guess
			}
			if st, err := os.Stat(s.abs(p)); os.IsNotExist(err) || (err == nil && !st.IsDir()) {
				gone = append(gone, p)
			}
		}
		rows.Close()
		for _, p := range gone {
			s.DB.W.ExecContext(ctx, `DELETE FROM `+table+` WHERE path=?`, p)
		}
	}
}

// Run performs the initial scan, starts the watcher and repeats scans periodically.
func (s *Scanner) Run(ctx context.Context, interval time.Duration, rescan <-chan string) {
	if err := s.StartWatcher(ctx); err != nil {
		s.Log.Warn("watcher not started; relying on periodic scans", "err", err)
	}
	if err := s.FullScan(ctx); err != nil && ctx.Err() == nil {
		s.Log.Error("full scan failed", "err", err)
	}
	if interval <= 0 {
		interval = 30 * time.Minute
	}
	t := time.NewTicker(interval)
	defer t.Stop()
	for {
		select {
		case <-ctx.Done():
			return
		case <-t.C:
			if err := s.FullScan(ctx); err != nil && ctx.Err() == nil {
				s.Log.Error("full scan failed", "err", err)
			}
		case rel := <-rescan:
			if rel == "" {
				if err := s.FullScan(ctx); err != nil && ctx.Err() == nil {
					s.Log.Error("full scan failed", "err", err)
				}
			} else if err := s.SyncTree(ctx, rel, true); err != nil && ctx.Err() == nil {
				s.Log.Error("rescan failed", "path", rel, "err", err)
			}
		}
	}
}
