package db

import (
	"database/sql"
	"errors"
	"io/fs"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"testing/fstest"
	"time"
)

func withMigrations(t *testing.T, m fstest.MapFS) {
	t.Helper()
	old := migrationSource
	migrationSource = m
	t.Cleanup(func() { migrationSource = old })
}

func mig(sql string) *fstest.MapFile { return &fstest.MapFile{Data: []byte(sql)} }

func TestPreMigrationBackupConsistentAndRotated(t *testing.T) {
	dir := t.TempDir()
	path := filepath.Join(dir, "photorack.db")
	bdir := filepath.Join(dir, "backups")
	m := fstest.MapFS{"migrations/001_a.sql": mig(`CREATE TABLE t(x INTEGER);`)}
	withMigrations(t, m)
	d, err := OpenWith(path, Options{BackupDir: bdir})
	if err != nil {
		t.Fatal(err)
	}
	if d.LastBackup != nil {
		t.Fatal("a fresh database needs no backup")
	}
	if _, err := os.Stat(bdir); err == nil {
		t.Fatal("no backup directory expected for a fresh database")
	}
	// Data lives in the WAL (not checkpointed) while the backup is taken.
	if _, err := d.W.Exec(`INSERT INTO t VALUES (1),(2),(3)`); err != nil {
		t.Fatal(err)
	}
	if d.SchemaVersion() != 1 {
		t.Fatalf("schema %d", d.SchemaVersion())
	}
	d.Close()

	base := time.Date(2026, 1, 1, 0, 0, 0, 0, time.UTC)
	for i := 2; i <= 9; i++ {
		m["migrations/00"+string(rune('0'+i))+"_n.sql"] = mig(`CREATE TABLE t` + string(rune('0'+i)) + `(x INTEGER);`)
		i := i
		d, err := OpenWith(path, Options{BackupDir: bdir, Now: func() time.Time { return base.Add(time.Duration(i) * time.Minute) }})
		if err != nil {
			t.Fatal(err)
		}
		bi := d.LastBackup
		if bi == nil || bi.FromSchema != i-1 || bi.ToSchema != i {
			t.Fatalf("backup info %+v", bi)
		}
		if !strings.Contains(filepath.Base(bi.File), "photorack-") || !strings.Contains(bi.File, "-to-") {
			t.Fatalf("name %s", bi.File)
		}
		st, err := os.Stat(bi.File)
		if err != nil || st.Mode().Perm() != 0o600 {
			t.Fatalf("backup file %v %v", st, err)
		}
		os.Chtimes(bi.File, base.Add(time.Duration(i)*time.Minute), base.Add(time.Duration(i)*time.Minute))
		// The backup holds the pre-migration data and schema.
		c, err := sql.Open("sqlite", "file:"+bi.File+"?mode=ro")
		if err != nil {
			t.Fatal(err)
		}
		var n int
		if err := c.QueryRow(`SELECT count(*) FROM t`).Scan(&n); err != nil || n != 3 {
			t.Fatalf("backup content n=%d err=%v", n, err)
		}
		var has int
		c.QueryRow(`SELECT count(*) FROM sqlite_master WHERE name=?`, "t"+string(rune('0'+i))).Scan(&has)
		if has != 0 {
			t.Fatal("backup must predate the migration")
		}
		c.Close()
		d.Close()
	}
	ents, _ := os.ReadDir(bdir)
	if len(ents) != KeepBackups {
		t.Fatalf("kept %d backups, want %d", len(ents), KeepBackups)
	}
	// The oldest ones are gone: the newest one is the 8-to-9 backup.
	var names []string
	for _, e := range ents {
		names = append(names, e.Name())
	}
	for _, n := range names {
		if strings.HasPrefix(n, "photorack-1-to-2") {
			t.Fatalf("oldest backup not rotated: %v", names)
		}
	}
}

