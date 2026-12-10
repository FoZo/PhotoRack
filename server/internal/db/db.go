// Package db opens the SQLite database (WAL, single writer) and applies embedded migrations.
package db

import (
	"context"
	"database/sql"
	"embed"
	"errors"
	"fmt"
	"io/fs"
	"log/slog"
	"net/url"
	"os"
	"path/filepath"
	"sort"
	"strings"
	"time"

	_ "modernc.org/sqlite"
)

//go:embed migrations/*.sql
var migrationsFS embed.FS

// migrationSource is where migrations are read from; tests replace it.
var migrationSource fs.FS = migrationsFS

// DB wraps a single-connection writer pool and a multi-connection reader pool.
// All writes must go through W so SQLite never sees concurrent writers.
type DB struct {
	W *sql.DB
	R *sql.DB
	// LastBackup is the pre-migration backup taken by this Open, nil when none was needed.
	LastBackup *BackupInfo
}

func dsn(path string, readonly bool) string {
	q := url.Values{}
	q.Add("_pragma", "busy_timeout(10000)")
	q.Add("_pragma", "foreign_keys(1)")
	q.Add("_pragma", "synchronous(NORMAL)")
	if !readonly {
		q.Add("_pragma", "journal_mode(WAL)")
	} else {
		q.Add("_pragma", "query_only(1)")
	}
	return "file:" + path + "?" + q.Encode()
}

// Options tunes Open.
type Options struct {
	// BackupDir, when set, receives a consistent backup of an existing database before pending
	// migrations are applied.
	BackupDir string
	// SkipBackupOnFailure lets the server start when that backup cannot be written.
	SkipBackupOnFailure bool
	Log                 *slog.Logger
	// Now is a test hook for the backup file name.
	Now func() time.Time
}

// BackupInfo describes the backup taken before the last migration run.
type BackupInfo struct {
	File       string
	At         time.Time
	FromSchema int
	ToSchema   int
}

// KeepBackups is the number of pre-migration backups that are kept.
const KeepBackups = 5

// DowngradeError is returned by Open when the database was migrated by a newer release.
type DowngradeError struct {
	DBSchema    int
	KnownSchema int
	Unknown     []string
}

func (e *DowngradeError) Error() string {
	return fmt.Sprintf("the database schema (%d, unknown migrations: %s) is newer than this program supports (%d): "+
		"refusing to start so that nothing is changed. Run the newer PhotoRack version again, or restore a database backup "+
		"made before the upgrade (see docs/UPGRADING.md)", e.DBSchema, strings.Join(e.Unknown, ", "), e.KnownSchema)
}

// Open opens (and migrates) the database at path without a pre-migration backup.
func Open(path string) (*DB, error) { return OpenWith(path, Options{}) }

// OpenWith opens the database at path, refuses a database from a newer release, takes the
// pre-migration backup when one is configured and applies pending migrations.
func OpenWith(path string, opt Options) (*DB, error) {
	w, err := sql.Open("sqlite", dsn(path, false))
	if err != nil {
		return nil, err
	}
	w.SetMaxOpenConns(1)
	w.SetMaxIdleConns(1)
	if err := w.Ping(); err != nil {
		w.Close()
		return nil, err
	}
	r, err := sql.Open("sqlite", dsn(path, true))
	if err != nil {
		w.Close()
		return nil, err
	}
	r.SetMaxOpenConns(8)
	d := &DB{W: w, R: r}
	if err := d.migrate(opt); err != nil {
		d.Close()
		return nil, err
	}
	return d, nil
}

// Close closes both pools.
func (d *DB) Close() error {
	e1 := d.R.Close()
	e2 := d.W.Close()
	if e1 != nil {
		return e1
	}
	return e2
}

// schemaNumber is the numeric prefix of a migration file name ("010_x.sql" -> 10).
func schemaNumber(name string) int {
	n := 0
	for _, c := range name {
		if c < '0' || c > '9' {
			break
		}
		n = n*10 + int(c-'0')
	}
	return n
}

func knownMigrations() ([]string, error) {
	entries, err := fs.ReadDir(migrationSource, "migrations")
	if err != nil {
		return nil, err
	}
	names := make([]string, 0, len(entries))
	for _, e := range entries {
		names = append(names, e.Name())
	}
	sort.Strings(names)
	return names, nil
}

