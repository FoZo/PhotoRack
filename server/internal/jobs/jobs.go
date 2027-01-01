// Package jobs runs the background workers: metadata extraction, thumbnails,
// content hashing and periodic maintenance. Work queues live in the database
// (state columns), so a restart or an external CLI rescan simply continues.
package jobs

import (
	"context"
	"database/sql"
	"log/slog"
	"os"
	"path/filepath"
	"strconv"
	"strings"
	"sync"
	"time"

	"photorack/internal/db"
	"photorack/internal/faces"
	"photorack/internal/geo"
	"photorack/internal/load"
	"photorack/internal/media"
)

// Workers is the background job runner.
type Workers struct {
	DB     *db.DB
	Tools  *media.Tools
	Exif   *media.ExifPool
	Thumbs *media.Thumbs
	Trans  *media.Transcoder
	Log    *slog.Logger
	Root   string // real data directory
	// Load limits background work (jobs at once, priority, hours); nil = one job, always.
	Load *load.Governor
	// Blocked reports storage safe mode: nothing may be purged then.
	Blocked  func() bool
	Pretrans bool
	// TrashDays is the auto purge age (0 = never).
	TrashDays int
	OnChange  func(dirs []string)
	// Geo stores the place of a media item at metadata time (nil = places disabled).
	Geo *geo.Service
	// Faces is nudged when new images may need detection (nil = faces disabled).
	Faces *faces.Service
	// SweepRaw removes decoded RAW images of files that are gone (nil = none are kept).
	SweepRaw func(keep func(fp string) bool)

	wake chan struct{}
}

// Init prepares internal channels; call before Run and before any Wake.
func (w *Workers) Init() { w.wake = make(chan struct{}, 1) }

// Wake nudges the workers.
func (w *Workers) Wake() {
	if w.wake == nil {
		return
	}
	select {
	case w.wake <- struct{}{}:
	default:
	}
}

// Queue counts pending work for the admin status.
func (w *Workers) Queue(ctx context.Context) (meta, thumbs, hash, transcode int) {
	w.DB.R.QueryRowContext(ctx, `SELECT COUNT(*) FROM media WHERE meta_state=0`).Scan(&meta)
	w.DB.R.QueryRowContext(ctx, `SELECT COUNT(*) FROM media WHERE thumb_state=0`).Scan(&thumbs)
	w.DB.R.QueryRowContext(ctx, `SELECT COUNT(*) FROM media WHERE sha1 IS NULL`).Scan(&hash)
	transcode = w.Trans.Active()
	return
}

// Run starts all loops and blocks until ctx is cancelled.
func (w *Workers) Run(ctx context.Context) {
	bg := load.Background(ctx)
	var wg sync.WaitGroup
	start := func(f func(context.Context)) {
		wg.Add(1)
		go func() { defer wg.Done(); f(bg) }()
	}
	start(w.metaLoop)
	start(w.thumbLoop)
	start(w.hashLoop)
	start(w.maintenanceLoop)
	start(w.videoPlaces)
	wg.Wait()
}

func (w *Workers) wait(ctx context.Context, d time.Duration) bool {
	t := time.NewTimer(d)
	defer t.Stop()
	select {
	case <-ctx.Done():
		return false
	case <-t.C:
	case <-w.wake:
	}
	return true
}

func (w *Workers) abs(rel string) string { return filepath.Join(w.Root, filepath.FromSlash(rel)) }

type metaJob struct {
	id       int64
	path     string
	dir      string
	ext      string
	category string
	mtimeNs  int64
}

func (w *Workers) metaLoop(ctx context.Context) {
	for w.Load.Wait(ctx) {
		n := w.metaBatch(ctx, nil)
		if ctx.Err() != nil {
			return
		}
		if n == 0 && !w.wait(ctx, 15*time.Second) {
			return
		}
	}
}

// MetaNow extracts metadata for specific ids immediately (used after API writes).
func (w *Workers) MetaNow(ctx context.Context, ids ...int64) { w.metaBatch(ctx, ids) }