func TestMigrationRefusedWhenBackupFails(t *testing.T) {
	dir := t.TempDir()
	path := filepath.Join(dir, "photorack.db")
	m := fstest.MapFS{"migrations/001_a.sql": mig(`CREATE TABLE t(x INTEGER);`)}
	withMigrations(t, m)
	d, err := Open(path)
	if err != nil {
		t.Fatal(err)
	}
	d.Close()
	m["migrations/002_b.sql"] = mig(`CREATE TABLE u(x INTEGER);`)
	// A regular file where the backup directory should be makes the backup impossible.
	blocker := filepath.Join(dir, "backups")
	os.WriteFile(blocker, []byte("x"), 0o600)
	if _, err := OpenWith(path, Options{BackupDir: blocker}); err == nil || !strings.Contains(err.Error(), "backup failed") {
		t.Fatalf("want backup failure, got %v", err)
	}
	// Nothing was migrated.
	raw, _ := sql.Open("sqlite", "file:"+path+"?mode=ro")
	defer raw.Close()
	var n int
	raw.QueryRow(`SELECT count(*) FROM schema_migrations`).Scan(&n)
	if n != 1 {
		t.Fatalf("migration ran despite failed backup (%d rows)", n)
	}
	// The explicit override starts anyway.
	d, err = OpenWith(path, Options{BackupDir: blocker, SkipBackupOnFailure: true})
	if err != nil {
		t.Fatal(err)
	}
	if d.SchemaVersion() != 2 {
		t.Fatalf("schema %d", d.SchemaVersion())
	}
	d.Close()
}

func TestDowngradeRefused(t *testing.T) {
	dir := t.TempDir()
	path := filepath.Join(dir, "photorack.db")
	m := fstest.MapFS{"migrations/001_a.sql": mig(`CREATE TABLE t(x INTEGER);`), "migrations/002_b.sql": mig(`CREATE TABLE u(x INTEGER);`)}
	withMigrations(t, m)
	d, err := Open(path)
	if err != nil {
		t.Fatal(err)
	}
	d.W.Exec(`INSERT INTO t VALUES (7)`)
	d.Close()
	before, _ := os.ReadFile(path)

	// An "older binary" only knows migration 001.
	delete(m, "migrations/002_b.sql")
	_, err = Open(path)
	var de *DowngradeError
	if !errors.As(err, &de) || de.DBSchema != 2 || de.KnownSchema != 1 {
		t.Fatalf("want DowngradeError, got %v", err)
	}
	if !strings.Contains(err.Error(), "newer") {
		t.Fatalf("message: %v", err)
	}
	// The data is untouched.
	m["migrations/002_b.sql"] = mig(`CREATE TABLE u(x INTEGER);`)
	d, err = Open(path)
	if err != nil {
		t.Fatal(err)
	}
	var x int
	if d.R.QueryRow(`SELECT x FROM t`).Scan(&x) != nil || x != 7 {
		t.Fatal("data changed")
	}
	d.Close()
	_ = before
}

func TestBackupFileOnline(t *testing.T) {
	withMigrations(t, fstest.MapFS{"migrations/001_a.sql": mig(`CREATE TABLE t(x INTEGER);`)})
	dir := t.TempDir()
	path := filepath.Join(dir, "photorack.db")
	d, err := Open(path)
	if err != nil {
		t.Fatal(err)
	}
	defer d.Close() // the "server" keeps the database open
	d.W.Exec(`INSERT INTO t VALUES (1),(2)`)
	out := filepath.Join(dir, "out", "b.db")
	if err := BackupFile(t.Context(), path, out); err != nil {
		t.Fatal(err)
	}
	if st, _ := os.Stat(out); st.Mode().Perm() != 0o600 {
		t.Fatalf("mode %v", st.Mode())
	}
	c, _ := sql.Open("sqlite", "file:"+out+"?mode=ro")
	defer c.Close()
	var n int
	if c.QueryRow(`SELECT count(*) FROM t`).Scan(&n) != nil || n != 2 {
		t.Fatalf("n=%d", n)
	}
	if err := BackupFile(t.Context(), path, out); err == nil {
		t.Fatal("must not overwrite")
	}
	var _ fs.FS = migrationSource
}
