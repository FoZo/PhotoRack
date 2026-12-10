package storage

import (
	"context"
	"io"
	"log/slog"
	"os"
	"path/filepath"
	"strings"
	"testing"

	"photorack/internal/db"
)

const sampleMountInfo = `22 28 0:21 / /proc rw,nosuid,nodev,noexec,relatime - proc proc rw
36 35 0:30 / / rw,relatime master:1 - overlay overlay rw,lowerdir=/a,upperdir=/b,workdir=/c
37 36 0:31 / /dev rw,nosuid - tmpfs tmpfs rw,size=65536k,mode=755
38 36 8:1 /srv/photos /photos rw,relatime - ext4 /dev/sda1 rw
39 36 8:1 /var/lib/docker/volumes/x/_data /state rw,relatime - ext4 /dev/sda1 rw
40 36 0:40 / /vault-tmp rw,nosuid,nodev - tmpfs tmpfs rw,size=2097152k
41 36 0:41 / /mnt/my\040disk ro,relatime - ext4 /dev/sdb1 rw
42 36 0:42 / /photos/extra rw - nfs4 srv:/export rw
bad line
43 36 0:43 / /stack rw - ext4 /dev/a rw
44 36 0:44 / /stack rw - xfs /dev/b rw
`

func TestParseAndFindMount(t *testing.T) {
	ms := ParseMountInfo(strings.NewReader(sampleMountInfo))
	if len(ms) != 10 {
		t.Fatalf("parsed %d mounts", len(ms))
	}
	cases := []struct {
		path, mp, fs, src string
		ro                bool
		verdict           string
		container         bool
	}{
		{"/photos/users/a", "/photos", "ext4", "/dev/sda1", false, Persistent, true},
		{"/state/photorack.db", "/state", "ext4", "/dev/sda1", false, Persistent, true},
		{"/vault-tmp/x", "/vault-tmp", "tmpfs", "tmpfs", false, NotPersistent, true},
		{"/app/web", "/", "overlay", "overlay", false, NotPersistent, true}, // container root overlay
		{"/app/web", "/", "overlay", "overlay", false, Persistent, false},   // same on a plain host
		{"/mnt/my disk/x", "/mnt/my disk", "ext4", "/dev/sdb1", true, Persistent, true},
		{"/photos/extra/y", "/photos/extra", "nfs4", "srv:/export", false, Persistent, true}, // longest prefix
		{"/photoshop", "/", "overlay", "overlay", false, NotPersistent, true},                // not below /photos
		{"/stack/a", "/stack", "xfs", "/dev/b", false, Persistent, true},                     // last stacked mount wins
	}
	for _, c := range cases {
		m := FindMount(ms, c.path)
		if m == nil || m.MountPoint != c.mp || m.FSType != c.fs || m.Source != c.src || m.ReadOnly != c.ro {
			t.Errorf("%s: got %+v", c.path, m)
			continue
		}
		if v, _ := classify(m, c.container); v != c.verdict {
			t.Errorf("%s container=%v: verdict %s, want %s", c.path, c.container, v, c.verdict)
		}
	}
	if v, _ := classify(nil, true); v != Unknown {
		t.Fatal("nil mount must be unknown")
	}
	if m := FindMount(ms, "/state"); m.Root != "/var/lib/docker/volumes/x/_data" {
		t.Fatalf("bind root %q", m.Root)
	}
}

func TestInContainer(t *testing.T) {
	dir := t.TempDir()
	cg := filepath.Join(dir, "cgroup")
	if inContainer(filepath.Join(dir, "a"), filepath.Join(dir, "b"), cg) {
		t.Fatal("no container expected")
	}
	os.WriteFile(cg, []byte("0::/system.slice/docker-abc.scope\n"), 0o644)
	if !inContainer(filepath.Join(dir, "a"), filepath.Join(dir, "b"), cg) {
		t.Fatal("cgroup docker")
	}
	os.WriteFile(filepath.Join(dir, "b"), nil, 0o644)
	os.Remove(cg)
	if !inContainer(filepath.Join(dir, "a"), filepath.Join(dir, "b"), cg) {
		t.Fatal("containerenv")
	}
}

type fixture struct {
	t           *testing.T
	data, state string
	db          *db.DB
	m           *Manager
}

func newFixture(t *testing.T) *fixture {
	t.Helper()
	f := &fixture{t: t, data: t.TempDir(), state: t.TempDir()}
	for _, d := range []string{"users/alice", "shared", ".photorack"} {
		os.MkdirAll(filepath.Join(f.data, d), 0o755)
	}
	d, err := db.Open(filepath.Join(f.state, "photorack.db"))
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { d.Close() })
	f.db = d
	f.m = New(Config{DataDir: f.data, StateDir: f.state, WarnFreePct: 0, WarnFreeBytes: 0, ScanMaxMissingPct: 50, Version: "test",
		Log: slog.New(slog.NewTextHandler(io.Discard, nil))}, d)
	f.m.container = func() bool { return false }
	return f
}