func (w *Workers) metaBatch(ctx context.Context, ids []int64) int {
	q := `SELECT id,path,dir,ext,category,mtime_ns FROM media WHERE meta_state=0 ORDER BY id LIMIT 40`
	var qargs []any
	if len(ids) > 0 {
		q = `SELECT id,path,dir,ext,category,mtime_ns FROM media WHERE meta_state=0 AND id IN (` + db.Placeholders(len(ids)) + `)`
		for _, id := range ids {
			qargs = append(qargs, id)
		}
	}
	rows, err := w.DB.R.QueryContext(ctx, q, qargs...)
	if err != nil {
		return 0
	}
	var jobs []metaJob
	for rows.Next() {
		var j metaJob
		if rows.Scan(&j.id, &j.path, &j.dir, &j.ext, &j.category, &j.mtimeNs) == nil {
			jobs = append(jobs, j)
		}
	}
	rows.Close()
	if len(jobs) == 0 {
		return 0
	}
	paths := make([]string, len(jobs))
	for i, j := range jobs {
		paths[i] = w.abs(j.path)
	}
	var metas map[string]*media.Meta
	if w.Exif != nil {
		m, err := w.Exif.Read(ctx, paths)
		if err != nil {
			w.Log.Warn("exiftool batch failed", "err", err)
		}
		metas = m
	}
	type result struct {
		j     metaJob
		m     *media.Meta
		state int
	}
	results := make([]result, len(jobs))
	var wg sync.WaitGroup
	sem := make(chan struct{}, w.Load.Workers())
	for i, j := range jobs {
		wg.Add(1)
		sem <- struct{}{}
		go func(i int, j metaJob) {
			defer wg.Done()
			defer func() { <-sem }()
			m := metas[w.abs(j.path)]
			state := 1
			if m == nil {
				m = &media.Meta{}
				state = 2
			}
			if j.category == media.CatVideo {
				if err := media.ProbeVideo(ctx, w.Tools, w.abs(j.path), m); err != nil {
					if state == 2 || m.VCodec == "" {
						state = 2
					}
				} else {
					state = 1
				}
			}
			results[i] = result{j, m, state}
		}(i, j)
	}
	wg.Wait()
	if ctx.Err() != nil {
		return 0
	}
	dirs := map[string]bool{}
	err = w.DB.Tx(ctx, func(tx *sql.Tx) error {
		for _, r := range results {
			m := r.m
			var lat, lon any
			if m.Lat != nil {
				lat, lon = *m.Lat, *m.Lon
			}
			var taken any
			if m.TakenAt > 0 {
				taken = m.TakenAt
			}
			nz := func(s string) any {
				if s == "" {
					return nil
				}
				return s
			}
			nzi := func(n int64) any {
				if n <= 0 {
					return nil
				}
				return n
			}
			nzf := func(f float64) any {
				if f <= 0 {
					return nil
				}
				return f
			}
			// Only apply if the file was not replaced meanwhile (mtime guard).
			res, err := tx.ExecContext(ctx, `UPDATE media SET width=?, height=?, duration_ms=?, taken_at=COALESCE(?, taken_at), make=?, model=?, lens=?, iso=?, exposure=?,
				fnumber=?, focal=?, lat=?, lon=?, vcodec=?, acodec=?, orientation=?, meta_state=? WHERE id=? AND mtime_ns=? AND meta_state=0`,
				nzi(int64(m.Width)), nzi(int64(m.Height)), nzi(m.DurationMs), taken, nz(m.Make), nz(m.Model), nz(m.Lens), nzi(int64(m.ISO)), nz(m.Exposure),
				nzf(m.FNumber), nzf(m.Focal), lat, lon, nz(m.VCodec), nz(m.ACodec), nzi(int64(m.Orientation)), r.state, r.j.id, r.j.mtimeNs)
			if err != nil {
				return err
			}
			if w.Geo != nil {
				if n, _ := res.RowsAffected(); n > 0 {
					if err := w.Geo.Apply(ctx, tx, r.j.id, m.Lat, m.Lon); err != nil {
						return err
					}
				}
			}
			dirs[r.j.dir] = true
		}
		return nil
	})
	if err != nil {
		w.Log.Warn("metadata update failed", "err", err)
		return 0
	}
	if w.OnChange != nil {
		list := make([]string, 0, len(dirs))
		for d := range dirs {
			list = append(list, d)
		}
		w.OnChange(list)
	}
	w.Wake()
	w.Faces.Wake()
	if w.Pretrans {
		for _, r := range results {
			if r.j.category == media.CatVideo && r.m.VCodec != "" && !media.BrowserVideo(r.j.ext, r.m.VCodec, r.m.ACodec) {
				fp := ""
				w.DB.R.QueryRowContext(ctx, `SELECT fp FROM media WHERE id=?`, r.j.id).Scan(&fp)
				if fp != "" {
					w.Trans.Prepare(fp, w.abs(r.j.path), r.m.DurationMs)
				}
			}
		}
	}
	return len(jobs)
}

