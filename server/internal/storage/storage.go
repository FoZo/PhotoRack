package storage

import (
	"context"
	"crypto/rand"
	"database/sql"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"log/slog"
	"os"
	"path/filepath"
	"strconv"
	"strings"
	"sync"
	"syscall"
	"time"

	"photorack/internal/db"
)

// Safe-mode reasons.
const (
	ReasonMarkerMissing    = "data_marker_missing"
	ReasonMarkerMismatch   = "data_marker_mismatch"
	ReasonMarkerUnreadable = "data_marker_unreadable"
	ReasonIndexNoLibrary   = "index_without_library"
)

// MinGuardItems is the smallest index size the mass-removal guard applies to: deleting one of
// three files is not an incident.
const MinGuardItems = 10

// CheckInterval is how often Run re-checks.
const CheckInterval = 5 * time.Minute

const confirmTTL = time.Hour

// Marker is the content of an instance.json identity file.
type Marker struct {
	App        string `json:"app"`
	InstanceID string `json:"instanceId"`
	CreatedAt  string `json:"createdAt"`
	Version    string `json:"version,omitempty"`
}

// Marker states.
const (
	MarkerOK         = "ok"
	MarkerMissing    = "missing"
	MarkerMismatch   = "mismatch"
	MarkerUnreadable = "unreadable"
)

// Warning is one finding of a check.
type Warning struct {
	Code     string `json:"code"`
	Severity string `json:"severity"` // "info" | "warning" | "error"
	Message  string `json:"message"`
}

// Volume describes the storage below one directory.
type Volume struct {
	Path              string  `json:"path"`
	MountPoint        string  `json:"mountPoint"`
	FSType            string  `json:"fsType"`
	Source            string  `json:"source"`
	ReadOnly          bool    `json:"readOnly"`
	Writable          bool    `json:"writable"`
	Persistence       string  `json:"persistence"`
	PersistenceReason *string `json:"persistenceReason"`
	FreeBytes         uint64  `json:"freeBytes"`
	TotalBytes        uint64  `json:"totalBytes"`
	FreePercent       float64 `json:"freePercent"`
	LowSpace          bool    `json:"lowSpace"`
}

// SafeMode is the "storage unavailable" state.
type SafeMode struct {
	Active  bool    `json:"active"`
	Reason  *string `json:"reason"`
	Message *string `json:"message"`
}

// GuardInfo describes a scan that was held back.
type GuardInfo struct {
	Removed int    `json:"removed"`
	Total   int    `json:"total"`
	Percent int    `json:"percent"`
	Since   string `json:"since"`
}

// Markers summarises the identity markers.
type Markers struct {
	DB    *string `json:"db"`
	Data  string  `json:"data"`
	State string  `json:"state"`
}

// Status is the result of a check (GET /admin/storage).
type Status struct {
	CheckedAt  string     `json:"checkedAt"`
	Level      string     `json:"level"` // ok | warning | error
	Container  bool       `json:"container"`
	InstanceID *string    `json:"instanceId"`
	SafeMode   SafeMode   `json:"safeMode"`
	ScanGuard  *GuardInfo `json:"scanGuard"`
	Markers    Markers    `json:"markers"`
	Data       Volume     `json:"data"`
	State      Volume     `json:"state"`
	Warnings   []Warning  `json:"warnings"`
}

// Config configures a Manager.
type Config struct {
	DataDir, StateDir string
	WarnFreePct       float64
	WarnFreeBytes     int64
	ScanMaxMissingPct int
	Version           string
	Log               *slog.Logger
}

// Manager runs the storage checks and gates the scanner.
type Manager struct {
	cfg Config
	db  *db.DB

	// OnRecover is called (in its own goroutine) when safe mode ends.
	OnRecover func()

	// Test hooks.
	mountinfoPath string
	container     func() bool

	mu     sync.Mutex // serializes checks
	smu    sync.RWMutex
	status Status
	safe   bool
}

// New creates a Manager. Call Check once before use.
func New(cfg Config, d *db.DB) *Manager {
	if cfg.Log == nil {
		cfg.Log = slog.Default()
	}
	return &Manager{cfg: cfg, db: d, mountinfoPath: "/proc/self/mountinfo", container: InContainer}
}

