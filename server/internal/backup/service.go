package backup

import (
	"context"
	"database/sql"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"log/slog"
	"net"
	"net/url"
	"os"
	"path/filepath"
	"strconv"
	"strings"
	"sync"
	"syscall"
	"time"

	"photorack/internal/db"
	"photorack/internal/egress"
	"photorack/internal/vfs"
)

const stageSuffix = "/backup/stage"

// Files of the stage directory.
const (
	stageDB       = "photorack.db"
	stageKey      = "secret.key"
	stageManifest = "manifest.json"
)

type manifest struct {
	App       string `json:"app"`
	Version   string `json:"version"`
	Schema    int    `json:"schema"`
	CreatedAt string `json:"createdAt"`
	Photos    bool   `json:"photos"`
	Vaults    bool   `json:"vaults"`
}

// Service runs the backup tasks.
type Service struct {
	DB         *db.DB
	Log        *slog.Logger
	Key        []byte // server key
	KeyFromEnv bool   // the key is set in the environment: a restored key file would be ignored
	DBPath     string
	DataDir    string // resolved library root
	StateDir   string
	FolderRoot string // where KindFolder repositories live (a mount)
	Restic     string // "" = not installed
	Self       string // this program, for `sftp-pipe`
	Proxy      string // egress proxy, "" = direct
	Version    string

	// Blocked reports storage safe mode: the library is not the real one.
	Blocked func() bool
	// Rescan indexes the library now and waits for it.
	Rescan func(ctx context.Context) error
	// Merged is called after a merge changed the database.
	Merged func()
	// Restart stops the server and starts it again, which puts a prepared database in place.
	Restart func()
	// Failed is told about scheduled backups that failed.
	Failed func(task string)

	now0 func() time.Time // test hook

	keyMu sync.Mutex
	mu    sync.Mutex
	cur   *current
	wg    sync.WaitGroup
	base  context.Context

	restarting bool // the restored database waits for the restart: writes would be lost
}

type current struct {
	run        Run
	task       string
	phase      string
	percent    float64
	meter      meter
	fixed      bool // cannot be cancelled any more
	exclusive  bool // nobody else may change the library
	cancel     context.CancelFunc
	userCancel bool
}

// Current is the run in progress.
type Current struct {
	Run
	Phase       string  `json:"phase"`
	Percent     float64 `json:"percent"`
	Done        int64   `json:"done"`        // bytes gone through so far
	Total       int64   `json:"total"`       // bytes in all, grows while the files are still being counted
	Speed       int64   `json:"speed"`       // bytes per second lately, 0 = not known
	SecondsLeft int64   `json:"secondsLeft"` // 0 = not known
	Cancelable  bool    `json:"cancelable"`
}

func (s *Service) now() time.Time {
	if s.now0 != nil {
		return s.now0()
	}
	return time.Now()
}

func (s *Service) dir() string { return filepath.Join(s.StateDir, "backup") }

// Init prepares the service; call it before anything else.
func (s *Service) Init() {
	s.base = context.Background()
	if s.Log == nil {
		s.Log = slog.New(slog.DiscardHandler)
	}
	// Leftovers of a run that was cut off.
	for _, d := range []string{"stage", "restore", "tmp"} {
		os.RemoveAll(filepath.Join(s.dir(), d))
	}
	s.DB.W.Exec(`UPDATE backup_runs SET status=?, error='interrupted: the server stopped', finished_at=? WHERE status=?`, StatusFailed, s.now().Unix(), StatusRunning)
}

// Run starts due tasks until ctx ends, then stops the run in progress and waits for it.
func (s *Service) Run(ctx context.Context) {
	s.mu.Lock()
	s.base = ctx
	s.mu.Unlock()
	defer s.wg.Wait()
	t := time.NewTimer(5 * time.Minute) // let the start-up scan have the disks first
	defer t.Stop()
	for {
		select {
		case <-ctx.Done():
			return
		case <-t.C:
		}
		s.tick(ctx)
		t.Reset(time.Minute)
	}
}

// tick starts the first task that is due. A run missed while the server was off is made up for.
func (s *Service) tick(ctx context.Context) {
	if s.Restic == "" || s.Running() != nil {
		return
	}
	tasks, err := s.Tasks(ctx)
	if err != nil {
		s.Log.Error("backup: cannot read the tasks", "err", err)
		return
	}
	for _, t := range tasks {
		if t.Enabled && !s.dueAt(ctx, t).After(s.now()) {
			if _, err := s.StartBackup(ctx, t.ID, true); err != nil {
				s.Log.Error("backup: cannot start", "task", t.Name, "err", err)
			}
			return
		}
	}
}