// LatestSchema is the schema number this program migrates to.
func LatestSchema() int {
	names, _ := knownMigrations()
	if len(names) == 0 {
		return 0
	}
	return schemaNumber(names[len(names)-1])
}

// SchemaVersion is the highest applied migration number of the open database.
func (d *DB) SchemaVersion() int {
	rows, err := d.R.Query(`SELECT name FROM schema_migrations`)
	if err != nil {
		return 0
	}
	defer rows.Close()
	v := 0
	for rows.Next() {
		var n string
		if rows.Scan(&n) == nil && schemaNumber(n) > v {
			v = schemaNumber(n)
		}
	}
	return v
}

func (d *DB) migrate(opt Options) error {
	known, err := knownMigrations()
	if err != nil {
		return err
	}
	isKnown := make(map[string]bool, len(known))
	for _, n := range known {
		isKnown[n] = true
	}
	var hasTable int
	if err := d.W.QueryRow(`SELECT count(*) FROM sqlite_master WHERE type='table' AND name='schema_migrations'`).Scan(&hasTable); err != nil {
		return err
	}
	applied := map[string]bool{}
	dbSchema := 0
	if hasTable > 0 {
		rows, err := d.W.Query(`SELECT name FROM schema_migrations`)
		if err != nil {
			return err
		}
		var unknown []string
		for rows.Next() {
			var n string
			if err := rows.Scan(&n); err != nil {
				rows.Close()
				return err
			}
			applied[n] = true
			dbSchema = max(dbSchema, schemaNumber(n))
			if !isKnown[n] {
				unknown = append(unknown, n)
			}
		}
		rows.Close()
		if len(unknown) > 0 {
			sort.Strings(unknown)
			return &DowngradeError{DBSchema: dbSchema, KnownSchema: LatestSchema(), Unknown: unknown}
		}
	} else if _, err := d.W.Exec(`CREATE TABLE IF NOT EXISTS schema_migrations (name TEXT PRIMARY KEY, applied_at INTEGER NOT NULL)`); err != nil {
		return err
	}
	var pending []string
	for _, n := range known {
		if !applied[n] {
			pending = append(pending, n)
		}
	}
	if len(pending) > 0 && len(applied) > 0 && opt.BackupDir != "" {
		bi, err := d.preMigrationBackup(opt, dbSchema, LatestSchema())
		switch {
		case err == nil:
			d.LastBackup = bi
		case opt.SkipBackupOnFailure:
			if opt.Log != nil {
				opt.Log.Error("pre-migration database backup FAILED; continuing because PHOTORACK_SKIP_MIGRATION_BACKUP is set", "err", err)
			}
		default:
			return fmt.Errorf("pre-migration database backup failed (%w); nothing was changed. Fix the cause (free space? permissions on %s?) "+
				"or set PHOTORACK_SKIP_MIGRATION_BACKUP=true to start without a backup", err, opt.BackupDir)
		}
	}
	for _, n := range pending {
		b, err := fs.ReadFile(migrationSource, "migrations/"+n)
		if err != nil {
			return err
		}
		tx, err := d.W.Begin()
		if err != nil {
			return err
		}
		if _, err := tx.Exec(string(b)); err != nil {
			tx.Rollback()
			return fmt.Errorf("migration %s: %w", n, err)
		}
		if _, err := tx.Exec(`INSERT INTO schema_migrations(name, applied_at) VALUES(?, strftime('%s','now'))`, n); err != nil {
			tx.Rollback()
			return err
		}
		if err := tx.Commit(); err != nil {
			return err
		}
	}
	return nil
}

// preMigrationBackup writes <dir>/photorack-<from>-to-<to>-<timestamp>.db with VACUUM INTO (a
// consistent snapshot, also of a WAL database) and prunes old backups.
func (d *DB) preMigrationBackup(opt Options, from, to int) (*BackupInfo, error) {
	now := time.Now
	if opt.Now != nil {
		now = opt.Now
	}
	if err := os.MkdirAll(opt.BackupDir, 0o700); err != nil {
		return nil, err
	}
	t := now().UTC()
	base := fmt.Sprintf("photorack-%d-to-%d-%s", from, to, t.Format("20060102T150405Z"))
	var dst string
	for i := 0; ; i++ {
		name := base
		if i > 0 {
			name = fmt.Sprintf("%s-%d", base, i)
		}
		dst = filepath.Join(opt.BackupDir, name+".db")
		if _, err := os.Lstat(dst); os.IsNotExist(err) {
			break
		}
		if i > 99 {
			return nil, errors.New("cannot choose a backup file name")
		}
	}
	if err := vacuumInto(context.Background(), d.W, dst); err != nil {
		return nil, err
	}
	pruneBackups(opt.BackupDir, KeepBackups, opt.Log)
	if opt.Log != nil {
		opt.Log.Info("pre-migration database backup written", "file", dst, "fromSchema", from, "toSchema", to)
	}
	return &BackupInfo{File: dst, At: t, FromSchema: from, ToSchema: to}, nil
}