func (f *fixture) addMedia(n int) {
	for i := 0; i < n; i++ {
		_, err := f.db.W.Exec(`INSERT INTO media(path,dir,name,stem,ext,category,size,mtime_ns,fp,taken_at,created_at) VALUES(?,?,?,?,?,?,?,?,?,?,?)`,
			"shared/a/"+string(rune('a'+i))+".jpg", "shared/a", string(rune('a'+i))+".jpg", "x", "jpg", "image", 1, 1, "fp"+string(rune('a'+i)), 0, 0)
		if err != nil {
			f.t.Fatal(err)
		}
	}
}

func TestFirstInstallCreatesMarkers(t *testing.T) {
	f := newFixture(t)
	if err := CheckNewDB(f.data, f.state, filepath.Join(f.state, "none.db"), false); err != nil {
		t.Fatalf("first install must work without configuration: %v", err)
	}
	st := f.m.Check(context.Background())
	if f.m.Blocked() || st.SafeMode.Active {
		t.Fatalf("first run must not be in safe mode: %+v", st.SafeMode)
	}
	dm, ds := ReadMarker(DataMarkerPath(f.data))
	sm, ss := ReadMarker(StateMarkerPath(f.state))
	if ds != MarkerOK || ss != MarkerOK || dm.InstanceID != sm.InstanceID || dm.InstanceID == "" {
		t.Fatalf("markers %v %v %v %v", dm, ds, sm, ss)
	}
	if f.m.kvGet(context.Background(), "instance_id") != dm.InstanceID {
		t.Fatal("DB id differs")
	}
	if st.Markers.Data != MarkerOK || st.InstanceID == nil {
		t.Fatalf("status %+v", st.Markers)
	}
	// An ordinary second check stays healthy.
	f.m.Check(context.Background())
	if f.m.Blocked() {
		t.Fatal("blocked")
	}
}

func TestMissingDataMarkerSafeMode(t *testing.T) {
	f := newFixture(t)
	ctx := context.Background()
	f.addMedia(5)
	os.WriteFile(filepath.Join(f.data, "shared", "keep.txt"), nil, 0o644)
	f.m.Check(ctx)
	// The volume vanishes: an empty directory takes its place.
	os.Remove(DataMarkerPath(f.data))
	var recovered bool
	f.m.OnRecover = func() { recovered = true }
	st := f.m.Check(ctx)
	if !f.m.Blocked() || !st.SafeMode.Active || *st.SafeMode.Reason != ReasonMarkerMissing {
		t.Fatalf("expected safe mode, got %+v", st.SafeMode)
	}
	if st.Level != "error" || f.m.Healthy() {
		t.Fatal("level must be error / unhealthy")
	}
	// No marker was written behind the admin's back.
	if _, s := ReadMarker(DataMarkerPath(f.data)); s != MarkerMissing {
		t.Fatal("marker must not be re-created automatically")
	}
	if f.m.AllowRemovals(5, 5) {
		t.Fatal("removals must be refused in safe mode")
	}
	var n int
	f.db.R.QueryRow(`SELECT count(*) FROM media`).Scan(&n)
	if n != 5 {
		t.Fatal("index changed")
	}
	// Adopt ends it.
	if err := f.m.Adopt(ctx); err != nil {
		t.Fatal(err)
	}
	if f.m.Blocked() {
		t.Fatal("adopt must end safe mode")
	}
	_ = recovered
}

func TestRecoveryWhenMarkerReturns(t *testing.T) {
	f := newFixture(t)
	ctx := context.Background()
	f.m.Check(ctx)
	b, _ := os.ReadFile(DataMarkerPath(f.data))
	os.Remove(DataMarkerPath(f.data))
	f.m.Check(ctx)
	if !f.m.Blocked() {
		t.Fatal("want safe mode")
	}
	done := make(chan struct{})
	f.m.OnRecover = func() { close(done) }
	os.WriteFile(DataMarkerPath(f.data), b, 0o644)
	f.m.Check(ctx)
	if f.m.Blocked() {
		t.Fatal("must recover")
	}
	<-done
}

func TestReplacedLibrary(t *testing.T) {
	f := newFixture(t)
	ctx := context.Background()
	f.m.Check(ctx)
	WriteMarker(DataMarkerPath(f.data), "ffffffffffffffffffffffffffffffff", "x", 0o644)
	st := f.m.Check(ctx)
	if !f.m.Blocked() || *st.SafeMode.Reason != ReasonMarkerMismatch || st.Markers.Data != MarkerMismatch {
		t.Fatalf("got %+v", st)
	}
}

func TestUpgradeIndexWithoutLibrary(t *testing.T) {
	f := newFixture(t)
	f.addMedia(3) // existing install from a release without markers; library dir is empty (not mounted)
	st := f.m.Check(context.Background())
	if !f.m.Blocked() || *st.SafeMode.Reason != ReasonIndexNoLibrary {
		t.Fatalf("got %+v", st.SafeMode)
	}
	if _, s := ReadMarker(DataMarkerPath(f.data)); s != MarkerMissing {
		t.Fatal("must not stamp an empty directory")
	}
	// With content present the upgrade proceeds.
	os.WriteFile(filepath.Join(f.data, "shared", "x.jpg"), []byte("x"), 0o644)
	f.m.Check(context.Background())
	if f.m.Blocked() {
		t.Fatal("populated library must be accepted")
	}
}