// ---- marker files ----

// DataMarkerPath is <data>/.photorack/instance.json.
func DataMarkerPath(dataDir string) string {
	return filepath.Join(dataDir, ".photorack", "instance.json")
}

// StateMarkerPath is <state>/instance.json.
func StateMarkerPath(stateDir string) string { return filepath.Join(stateDir, "instance.json") }

// ReadMarker reads an identity file.
func ReadMarker(path string) (Marker, string) {
	b, err := os.ReadFile(path)
	if err != nil {
		if os.IsNotExist(err) {
			return Marker{}, MarkerMissing
		}
		return Marker{}, MarkerUnreadable
	}
	var m Marker
	if json.Unmarshal(b, &m) != nil || len(m.InstanceID) < 16 || len(m.InstanceID) > 128 {
		return Marker{}, MarkerUnreadable
	}
	return m, MarkerOK
}

// WriteMarker writes an identity file atomically.
func WriteMarker(path, id, version string, perm os.FileMode) error {
	if err := os.MkdirAll(filepath.Dir(path), 0o755); err != nil {
		return err
	}
	b, _ := json.MarshalIndent(Marker{App: "PhotoRack", InstanceID: id, CreatedAt: time.Now().UTC().Format(time.RFC3339), Version: version}, "", "  ")
	tmp := path + ".tmp"
	if err := os.WriteFile(tmp, append(b, '\n'), perm); err != nil {
		return err
	}
	if err := os.Rename(tmp, path); err != nil {
		os.Remove(tmp)
		return err
	}
	return nil
}

func newID() string {
	b := make([]byte, 16)
	if _, err := rand.Read(b); err != nil {
		panic(err)
	}
	return hex.EncodeToString(b)
}

// NewDBError says why a missing database must not be re-created silently.
type NewDBError struct{ Msg string }

func (e *NewDBError) Error() string { return e.Msg }

// CheckNewDB runs before the database is opened. When the database file does not exist but an
// identity marker does, the state directory was most likely not mounted: creating a fresh empty
// database would orphan every user, share and album. Nothing is created in that case unless allow.
// On a first install (no markers) it returns nil.
func CheckNewDB(dataDir, stateDir, dbPath string, allow bool) error {
	if st, err := os.Stat(dbPath); err == nil && st.Size() > 0 {
		return nil
	}
	dm, ds := ReadMarker(DataMarkerPath(dataDir))
	sm, ss := ReadMarker(StateMarkerPath(stateDir))
	if ds != MarkerOK && ss != MarkerOK {
		return nil
	}
	if allow {
		return nil
	}
	var found []string
	if ds == MarkerOK {
		found = append(found, fmt.Sprintf("the photo library marker %s (instance %s)", DataMarkerPath(dataDir), dm.InstanceID))
	}
	if ss == MarkerOK {
		found = append(found, fmt.Sprintf("the state marker %s (instance %s)", StateMarkerPath(stateDir), sm.InstanceID))
	}
	return &NewDBError{Msg: fmt.Sprintf("the database %s does not exist, but this installation already existed: found %s.\n"+
		"Most likely the state volume/directory (%s) is not mounted, or the database file was deleted. Refusing to create a new empty "+
		"database, which would make every user, share, favorite and album disappear.\n"+
		"  - If the state volume should be there: fix the mount (in Docker Compose the named volume photorack-state on /state) and restart.\n"+
		"  - If you really want to start with an empty database for this library: set PHOTORACK_ALLOW_NEW_DB=true once, or run `photorack storage init-db`.",
		dbPath, strings.Join(found, " and "), stateDir)}
}

// ---- checks ----

func (m *Manager) kvGet(ctx context.Context, key string) string {
	var v string
	if err := m.db.R.QueryRowContext(ctx, `SELECT value FROM kv WHERE key=?`, key).Scan(&v); err != nil {
		return ""
	}
	return v
}

func (m *Manager) kvSet(ctx context.Context, key, val string) error {
	_, err := m.db.W.ExecContext(ctx, `INSERT OR REPLACE INTO kv(key,value) VALUES(?,?)`, key, val)
	return err
}