func (s *Service) dueAt(ctx context.Context, t *Task) time.Time {
	last := t.createdAt
	var v sql.NullInt64
	s.DB.R.QueryRowContext(ctx, `SELECT MAX(started_at) FROM backup_runs WHERE task_id=? AND scheduled=1`, t.ID).Scan(&v)
	return t.NextRun(time.Unix(max(last, v.Int64), 0).In(s.now().Location()))
}

// Next is when t runs next; zero when it is off.
func (s *Service) Next(ctx context.Context, t *Task) time.Time {
	if !t.Enabled {
		return time.Time{}
	}
	d := s.dueAt(ctx, t)
	if n := s.now(); d.Before(n) {
		return n
	}
	return d
}

// Running returns the run in progress, nil when idle.
func (s *Service) Running() *Current {
	s.mu.Lock()
	defer s.mu.Unlock()
	if s.cur == nil {
		return nil
	}
	c := &Current{Run: s.cur.run, Phase: s.cur.phase, Percent: s.cur.percent, Cancelable: !s.cur.fixed, Done: s.cur.meter.done, Total: s.cur.meter.total}
	if c.Speed = s.cur.meter.speed(s.now()); c.Speed > 0 && c.Total > c.Done {
		c.SecondsLeft = (c.Total - c.Done) / c.Speed
	}
	return c
}

// Exclusive reports that a replacing restore is changing the library: writes must wait.
func (s *Service) Exclusive() bool {
	if s == nil {
		return false
	}
	s.mu.Lock()
	defer s.mu.Unlock()
	return s.restarting || (s.cur != nil && s.cur.exclusive)
}

// Restarting reports that a replacing restore is done and the server is about to start again.
func (s *Service) Restarting() bool {
	s.mu.Lock()
	defer s.mu.Unlock()
	return s.restarting
}

// Cancel stops the run in progress. It reports whether there was one that can be stopped.
func (s *Service) Cancel() bool {
	s.mu.Lock()
	defer s.mu.Unlock()
	if s.cur == nil || s.cur.fixed {
		return false
	}
	s.cur.userCancel = true
	s.cur.cancel()
	return true
}

func (s *Service) phase(name string) {
	s.mu.Lock()
	if s.cur != nil {
		s.cur.phase, s.cur.percent, s.cur.meter = name, 0, meter{}
	}
	s.mu.Unlock()
}

func (s *Service) progress(p progress) {
	s.mu.Lock()
	if s.cur != nil {
		s.cur.percent = p.Percent
		s.cur.meter.add(s.now(), p.Done+p.Written, p.Total)
	}
	s.mu.Unlock()
}

func (s *Service) flags(fixed, exclusive bool) {
	s.mu.Lock()
	s.cur.fixed, s.cur.exclusive = fixed, exclusive
	s.mu.Unlock()
}

// warnings collects what a run left out.
type warnings []string

func (w *warnings) add(format string, a ...any) {
	if len(*w) < 5 {
		*w = append(*w, fmt.Sprintf(format, a...))
	}
}

// start runs fn in the background as a run of t.
func (s *Service) start(t *Task, kind, snapshot string, scheduled bool, fn func(ctx context.Context, r *Run, w *warnings) error) (*Run, error) {
	if s.Restic == "" {
		return nil, ErrNoRestic
	}
	s.mu.Lock()
	defer s.mu.Unlock()
	if s.cur != nil {
		return nil, ErrBusy
	}
	if s.base.Err() != nil {
		return nil, s.base.Err()
	}
	run := Run{TaskID: t.ID, Kind: kind, Scheduled: scheduled, Status: StatusRunning, Snapshot: snapshot, Result: map[string]int64{}, StartedAt: s.now().UTC().Truncate(time.Second)}
	res, err := s.DB.W.Exec(`INSERT INTO backup_runs(task_id,kind,scheduled,status,snapshot,started_at) VALUES(?,?,?,?,?,?)`,
		t.ID, kind, scheduled, StatusRunning, snapshot, run.StartedAt.Unix())
	if err != nil {
		return nil, err
	}
	run.ID, _ = res.LastInsertId()
	ctx, cancel := context.WithCancel(s.base)
	c := &current{run: run, task: t.Name, phase: "prepare", cancel: cancel}
	s.cur = c
	s.wg.Add(1)
	go func() {
		defer s.wg.Done()
		defer cancel()
		r := run
		r.Result = map[string]int64{}
		var w warnings
		s.Log.Info("backup: started", "task", t.Name, "kind", kind)
		err := fn(ctx, &r, &w)
		s.mu.Lock()
		stopped := c.userCancel
		s.mu.Unlock()
		s.finish(&r, w, err, stopped)
		if r.Status == StatusFailed {
			s.Log.Error("backup: failed", "task", t.Name, "kind", kind, "err", err)
			if scheduled && s.Failed != nil {
				s.Failed(t.Name)
			}
		} else {
			s.Log.Info("backup: finished", "task", t.Name, "kind", kind, "status", r.Status, "result", r.Result, "note", r.Error)
		}
		s.mu.Lock()
		s.cur = nil
		s.restarting = kind == RunReplace && err == nil
		s.mu.Unlock()
		if kind == RunReplace && err == nil && s.Restart != nil {
			s.Restart()
		}
	}()
	return &run, nil
}