func TestMissingDBWithMarkerRefused(t *testing.T) {
	f := newFixture(t)
	f.m.Check(context.Background())
	newState := t.TempDir() // state volume not mounted: empty
	err := CheckNewDB(f.data, newState, filepath.Join(newState, "photorack.db"), false)
	if err == nil || !strings.Contains(err.Error(), "state volume") {
		t.Fatalf("want refusal, got %v", err)
	}
	if _, ok := err.(*NewDBError); !ok {
		t.Fatalf("type %T", err)
	}
	// An empty (0 byte) file left by a previous attempt does not count as a database.
	os.WriteFile(filepath.Join(newState, "photorack.db"), nil, 0o600)
	if CheckNewDB(f.data, newState, filepath.Join(newState, "photorack.db"), false) == nil {
		t.Fatal("empty file must not pass")
	}
	if err := CheckNewDB(f.data, newState, filepath.Join(newState, "photorack.db"), true); err != nil {
		t.Fatalf("override: %v", err)
	}
	// State marker only (data volume lost, state present but DB deleted) is refused too.
	freshData := t.TempDir()
	if CheckNewDB(freshData, f.state, filepath.Join(f.state, "gone.db"), false) == nil {
		t.Fatal("state marker alone must refuse")
	}
	// An existing database is fine.
	if err := CheckNewDB(f.data, f.state, filepath.Join(f.state, "photorack.db"), false); err != nil {
		t.Fatal(err)
	}
	// A new database on the same library adopts the library's id.
	d2, _ := db.Open(filepath.Join(newState, "x.db"))
	defer d2.Close()
	m2 := New(f.m.cfg, d2)
	m2.container = func() bool { return false }
	m2.Check(context.Background())
	if m2.Blocked() || m2.kvGet(context.Background(), "instance_id") != *f.m.Status().InstanceID {
		t.Fatal("new DB must adopt the library id")
	}
}

func TestScanGuard(t *testing.T) {
	f := newFixture(t)
	ctx := context.Background()
	f.m.Check(ctx)
	if !f.m.AllowRemovals(5, 100) || !f.m.AllowRemovals(50, 100) {
		t.Fatal("up to 50% is fine")
	}
	if !f.m.AllowRemovals(9, 9) { // below MinGuardItems
		t.Fatal("tiny index is exempt")
	}
	if f.m.AllowRemovals(51, 100) {
		t.Fatal("51% must be held back")
	}
	st := f.m.Status()
	if st.ScanGuard == nil || st.ScanGuard.Removed != 51 || st.ScanGuard.Percent != 51 || f.m.Healthy() {
		t.Fatalf("guard status %+v", st.ScanGuard)
	}
	if f.m.AllowRemovals(90, 100) {
		t.Fatal("still held back")
	}
	if err := f.m.ConfirmScan(ctx); err != nil {
		t.Fatal(err)
	}
	if !f.m.AllowRemovals(90, 100) {
		t.Fatal("confirmed scan must pass")
	}
	if f.m.Status().ScanGuard != nil {
		t.Fatal("pending must clear")
	}
	if f.m.AllowRemovals(90, 100) {
		t.Fatal("confirmation is single use")
	}
	f.m.kvDel(ctx, "scan_guard_pending")
	if err := f.m.ConfirmScan(ctx); err != ErrNothingPending {
		t.Fatalf("got %v", err)
	}
}

func TestVolumeStatusAndWarnings(t *testing.T) {
	f := newFixture(t)
	mi := filepath.Join(t.TempDir(), "mountinfo")
	os.WriteFile(mi, []byte("1 0 0:1 / / rw - overlay overlay rw\n2 1 0:2 / "+f.state+" rw - tmpfs tmpfs rw\n"), 0o644)
	f.m.mountinfoPath = mi
	f.m.container = func() bool { return true }
	st := f.m.Check(context.Background())
	codes := map[string]string{}
	for _, w := range st.Warnings {
		codes[w.Code] = w.Severity
	}
	if codes["data_not_persistent"] != "error" || codes["state_not_persistent"] != "error" || st.Level != "error" {
		t.Fatalf("warnings %v", codes)
	}
	if st.Data.Persistence != NotPersistent || st.Data.TotalBytes == 0 || st.Data.FSType != "overlay" {
		t.Fatalf("data volume %+v", st.Data)
	}
	if st.State.PersistenceReason == nil || *st.State.PersistenceReason != "tmpfs" {
		t.Fatal("tmpfs reason")
	}
	// Low space threshold.
	f.m.cfg.WarnFreeBytes = 1 << 62
	f.m.mountinfoPath = "/nonexistent"
	st = f.m.Check(context.Background())
	found := false
	for _, w := range st.Warnings {
		found = found || w.Code == "data_low_space"
		if w.Code == "data_not_persistent" {
			t.Fatal("unknown mounts must not claim not-persistent")
		}
	}
	if !found {
		t.Fatal("low space warning expected")
	}
}