func (m *Manager) kvDel(ctx context.Context, key string) {
	m.db.W.ExecContext(ctx, `DELETE FROM kv WHERE key=?`, key)
}

// libraryPopulated reports whether the data directory has any user content: entries in shared/
// or inside any users/<name>/. (The directories themselves are created by the server.)
func libraryPopulated(dataDir string) bool {
	nonEmpty := func(dir string) bool {
		ents, err := os.ReadDir(dir)
		if err != nil {
			return false
		}
		for _, e := range ents {
			if !strings.HasPrefix(e.Name(), ".") {
				return true
			}
		}
		return false
	}
	if nonEmpty(filepath.Join(dataDir, "shared")) {
		return true
	}
	us, err := os.ReadDir(filepath.Join(dataDir, "users"))
	if err != nil {
		return false
	}
	for _, u := range us {
		if u.IsDir() && nonEmpty(filepath.Join(dataDir, "users", u.Name())) {
			return true
		}
	}
	return false
}

type identity struct {
	safe      bool
	reason    string
	message   string
	dbID      string
	dataState string
	stateSt   string
	warnings  []Warning
}

// reconcile compares the DB's instance id with both markers and writes missing markers on a
// first run.
func (m *Manager) reconcile(ctx context.Context) identity {
	var res identity
	dbID := m.kvGet(ctx, "instance_id")
	dm, ds := ReadMarker(DataMarkerPath(m.cfg.DataDir))
	sm, ss := ReadMarker(StateMarkerPath(m.cfg.StateDir))
	res.dataState, res.stateSt = ds, ss
	warn := func(code, sev, msg string) { res.warnings = append(res.warnings, Warning{code, sev, msg}) }
	setSafe := func(reason, msg string) { res.safe, res.reason, res.message = true, reason, msg }

	if dbID == "" {
		switch ds {
		case MarkerOK:
			// The library already has an identity and the database has none (database restored from a
			// release without markers, or a new database created on purpose): take the library's id.
			dbID = dm.InstanceID
			if err := m.kvSet(ctx, "instance_id", dbID); err != nil {
				warn("marker_write_failed", "warning", "cannot record the instance id in the database: "+err.Error())
				dbID = ""
			} else {
				m.cfg.Log.Info("storage: adopted the instance id of the library", "instanceId", dbID)
			}
		case MarkerMissing:
			var n int
			m.db.R.QueryRowContext(ctx, `SELECT count(*) FROM media`).Scan(&n)
			if n > 0 && !libraryPopulated(m.cfg.DataDir) {
				// Upgrade from a release without markers, and the library looks empty although the index is not.
				setSafe(ReasonIndexNoLibrary, fmt.Sprintf("The index lists %d media files but the library directory %s has no content. "+
					"The volume is probably not mounted. Nothing is deleted. Fix the mount, or run `photorack storage adopt` if the library really is empty.", n, m.cfg.DataDir))
				break
			}
			id := newID()
			if err := WriteMarker(DataMarkerPath(m.cfg.DataDir), id, m.cfg.Version, 0o644); err != nil {
				warn("marker_write_failed", "warning", "cannot write the library identity marker (read-only library?): "+err.Error())
				break
			}
			if err := m.kvSet(ctx, "instance_id", id); err != nil {
				warn("marker_write_failed", "warning", "cannot record the instance id in the database: "+err.Error())
				break
			}
			dbID = id
			m.cfg.Log.Info("storage: first run, identity markers created", "instanceId", id)
		default:
			setSafe(ReasonMarkerUnreadable, "The library identity marker "+DataMarkerPath(m.cfg.DataDir)+" cannot be read. Fix its permissions or run `photorack storage adopt`.")
		}
		res.dbID = dbID
		if dbID != "" {
			res.dataState = MarkerOK
			if _, st := ReadMarker(DataMarkerPath(m.cfg.DataDir)); st != MarkerOK && !res.safe {
				res.dataState = st
			}
		}
	} else {
		res.dbID = dbID
		switch ds {
		case MarkerOK:
			if dm.InstanceID != dbID {
				res.dataState = MarkerMismatch
				setSafe(ReasonMarkerMismatch, "The mounted library belongs to a different PhotoRack installation (marker "+dm.InstanceID+", this database expects "+dbID+"). "+
					"Another library was mounted by mistake? Mount the right one, or run `photorack storage adopt` to accept this library.")
			}
		case MarkerMissing:
			setSafe(ReasonMarkerMissing, "The identity marker of the library "+DataMarkerPath(m.cfg.DataDir)+" is missing although this installation had one. "+
				"The photo volume is probably not mounted (or was replaced). Nothing is deleted. Mount the library and restart, or run `photorack storage adopt` to accept the directory as it is.")
		default:
			setSafe(ReasonMarkerUnreadable, "The library identity marker "+DataMarkerPath(m.cfg.DataDir)+" cannot be read.")
		}
	}
	// State marker: the database is the authority.
	if res.dbID != "" {
		switch ss {
		case MarkerMissing:
			if err := WriteMarker(StateMarkerPath(m.cfg.StateDir), res.dbID, m.cfg.Version, 0o600); err == nil {
				res.stateSt = MarkerOK
			}
		case MarkerOK:
			if sm.InstanceID != res.dbID {
				res.stateSt = MarkerMismatch
				warn("state_marker_mismatch", "warning", "The state directory marker has a different instance id than the database ("+sm.InstanceID+" vs "+res.dbID+"). A database from another installation was placed here.")
			}
		}
	}
	return res
}