func (w *Workers) thumbLoop(ctx context.Context) {
	for w.Load.Wait(ctx) {
		rows, err := w.DB.R.QueryContext(ctx, `SELECT id,path,fp,ext,category,COALESCE(duration_ms,0) FROM media WHERE thumb_state=0 AND meta_state<>0 ORDER BY id LIMIT 60`)
		type tj struct {
			id         int64
			path, fp   string
			ext, cat   string
			durationMs int64
		}
		var jobs []tj
		if err == nil {
			for rows.Next() {
				var j tj
				if rows.Scan(&j.id, &j.path, &j.fp, &j.ext, &j.cat, &j.durationMs) == nil {
					jobs = append(jobs, j)
				}
			}
			rows.Close()
		}
		if len(jobs) == 0 {
			if !w.wait(ctx, 15*time.Second) {
				return
			}
			continue
		}
		var wg sync.WaitGroup
		sem := make(chan struct{}, w.Load.Workers())
		for _, j := range jobs {
			wg.Add(1)
			sem <- struct{}{}
			go func(j tj) {
				defer wg.Done()
				defer func() { <-sem }()
				state := 1
				if _, err := w.Thumbs.Ensure(ctx, j.fp, "sm", w.abs(j.path), j.ext, j.cat, j.durationMs); err != nil {
					if ctx.Err() != nil {
						return
					}
					if err == media.ErrBusy {
						return // only waited too long for a slot: the next round tries again
					}
					state = 2
					// Once per file (it is not tried again until it changes): the reason helps the admin.
					w.Log.Warn("thumbnail failed", "id", j.id, "path", j.path, "ext", j.ext, "category", j.cat, "err", err)
				}
				w.DB.W.ExecContext(ctx, `UPDATE media SET thumb_state=? WHERE id=? AND fp=?`, state, j.id, j.fp)
			}(j)
		}
		wg.Wait()
		if ctx.Err() != nil {
			return
		}
	}
}

func (w *Workers) hashLoop(ctx context.Context) {
	for w.Load.Wait(ctx) {
		var id, mtime int64
		var path string
		err := w.DB.R.QueryRowContext(ctx, `SELECT id,path,mtime_ns FROM media WHERE sha1 IS NULL ORDER BY id LIMIT 1`).Scan(&id, &path, &mtime)
		if err != nil {
			if !w.wait(ctx, 20*time.Second) {
				return
			}
			continue
		}
		sum, herr := media.SHA1File(ctx, w.abs(path))
		if ctx.Err() != nil {
			return
		}
		if herr != nil {
			// Unreadable or vanished: store a placeholder so the loop does not spin.
			sum = "unreadable"
			if !os.IsNotExist(herr) {
				w.Log.Debug("sha1 failed", "id", id, "err", herr)
			}
		}
		w.DB.W.ExecContext(ctx, `UPDATE media SET sha1=? WHERE id=? AND mtime_ns=?`, sum, id, mtime)
		// Low priority: small pause between files so hashing never starves other IO.
		select {
		case <-ctx.Done():
			return
		case <-time.After(5 * time.Millisecond):
		}
	}
}

// kvVideoPlaces is the id of the last video looked at by videoPlaces, or "done".
const kvVideoPlaces = "video_places_read"

// videoPlaces adds the place to videos indexed before 1.17.1, when it was not found in them. Only
// the place: everything else about them, such as a corrected date, stays.
func (w *Workers) videoPlaces(ctx context.Context) {
	var at string
	w.DB.R.QueryRowContext(ctx, `SELECT value FROM kv WHERE key=?`, kvVideoPlaces).Scan(&at)
	if at == "done" || w.Tools == nil || w.Tools.FFprobe == "" {
		return
	}
	last, _ := strconv.ParseInt(at, 10, 64)
	save := func(v string) {
		w.DB.W.ExecContext(ctx, `INSERT OR REPLACE INTO kv(key,value) VALUES(?,?)`, kvVideoPlaces, v)
	}
	found := 0
	for n := 1; w.Load.Wait(ctx); n++ {
		var id, mtime int64
		var path, dir string
		err := w.DB.R.QueryRowContext(ctx, `SELECT id,path,dir,mtime_ns FROM media WHERE id>? AND category=? AND lat IS NULL AND meta_state<>0 ORDER BY id LIMIT 1`,
			last, media.CatVideo).Scan(&id, &path, &dir, &mtime)
		if err == sql.ErrNoRows {
			save("done")
			w.Log.Info("places read from videos", "found", found)
			return
		}
		if err != nil {
			if !w.wait(ctx, time.Minute) {
				return
			}
			continue
		}
		last = id
		m := &media.Meta{}
		media.ProbeVideo(ctx, w.Tools, w.abs(path), m)
		if ctx.Err() != nil {
			return
		}
		if m.Lat != nil {
			if err := w.DB.Tx(ctx, func(tx *sql.Tx) error {
				res, err := tx.ExecContext(ctx, `UPDATE media SET lat=?, lon=? WHERE id=? AND mtime_ns=? AND lat IS NULL`, *m.Lat, *m.Lon, id, mtime)
				if err != nil {
					return err
				}
				if c, _ := res.RowsAffected(); c == 0 || w.Geo == nil {
					return nil
				}
				return w.Geo.Apply(ctx, tx, id, m.Lat, m.Lon)
			}); err != nil {
				w.Log.Warn("storing the place of a video failed", "id", id, "err", err)
			} else {
				found++
				if w.OnChange != nil {
					w.OnChange([]string{dir})
				}
			}
		}
		if n%50 == 0 {
			save(strconv.FormatInt(last, 10))
		}
	}
}

