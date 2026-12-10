package api

import (
	"context"
	"database/sql"
	"strings"

	"photorack/internal/vfs"
)

// retargetTx rewrites ACL rule, share and link paths after oldRel moved to newRel.
// It runs in the caller's transaction so the index and the references change atomically.
//   - rules live in the shared space only: they follow a move inside it and are dropped when
//     the folder leaves it;
//   - shares only exist on personal folders: they follow moves within the same personal
//     space and are dropped otherwise;
//   - links follow the path (their owner is re-checked at every access).
func retargetTx(ctx context.Context, tx *sql.Tx, oldRel, newRel string) error {
	rewrite := func(table string) error {
		_, err := tx.ExecContext(ctx, `UPDATE `+table+` SET path = ? || substr(path, ?) WHERE path = ? OR (path >= ? AND path < ?)`,
			newRel, len(oldRel)+1, oldRel, oldRel+"/", oldRel+"0")
		return err
	}
	drop := func(table string) error {
		_, err := tx.ExecContext(ctx, `DELETE FROM `+table+` WHERE path = ? OR (path >= ? AND path < ?)`, oldRel, oldRel+"/", oldRel+"0")
		return err
	}
	inShared := func(p string) bool { return p == vfs.SharedRoot || strings.HasPrefix(p, vfs.SharedRoot+"/") }
	var err error
	if inShared(oldRel) {
		if inShared(newRel) {
			err = rewrite("shared_rules")
		} else {
			err = drop("shared_rules")
		}
		if err != nil {
			return err
		}
	}
	oldRoot, _ := vfs.RootOfReal(oldRel)
	newRoot, _ := vfs.RootOfReal(newRel)
	if oldRoot == newRoot && oldRoot != vfs.SharedRoot {
		err = rewrite("shares")
	} else {
		err = drop("shares")
	}
	if err != nil {
		return err
	}
	if err := rewrite("links"); err != nil {
		return err
	}
	// Favorite folders, album folder sources and folder covers follow the folder wherever it goes
	// (access is re-checked on every read). A row that would collide with an existing one is dropped.
	for _, table := range []string{"folder_favorites", "album_folders", "folder_covers"} {
		if _, err := tx.ExecContext(ctx, `UPDATE OR IGNORE `+table+` SET path = ? || substr(path, ?) WHERE path = ? OR (path >= ? AND path < ?)`,
			newRel, len(oldRel)+1, oldRel, oldRel+"/", oldRel+"0"); err != nil {
			return err
		}
		if err := drop(table); err != nil {
			return err
		}
	}
	return rewrite("vaults") // vault roots follow renames and moves inside their owner's space
}

// renameIndexed renames the index rows and rewrites all path references in one transaction.
func (s *Server) renameIndexed(ctx context.Context, oldRel, newRel string) error {
	err := s.Scan.RenamePathWith(ctx, oldRel, newRel, func(tx *sql.Tx) error {
		return retargetTx(ctx, tx, oldRel, newRel)
	})
	s.invalidateACL()
	s.vaults.reload()
	return err
}

// readFilter returns a predicate for zip/copy walks that skips folders the caller cannot read.
func (s *Server) readFilter(a *vfs.Access) func(abs string) bool {
	return func(abs string) bool {
		rel, ok := s.Res.RelOf(abs)
		if !ok {
			return false
		}
		return a.RightsFor(rel).Has(vfs.RRead) && !s.isVaultDir(abs)
	}
}