func (m *Manager) volume(path string, mounts []Mount, container bool, probeDir string) Volume {
	v := Volume{Path: path, Writable: true, Persistence: Unknown}
	real := path
	if r, err := filepath.EvalSymlinks(path); err == nil {
		real = r
	}
	if mt := FindMount(mounts, real); mt != nil {
		v.MountPoint, v.FSType, v.Source, v.ReadOnly = mt.MountPoint, mt.FSType, mt.Source, mt.ReadOnly
		var reason string
		v.Persistence, reason = classify(mt, container)
		if reason != "" {
			v.PersistenceReason = &reason
		}
	}
	var st syscall.Statfs_t
	if syscall.Statfs(path, &st) == nil {
		v.FreeBytes = uint64(st.Bavail) * uint64(st.Bsize)
		v.TotalBytes = uint64(st.Blocks) * uint64(st.Bsize)
		if v.TotalBytes > 0 {
			v.FreePercent = float64(v.FreeBytes) * 100 / float64(v.TotalBytes)
			v.FreePercent = float64(int(v.FreePercent*10)) / 10
		}
		v.LowSpace = v.TotalBytes > 0 && (v.FreePercent < m.cfg.WarnFreePct || int64(v.FreeBytes) < m.cfg.WarnFreeBytes)
	}
	if probeDir != "" {
		f, err := os.CreateTemp(probeDir, ".write-probe-*")
		if err != nil {
			v.Writable = false
			if errors.Is(err, syscall.EROFS) {
				v.ReadOnly = true
			}
		} else {
			f.Close()
			os.Remove(f.Name())
		}
	}
	return v
}

