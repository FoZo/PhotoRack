// Package legacy migrates on-disk names created by releases that were still called
// "PhotoFolder" to the current "PhotoRack" names. Every step is a plain rename (atomic on one
// filesystem), skipped when the target already exists, so the whole migration is idempotent
// and safe to resume after a crash.
package legacy

import (
	"database/sql"
	"errors"
	"fmt"
	"log/slog"
	"os"
	"path/filepath"
)

// Old and new names.
const (
	OldInternalDir = ".photofolder"
	NewInternalDir = ".photorack"
	OldVaultMarker = ".photofolder-vault"
	NewVaultMarker = ".photorack-vault"
	OldDBName      = "photofolder.db"
	NewDBName      = "photorack.db"
	OldAPKName     = "photofolder.apk"
	NewAPKName     = "photorack.apk"
)

// Paths are the locations the migration touches.
type Paths struct {
	DataDir  string
	StateDir string
	AppDir   string
}

func exists(p string) bool {
	_, err := os.Lstat(p)
	return err == nil
}

// renameIfFree renames from -> to when from exists and to does not. It reports whether a
// rename happened.
func renameIfFree(from, to string) (bool, error) {
	if !exists(from) || exists(to) {
		return false, nil
	}
	if err := os.Rename(from, to); err != nil {
		return false, err
	}
	return true, nil
}

// HasLegacyDB reports whether the state dir still has a PhotoFolder database and no PhotoRack one.
func HasLegacyDB(stateDir string) bool {
	return exists(filepath.Join(stateDir, OldDBName)) && !exists(filepath.Join(stateDir, NewDBName))
}

// MigrateFiles renames the internal data directory, the database files (only call this before
// the database is opened by this process) and the app-dir APK files. It returns a description
// of each migrated item.
func MigrateFiles(log *slog.Logger, p Paths, includeDB bool) ([]string, error) {
	var done []string
	var errs []error
	note := func(s string) {
		done = append(done, s)
		log.Info("migrated legacy PhotoFolder data", "what", s)
	}

	// Internal dir: a plain rename, or a merge when both exist (partial earlier migration).
	oldDir, newDir := filepath.Join(p.DataDir, OldInternalDir), filepath.Join(p.DataDir, NewInternalDir)
	if st, err := os.Lstat(oldDir); err == nil && st.IsDir() {
		if ok, err := renameIfFree(oldDir, newDir); err != nil {
			errs = append(errs, err)
		} else if ok {
			note(OldInternalDir + " -> " + NewInternalDir)
		} else if exists(newDir) {
			n, err := mergeDir(oldDir, newDir)
			if err != nil {
				errs = append(errs, err)
			}
			if n > 0 {
				note(fmt.Sprintf("%s: merged %d entries into %s", OldInternalDir, n, NewInternalDir))
			}
		}
	}

	if includeDB {
		// -wal and -shm first, the main file last: a crash in between leaves a state that a
		// re-run completes (the main file is still under its old name).
		for _, suf := range []string{"-wal", "-shm", ""} {
			ok, err := renameIfFree(filepath.Join(p.StateDir, OldDBName+suf), filepath.Join(p.StateDir, NewDBName+suf))
			if err != nil {
				errs = append(errs, err)
			} else if ok {
				note(OldDBName + suf + " -> " + NewDBName + suf)
			}
		}
		if exists(filepath.Join(p.StateDir, OldDBName)) && exists(filepath.Join(p.StateDir, NewDBName)) {
			log.Warn("both the old and the new database file exist; using the new one and leaving the old one untouched",
				"old", OldDBName, "new", NewDBName)
		}
	}

	if p.AppDir != "" {
		for _, suf := range []string{"", ".json"} {
			ok, err := renameIfFree(filepath.Join(p.AppDir, OldAPKName+suf), filepath.Join(p.AppDir, NewAPKName+suf))
			if err != nil {
				errs = append(errs, err)
			} else if ok {
				note(OldAPKName + suf + " -> " + NewAPKName + suf)
			}
		}
	}
	return done, errors.Join(errs...)
}

// mergeDir moves every entry of src that does not exist in dst into dst, recursing into
// directories present on both sides, and removes src when it ends up empty.
func mergeDir(src, dst string) (int, error) {
	ents, err := os.ReadDir(src)
	if err != nil {
		return 0, err
	}
	moved := 0
	for _, e := range ents {
		from, to := filepath.Join(src, e.Name()), filepath.Join(dst, e.Name())
		if !exists(to) {
			if err := os.Rename(from, to); err != nil {
				return moved, err
			}
			moved++
			continue
		}
		if e.IsDir() {
			if st, err := os.Lstat(to); err == nil && st.IsDir() {
				n, err := mergeDir(from, to)
				moved += n
				if err != nil {
					return moved, err
				}
			}
		}
	}
	os.Remove(src) // only succeeds when empty
	return moved, nil
}

// MigrateVaultDescriptors renames <vault>/.photofolder-vault to .photorack-vault for every vault
// in the registry (the vaults table). Call it after the database is open.
func MigrateVaultDescriptors(log *slog.Logger, db *sql.DB, dataDir string) ([]string, error) {
	rows, err := db.Query(`SELECT path FROM vaults`)
	if err != nil {
		return nil, err
	}
	var paths []string
	for rows.Next() {
		var p string
		if err := rows.Scan(&p); err != nil {
			rows.Close()
			return nil, err
		}
		paths = append(paths, p)
	}
	rows.Close()
	if err := rows.Err(); err != nil {
		return nil, err
	}
	var done []string
	var errs []error
	for _, rel := range paths {
		dir := filepath.Join(dataDir, filepath.FromSlash(rel))
		ok, err := renameIfFree(filepath.Join(dir, OldVaultMarker), filepath.Join(dir, NewVaultMarker))
		if err != nil {
			errs = append(errs, err)
		} else if ok {
			done = append(done, rel)
			log.Info("migrated legacy PhotoFolder data", "what", OldVaultMarker+" -> "+NewVaultMarker, "vault", rel)
		}
	}
	return done, errors.Join(errs...)
}