func (r *Run) finish(w warnings, err error, stopped bool, now time.Time) {
	r.Status = StatusOK
	switch {
	case err != nil && stopped:
		r.Status = StatusCancelled
	case err != nil:
		r.Status, r.Error = StatusFailed, err.Error()
		if errors.Is(err, context.Canceled) {
			r.Error = "interrupted: the server stopped"
		}
	case len(w) > 0:
		r.Status, r.Error = StatusWarning, strings.Join(w, "; ")
	}
	f := now.UTC().Truncate(time.Second)
	r.FinishedAt = &f
}

func (s *Service) finish(r *Run, w warnings, err error, stopped bool) {
	r.finish(w, err, stopped, s.now())
	if e := saveRun(s.DB.W, r); e != nil {
		s.Log.Error("backup: cannot store the result", "err", e)
	}
	s.DB.W.Exec(`DELETE FROM backup_runs WHERE task_id=? AND id NOT IN (SELECT id FROM backup_runs WHERE task_id=? ORDER BY id DESC LIMIT 200)`, r.TaskID, r.TaskID)
}

func saveRun(w interface {
	Exec(string, ...any) (sql.Result, error)
}, r *Run) error {
	b, _ := json.Marshal(r.Result)
	_, err := w.Exec(`UPDATE backup_runs SET status=?, snapshot=?, result=?, error=?, finished_at=? WHERE id=?`, r.Status, r.Snapshot, string(b), r.Error, r.FinishedAt.Unix(), r.ID)
	return err
}

// ---- backup ----

// StartBackup makes a snapshot of task id in the background.
func (s *Service) StartBackup(ctx context.Context, id int64, scheduled bool) (*Run, error) {
	t, err := s.Task(ctx, id)
	if err != nil {
		return nil, err
	}
	return s.start(t, RunBackup, "", scheduled, func(ctx context.Context, r *Run, w *warnings) error {
		rp, err := s.repo(t)
		if err != nil {
			return err
		}
		if err := s.snapshot(ctx, rp, t, r, w); err != nil {
			return err
		}
		s.phase("clean")
		rp.run(ctx, nil, "unlock") // locks left behind by a run that was cut off
		if err := rp.forget(ctx, t.KeepDaily, t.KeepWeekly, t.KeepMonthly); err != nil {
			if ctx.Err() != nil {
				return ctx.Err()
			}
			w.add("old versions could not be removed: %v", err)
		}
		return nil
	})
}

// snapshot copies the current state to rp and records the numbers in r.
func (s *Service) snapshot(ctx context.Context, rp *repo, t *Task, r *Run, w *warnings) error {
	s.phase("prepare")
	if t.Photos && s.Blocked != nil && s.Blocked() {
		// An unmounted library must not become the newest version and push out the good ones.
		return errors.New("the photo library is not available (storage safe mode)")
	}
	if err := s.ready(ctx, rp, t, true); err != nil {
		return err
	}
	stage := filepath.Join(s.dir(), "stage")
	defer os.RemoveAll(stage)
	if err := s.fillStage(ctx, stage, t); err != nil {
		return err
	}
	paths, excludes := []string{stage}, []string{}
	if t.Photos {
		paths = append(paths, s.DataDir)
		excludes = append(excludes, filepath.Join(s.DataDir, vfs.InternalDir))
		if !t.Vaults {
			vs, err := s.vaultPaths(ctx)
			if err != nil {
				return err
			}
			for _, v := range vs {
				excludes = append(excludes, filepath.Join(s.DataDir, filepath.FromSlash(v)))
			}
		}
	}
	s.phase("copy")
	sum, incomplete, err := rp.backup(ctx, paths, excludes, s.progress)
	if err != nil {
		return err
	}
	if incomplete {
		w.add("some files could not be read and are missing from this version")
	}
	r.Snapshot = sum.SnapshotID
	r.Result["files"], r.Result["bytes"], r.Result["added"] = sum.TotalFiles, sum.TotalBytes, sum.DataAdded
	r.Result["new"], r.Result["changed"] = sum.FilesNew, sum.FilesChg
	return nil
}