// Check runs all checks, updates the safe-mode state and returns the new status.
func (m *Manager) Check(ctx context.Context) Status {
	m.mu.Lock()
	defer m.mu.Unlock()
	id := m.reconcile(ctx)

	mounts, merr := readMountInfo(m.mountinfoPath)
	container := m.container()
	data := m.volume(m.cfg.DataDir, mounts, container, filepath.Join(m.cfg.DataDir, ".photorack"))
	state := m.volume(m.cfg.StateDir, mounts, container, m.cfg.StateDir)

	st := Status{CheckedAt: time.Now().UTC().Format(time.RFC3339), Container: container, Data: data, State: state, Warnings: id.warnings}
	if st.Warnings == nil {
		st.Warnings = []Warning{}
	}
	if id.dbID != "" {
		st.InstanceID = &id.dbID
		st.Markers.DB = &id.dbID
	}
	st.Markers.Data, st.Markers.State = id.dataState, id.stateSt
	add := func(code, sev, msg string) { st.Warnings = append(st.Warnings, Warning{code, sev, msg}) }

	if id.safe {
		r, msg := id.reason, id.message
		st.SafeMode = SafeMode{Active: true, Reason: &r, Message: &msg}
		add("safe_mode", "error", msg)
	}
	if merr != nil {
		add("mount_unknown", "info", "Cannot determine the mounts of this system ("+merr.Error()+"): persistence could not be verified.")
	}
	for _, vv := range []struct {
		name string
		v    Volume
		sev  string // severity of read-only / not writable
	}{{"data", data, "warning"}, {"state", state, "error"}} {
		v := vv.v
		if v.Persistence == NotPersistent {
			why := "the container's own writable layer"
			if v.PersistenceReason != nil && *v.PersistenceReason == "tmpfs" {
				why = "RAM-backed storage (tmpfs)"
			}
			add(vv.name+"_not_persistent", "error", fmt.Sprintf("%s (%s) is on %s: everything stored there is lost when the container is re-created or the machine restarts. Mount a host directory or a named volume there.", vv.name, v.Path, why))
		}
		switch {
		case v.ReadOnly:
			add(vv.name+"_read_only", vv.sev, fmt.Sprintf("%s (%s) is mounted read-only.", vv.name, v.Path))
		case !v.Writable:
			add(vv.name+"_not_writable", vv.sev, fmt.Sprintf("%s (%s) is not writable by the PhotoRack user.", vv.name, v.Path))
		}
		if v.LowSpace {
			add(vv.name+"_low_space", "warning", fmt.Sprintf("%s (%s) has little free space: %.1f%% (%d MiB) left.", vv.name, v.Path, v.FreePercent, v.FreeBytes>>20))
		}
	}
	if gi := m.guardInfo(ctx); gi != nil {
		st.ScanGuard = gi
		add("scan_guard", "warning", fmt.Sprintf("A scan would remove %d of %d indexed files (%d%%). Nothing was removed; confirm in the admin page or with `photorack storage confirm-scan` if that is intended.", gi.Removed, gi.Total, gi.Percent))
	}
	st.Level = "ok"
	for _, w := range st.Warnings {
		switch w.Severity {
		case "error":
			st.Level = "error"
		case "warning":
			if st.Level == "ok" {
				st.Level = "warning"
			}
		}
	}

	m.smu.Lock()
	was := m.safe
	m.safe = id.safe
	m.status = st
	m.smu.Unlock()
	switch {
	case id.safe && !was:
		m.cfg.Log.Error("STORAGE UNAVAILABLE: the library is in safe mode, scanning and all removals are suspended", "reason", id.reason, "detail", id.message)
	case id.safe:
		m.cfg.Log.Warn("storage still unavailable (safe mode)", "reason", id.reason)
	case was:
		m.cfg.Log.Info("storage available again, safe mode ended")
		if m.OnRecover != nil {
			go m.OnRecover()
		}
	}
	for _, w := range st.Warnings {
		if w.Code != "safe_mode" && w.Severity != "info" {
			m.cfg.Log.Warn("storage check: "+w.Message, "code", w.Code)
		}
	}
	return st
}

// Status returns the result of the last check.
func (m *Manager) Status() Status {
	m.smu.RLock()
	defer m.smu.RUnlock()
	return m.status
}

// Blocked reports whether the library is in safe mode.
func (m *Manager) Blocked() bool {
	m.smu.RLock()
	defer m.smu.RUnlock()
	return m.safe
}

// Healthy is false while the system is degraded (for /meta/health).
func (m *Manager) Healthy() bool {
	s := m.Status()
	if s.CheckedAt == "" {
		return true
	}
	return s.Level != "error" && s.ScanGuard == nil
}

// Refresh re-verifies the library identity right now; false means storage is unavailable.
func (m *Manager) Refresh(ctx context.Context) bool {
	m.Check(ctx)
	return !m.Blocked()
}

// Run re-checks periodically until ctx ends.
func (m *Manager) Run(ctx context.Context) {
	t := time.NewTicker(CheckInterval)
	defer t.Stop()
	for {
		select {
		case <-ctx.Done():
			return
		case <-t.C:
			m.Check(ctx)
		}
	}
}