// vacuumInto snapshots the database behind conn into the new file dst (mode 0600), verifies it
// and removes it again on any error.
func vacuumInto(ctx context.Context, conn interface {
	ExecContext(context.Context, string, ...any) (sql.Result, error)
}, dst string) (err error) {
	f, err := os.OpenFile(dst, os.O_CREATE|os.O_EXCL|os.O_WRONLY, 0o600)
	if err != nil {
		return err
	}
	f.Close()
	defer func() {
		if err != nil {
			os.Remove(dst)
		}
	}()
	if _, err = conn.ExecContext(ctx, `VACUUM INTO ?`, dst); err != nil {
		return fmt.Errorf("VACUUM INTO: %w", err)
	}
	if err = os.Chmod(dst, 0o600); err != nil {
		return err
	}
	chk, err := sql.Open("sqlite", "file:"+dst+"?mode=ro&_pragma=busy_timeout(5000)")
	if err != nil {
		return err
	}
	defer chk.Close()
	var res string
	if err = chk.QueryRowContext(ctx, `PRAGMA quick_check`).Scan(&res); err != nil {
		return fmt.Errorf("verify backup: %w", err)
	}
	if res != "ok" {
		err = fmt.Errorf("verify backup: quick_check reported %q", res)
		return err
	}
	return nil
}

// pruneBackups keeps the newest `keep` backups (by modification time) in dir.
func pruneBackups(dir string, keep int, log *slog.Logger) {
	ents, err := os.ReadDir(dir)
	if err != nil {
		return
	}
	type bf struct {
		name string
		mod  time.Time
	}
	var all []bf
	for _, e := range ents {
		n := e.Name()
		if !e.Type().IsRegular() || !strings.HasPrefix(n, "photorack-") || !strings.HasSuffix(n, ".db") || !strings.Contains(n, "-to-") {
			continue
		}
		if info, err := e.Info(); err == nil {
			all = append(all, bf{n, info.ModTime()})
		}
	}
	sort.Slice(all, func(i, j int) bool {
		if !all[i].mod.Equal(all[j].mod) {
			return all[i].mod.After(all[j].mod)
		}
		return all[i].name > all[j].name
	})
	for i := keep; i < len(all); i++ {
		if os.Remove(filepath.Join(dir, all[i].name)) == nil && log != nil {
			log.Info("old database backup removed", "file", all[i].name)
		}
	}
}

// BackupFile writes a consistent online backup of the database at src to the new file dst. It is
// safe while a server has the database open (WAL readers do not block writers) and does not
// migrate or otherwise change src. Existing files are never overwritten.
func BackupFile(ctx context.Context, src, dst string) error {
	if _, err := os.Stat(src); err != nil {
		return fmt.Errorf("database %s: %w", src, err)
	}
	if _, err := os.Lstat(dst); err == nil {
		return fmt.Errorf("%s already exists (refusing to overwrite)", dst)
	}
	if err := os.MkdirAll(filepath.Dir(dst), 0o700); err != nil {
		return err
	}
	c, err := sql.Open("sqlite", "file:"+src+"?_pragma=busy_timeout(10000)")
	if err != nil {
		return err
	}
	defer c.Close()
	c.SetMaxOpenConns(1)
	return vacuumInto(ctx, c, dst)
}

// Tx runs fn inside a write transaction. fn must only use the supplied tx
// (the writer pool has a single connection, so using d.W inside would deadlock).
func (d *DB) Tx(ctx context.Context, fn func(tx *sql.Tx) error) error {
	tx, err := d.W.BeginTx(ctx, nil)
	if err != nil {
		return err
	}
	if err := fn(tx); err != nil {
		tx.Rollback()
		return err
	}
	return tx.Commit()
}

// Placeholders returns "?,?,?" for n items.
func Placeholders(n int) string {
	if n <= 0 {
		return ""
	}
	return strings.TrimRight(strings.Repeat("?,", n), ",")
}