func (s *Service) fillStage(ctx context.Context, stage string, t *Task) error {
	os.RemoveAll(stage)
	if err := os.MkdirAll(stage, 0o700); err != nil {
		return err
	}
	if err := db.BackupFile(ctx, s.DBPath, filepath.Join(stage, stageDB)); err != nil {
		return fmt.Errorf("copy the database: %w", err)
	}
	// The key goes along even when it is set in the environment: without it the two-factor
	// secrets in the database are lost.
	if err := os.WriteFile(filepath.Join(stage, stageKey), []byte(hex.EncodeToString(s.Key)+"\n"), 0o600); err != nil {
		return err
	}
	b, _ := json.Marshal(manifest{App: "PhotoRack", Version: s.Version, Schema: db.LatestSchema(), CreatedAt: s.now().UTC().Format(time.RFC3339), Photos: t.Photos, Vaults: t.Photos && t.Vaults})
	return os.WriteFile(filepath.Join(stage, stageManifest), b, 0o600)
}

func (s *Service) vaultPaths(ctx context.Context) ([]string, error) {
	rows, err := s.DB.R.QueryContext(ctx, `SELECT path FROM vaults`)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	var out []string
	for rows.Next() {
		var p string
		if err := rows.Scan(&p); err != nil {
			return nil, err
		}
		out = append(out, p)
	}
	return out, rows.Err()
}

// ready opens the repository; with create a missing one is set up.
func (s *Service) ready(ctx context.Context, rp *repo, t *Task, create bool) error {
	for _, d := range []string{rp.tmp, rp.cache} {
		if err := os.MkdirAll(d, 0o700); err != nil {
			return err
		}
	}
	if t.Kind == KindFolder {
		if err := s.CheckFolderRoot(); err != nil {
			return err
		}
	}
	err := rp.open(ctx)
	if errors.Is(err, ErrNoRepo) && create {
		if t.Kind == KindFolder {
			if err := os.MkdirAll(rp.url, 0o700); err != nil {
				return err
			}
		}
		err = rp.init(ctx)
	}
	return err
}

// CheckFolderRoot reports why folder backups cannot be written.
func (s *Service) CheckFolderRoot() error {
	st, err := os.Stat(s.FolderRoot)
	if err != nil || !st.IsDir() {
		return fmt.Errorf("the backup folder %s is not mounted (PHOTORACK_BACKUP_HOST_DIR)", s.FolderRoot)
	}
	f, err := os.CreateTemp(s.FolderRoot, ".photorack-write-test-*")
	if err != nil {
		if sameDevice(s.FolderRoot, filepath.Dir(s.FolderRoot)) {
			// The image has an empty folder of that name.
			return fmt.Errorf("nothing is mounted at %s: docker-compose.yml is older than 1.13.0, take the new one", s.FolderRoot)
		}
		return fmt.Errorf("the backup folder %s is not writable for the server's user (uid %d)", s.FolderRoot, os.Getuid())
	}
	f.Close()
	os.Remove(f.Name())
	return nil
}

func sameDevice(a, b string) bool {
	var x, y syscall.Stat_t
	return syscall.Stat(a, &x) == nil && syscall.Stat(b, &y) == nil && x.Dev == y.Dev
}

// prepare is the first contact of a new task with its destination: it pins the SSH host key and
// opens or creates the repository.
func (s *Service) prepare(ctx context.Context, t *Task) (existing bool, err error) {
	if t.Kind == KindSFTP {
		key, _, err := s.sshKey()
		if err != nil {
			return false, err
		}
		g := t.Target
		c, seen, err := sshDial(ctx, s.Proxy, net.JoinHostPort(strings.Trim(g.Host, "[]"), strconv.Itoa(g.Port)), g.User, t.Secrets.SSHPassword, key, "")
		if err != nil {
			return false, err
		}
		c.Close()
		t.Target.HostKey = seen
	}
	if t.Kind == KindS3 { // restic would keep trying for minutes and hide the reason
		u, _ := url.Parse(t.Target.Endpoint)
		port := u.Port()
		if port == "" {
			port = map[string]string{"http": "80", "https": "443"}[u.Scheme]
		}
		c, err := egress.Dial(ctx, s.Proxy, net.JoinHostPort(u.Hostname(), port))
		if err != nil {
			return false, err
		}
		c.Close()
	}
	rp, err := s.repo(t)
	if err != nil {
		return false, err
	}
	rp.hasty = true
	err = s.ready(ctx, rp, t, false)
	if err == nil {
		return true, nil
	}
	if !errors.Is(err, ErrNoRepo) {
		return false, err
	}
	return false, s.ready(ctx, rp, t, true)
}

// Snapshots lists what can be restored from a task, newest first.
func (s *Service) Snapshots(ctx context.Context, id int64) ([]Snapshot, error) {
	if s.Restic == "" {
		return nil, ErrNoRestic
	}
	t, err := s.Task(ctx, id)
	if err != nil {
		return nil, err
	}
	rp, err := s.repo(t)
	if err != nil {
		return nil, err
	}
	rp.hasty = true
	if err := s.ready(ctx, rp, t, false); err != nil {
		return nil, err
	}
	return rp.snapshots(ctx)
}