// Adopt accepts the library that is mounted now: its marker is (re)written with the instance id
// of this installation (a new id is created when the database has none). Safe mode ends.
func (m *Manager) Adopt(ctx context.Context) error {
	m.mu.Lock()
	id := m.kvGet(ctx, "instance_id")
	if id == "" {
		id = newID()
		if err := m.kvSet(ctx, "instance_id", id); err != nil {
			m.mu.Unlock()
			return err
		}
	}
	if st, err := os.Stat(m.cfg.DataDir); err != nil || !st.IsDir() {
		m.mu.Unlock()
		return fmt.Errorf("the data directory %s is not usable", m.cfg.DataDir)
	}
	err := WriteMarker(DataMarkerPath(m.cfg.DataDir), id, m.cfg.Version, 0o644)
	if err == nil {
		err = WriteMarker(StateMarkerPath(m.cfg.StateDir), id, m.cfg.Version, 0o600)
	}
	m.mu.Unlock()
	if err != nil {
		return fmt.Errorf("write identity marker: %w", err)
	}
	m.cfg.Log.Warn("storage: library adopted by an administrator", "instanceId", id)
	m.Check(ctx)
	return nil
}

// ---- scan guard ----

// AllowRemovals decides whether a full scan may remove `removed` of `total` indexed files. When
// the guard holds the removal back it records the pending state (see Status.ScanGuard).
func (m *Manager) AllowRemovals(removed, total int) bool {
	ctx := context.Background()
	if m.Blocked() {
		return false
	}
	pct := m.cfg.ScanMaxMissingPct
	if pct <= 0 || total < MinGuardItems || removed*100 <= pct*total {
		m.clearPending(ctx)
		return true
	}
	if ts, err := strconv.ParseInt(m.kvGet(ctx, "scan_confirm"), 10, 64); err == nil && time.Since(time.Unix(ts, 0)) < confirmTTL {
		m.kvDel(ctx, "scan_confirm")
		m.clearPending(ctx)
		m.cfg.Log.Warn("scan guard: removal confirmed by an administrator", "removed", removed, "total", total)
		return true
	}
	gi := GuardInfo{Removed: removed, Total: total, Percent: removed * 100 / total, Since: time.Now().UTC().Format(time.RFC3339)}
	if old := m.guardInfo(ctx); old != nil {
		gi.Since = old.Since
	}
	b, _ := json.Marshal(gi)
	m.kvSet(ctx, "scan_guard_pending", string(b))
	m.cfg.Log.Error("SCAN GUARD: this scan would remove a large part of the index; nothing is removed until an administrator confirms",
		"removed", removed, "total", total, "percent", gi.Percent)
	m.Check(ctx)
	return false
}

func (m *Manager) clearPending(ctx context.Context) {
	if m.guardInfo(ctx) == nil {
		return
	}
	m.kvDel(ctx, "scan_guard_pending")
	m.Check(ctx)
}

func (m *Manager) guardInfo(ctx context.Context) *GuardInfo {
	v := m.kvGet(ctx, "scan_guard_pending")
	if v == "" {
		return nil
	}
	var gi GuardInfo
	if json.Unmarshal([]byte(v), &gi) != nil {
		return nil
	}
	return &gi
}

// ErrNothingPending is returned by ConfirmScan when no scan is held back.
var ErrNothingPending = errors.New("no scan is waiting for confirmation")

// ConfirmScan lets the next full scan apply its removals (valid for one hour, used once).
func ConfirmScan(ctx context.Context, d *db.DB) error {
	var v string
	if err := d.R.QueryRowContext(ctx, `SELECT value FROM kv WHERE key='scan_guard_pending'`).Scan(&v); err != nil {
		if errors.Is(err, sql.ErrNoRows) {
			return ErrNothingPending
		}
		return err
	}
	_, err := d.W.ExecContext(ctx, `INSERT OR REPLACE INTO kv(key,value) VALUES('scan_confirm', ?)`, strconv.FormatInt(time.Now().Unix(), 10))
	return err
}

// ConfirmScan on the manager, followed by a re-check.
func (m *Manager) ConfirmScan(ctx context.Context) error {
	if err := ConfirmScan(ctx, m.db); err != nil {
		return err
	}
	m.Check(ctx)
	return nil
}
