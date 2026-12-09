package legacy

import (
	"database/sql"
	"io"
	"log/slog"
	"os"
	"path/filepath"
	"testing"

	_ "modernc.org/sqlite"
)

var quiet = slog.New(slog.NewTextHandler(io.Discard, nil))

func write(t *testing.T, p, s string) {
	t.Helper()
	if err := os.MkdirAll(filepath.Dir(p), 0o755); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(p, []byte(s), 0o600); err != nil {
		t.Fatal(err)
	}
}

func read(t *testing.T, p string) string {
	t.Helper()
	b, err := os.ReadFile(p)
	if err != nil {
		t.Fatal(err)
	}
	return string(b)
}

func TestMigrateFiles(t *testing.T) {
	root := t.TempDir()
	p := Paths{DataDir: filepath.Join(root, "data"), StateDir: filepath.Join(root, "state"), AppDir: filepath.Join(root, "state", "app")}
	write(t, filepath.Join(p.DataDir, ".photofolder", "trash", "x", "a.jpg"), "trashed")
	write(t, filepath.Join(p.StateDir, "photofolder.db"), "db")
	write(t, filepath.Join(p.StateDir, "photofolder.db-wal"), "wal")
	write(t, filepath.Join(p.StateDir, "photofolder.db-shm"), "shm")
	write(t, filepath.Join(p.AppDir, "photofolder.apk"), "apk")
	write(t, filepath.Join(p.AppDir, "photofolder.apk.json"), "{}")

	if !HasLegacyDB(p.StateDir) {
		t.Fatal("legacy db not detected")
	}
	done, err := MigrateFiles(quiet, p, true)
	if err != nil {
		t.Fatal(err)
	}
	if len(done) != 6 {
		t.Fatalf("expected 6 migrated items, got %v", done)
	}
	if read(t, filepath.Join(p.DataDir, ".photorack", "trash", "x", "a.jpg")) != "trashed" ||
		read(t, filepath.Join(p.StateDir, "photorack.db")) != "db" ||
		read(t, filepath.Join(p.StateDir, "photorack.db-wal")) != "wal" ||
		read(t, filepath.Join(p.StateDir, "photorack.db-shm")) != "shm" ||
		read(t, filepath.Join(p.AppDir, "photorack.apk")) != "apk" ||
		read(t, filepath.Join(p.AppDir, "photorack.apk.json")) != "{}" {
		t.Fatal("content not moved")
	}
	for _, old := range []string{filepath.Join(p.DataDir, ".photofolder"), filepath.Join(p.StateDir, "photofolder.db"), filepath.Join(p.AppDir, "photofolder.apk")} {
		if exists(old) {
			t.Fatalf("%s still exists", old)
		}
	}
	// Idempotent: a second run does nothing.
	done, err = MigrateFiles(quiet, p, true)
	if err != nil || len(done) != 0 {
		t.Fatalf("second run: %v %v", done, err)
	}
}

func TestMigrateFilesSkipsDBWhenNotRequested(t *testing.T) {
	root := t.TempDir()
	p := Paths{DataDir: root, StateDir: root}
	write(t, filepath.Join(root, "photofolder.db"), "db")
	if _, err := MigrateFiles(quiet, p, false); err != nil {
		t.Fatal(err)
	}
	if !exists(filepath.Join(root, "photofolder.db")) || exists(filepath.Join(root, "photorack.db")) {
		t.Fatal("database must not be touched")
	}
}

func TestMigrateFilesMergesPartialInternalDir(t *testing.T) {
	root := t.TempDir()
	p := Paths{DataDir: root, StateDir: root}
	write(t, filepath.Join(root, ".photofolder", "trash", "old", "a"), "old")
	write(t, filepath.Join(root, ".photofolder", "uploads", "u.part"), "part")
	write(t, filepath.Join(root, ".photorack", "trash", "new", "b"), "new")
	if _, err := MigrateFiles(quiet, p, false); err != nil {
		t.Fatal(err)
	}
	if read(t, filepath.Join(root, ".photorack", "trash", "old", "a")) != "old" ||
		read(t, filepath.Join(root, ".photorack", "trash", "new", "b")) != "new" ||
		read(t, filepath.Join(root, ".photorack", "uploads", "u.part")) != "part" {
		t.Fatal("merge lost entries")
	}
	if exists(filepath.Join(root, ".photofolder")) {
		t.Fatal("old dir should be removed after a complete merge")
	}
}

func TestMigrateFilesPartialDBResume(t *testing.T) {
	root := t.TempDir()
	p := Paths{DataDir: root, StateDir: root}
	// A crash after the -wal rename: wal already new, main still old.
	write(t, filepath.Join(root, "photorack.db-wal"), "wal")
	write(t, filepath.Join(root, "photofolder.db"), "db")
	if _, err := MigrateFiles(quiet, p, true); err != nil {
		t.Fatal(err)
	}
	if read(t, filepath.Join(root, "photorack.db")) != "db" || read(t, filepath.Join(root, "photorack.db-wal")) != "wal" {
		t.Fatal("resume failed")
	}
}

func TestMigrateVaultDescriptors(t *testing.T) {
	root := t.TempDir()
	db, err := sql.Open("sqlite", filepath.Join(root, "t.db"))
	if err != nil {
		t.Fatal(err)
	}
	defer db.Close()
	if _, err := db.Exec(`CREATE TABLE vaults (id INTEGER PRIMARY KEY, path TEXT)`); err != nil {
		t.Fatal(err)
	}
	data := filepath.Join(root, "data")
	write(t, filepath.Join(data, "users", "alice", "v1", ".photofolder-vault"), "desc1")
	write(t, filepath.Join(data, "users", "alice", "v2", ".photorack-vault"), "desc2") // already migrated
	for _, rel := range []string{"users/alice/v1", "users/alice/v2", "users/alice/missing"} {
		if _, err := db.Exec(`INSERT INTO vaults(path) VALUES (?)`, rel); err != nil {
			t.Fatal(err)
		}
	}
	done, err := MigrateVaultDescriptors(quiet, db, data)
	if err != nil || len(done) != 1 || done[0] != "users/alice/v1" {
		t.Fatalf("%v %v", done, err)
	}
	if read(t, filepath.Join(data, "users", "alice", "v1", ".photorack-vault")) != "desc1" || exists(filepath.Join(data, "users", "alice", "v1", ".photofolder-vault")) {
		t.Fatal("descriptor not moved")
	}
	done, err = MigrateVaultDescriptors(quiet, db, data)
	if err != nil || len(done) != 0 {
		t.Fatalf("second run: %v %v", done, err)
	}
}