func (w *Workers) maintenanceLoop(ctx context.Context) {
	t := time.NewTicker(time.Hour)
	defer t.Stop()
	// First run shortly after start.
	first := time.After(2 * time.Minute)
	for {
		select {
		case <-ctx.Done():
			return
		case <-first:
		case <-t.C:
		}
		w.Maintain(ctx)
	}
}

// Maintain purges old trash, stale uploads, expired sessions and unused caches.
func (w *Workers) Maintain(ctx context.Context) {
	now := time.Now()
	w.DB.W.ExecContext(ctx, `DELETE FROM sessions WHERE expires_at < ?`, now.Unix())
	// Idle sessions (14 days web, 180 days mobile) can never be used again.
	w.DB.W.ExecContext(ctx, `DELETE FROM sessions WHERE (client='mobile' AND last_seen_at < ?) OR (client<>'mobile' AND last_seen_at < ?)`,
		now.Add(-180*24*time.Hour).Unix(), now.Add(-14*24*time.Hour).Unix())
	blocked := w.Blocked != nil && w.Blocked()
	// Album items whose media row is gone.
	w.DB.W.ExecContext(ctx, `DELETE FROM album_items WHERE media_id NOT IN (SELECT id FROM media)`)
	// Stale uploads (24h of inactivity).
	rows, err := w.DB.R.QueryContext(ctx, `SELECT id FROM uploads WHERE updated_at < ?`, now.Add(-24*time.Hour).Unix())
	if err == nil {
		var ids []string
		for rows.Next() {
			var id string
			if rows.Scan(&id) == nil {
				ids = append(ids, id)
			}
		}
		rows.Close()
		for _, id := range ids {
			os.Remove(filepath.Join(w.Root, ".photorack", "uploads", id+".part"))
			w.DB.W.ExecContext(ctx, `DELETE FROM uploads WHERE id=?`, id)
		}
	}
	// Trash.
	if w.TrashDays > 0 && !blocked {
		rows, err := w.DB.R.QueryContext(ctx, `SELECT id FROM trash WHERE deleted_at < ?`, now.Add(-time.Duration(w.TrashDays)*24*time.Hour).Unix())
		if err == nil {
			var ids []string
			for rows.Next() {
				var id string
				if rows.Scan(&id) == nil {
					ids = append(ids, id)
				}
			}
			rows.Close()
			for _, id := range ids {
				if validTrashID(id) {
					os.RemoveAll(filepath.Join(w.Root, ".photorack", "trash", id))
				}
				w.DB.W.ExecContext(ctx, `DELETE FROM trash WHERE id=?`, id)
			}
		}
	}
	// Thumbnail and transcode garbage collection.
	used := map[string]bool{}
	if rows, err := w.DB.R.QueryContext(ctx, `SELECT fp FROM media UNION SELECT fp FROM trash WHERE fp IS NOT NULL`); err == nil {
		for rows.Next() {
			var fp string
			if rows.Scan(&fp) == nil {
				used[fp] = true
			}
		}
		rows.Close()
		if len(used) > 0 {
			w.Thumbs.Walk(func(p, fp string, mod time.Time) {
				if !used[fp] && now.Sub(mod) > 24*time.Hour {
					os.Remove(p)
				}
			})
			w.Trans.Sweep(func(fp string) bool { return used[fp] })
			if w.SweepRaw != nil {
				w.SweepRaw(func(fp string) bool { return used[fp] })
			}
		}
	}
	// Orphan trash directories without a DB row (older than a day).
	if ents, err := os.ReadDir(filepath.Join(w.Root, ".photorack", "trash")); err == nil && !blocked {
		for _, e := range ents {
			var one int
			if w.DB.R.QueryRowContext(ctx, `SELECT 1 FROM trash WHERE id=?`, e.Name()).Scan(&one) == sql.ErrNoRows && validTrashID(e.Name()) {
				if info, err := e.Info(); err == nil && now.Sub(info.ModTime()) > 24*time.Hour {
					os.RemoveAll(filepath.Join(w.Root, ".photorack", "trash", e.Name()))
				}
			}
		}
	}
}

func validTrashID(id string) bool {
	return strings.HasPrefix(id, "t_") && !strings.ContainsAny(id, "/\\.")
}
