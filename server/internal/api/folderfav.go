package api

import (
	"context"
	"net/http"
	"os"
	"time"

	"photorack/internal/library"
	"photorack/internal/vfs"
)

// Favorite folders are stored per user by real (root-relative) path. A favorite never grants
// access: every read goes through folderCard, which re-resolves the path with the caller's
// current rights.

// isFolderFavorite reports whether the user marked the real folder path as favorite.
func (s *Server) isFolderFavorite(ctx context.Context, userID int64, rel string) bool {
	if userID == 0 {
		return false
	}
	var x int
	return s.DB.R.QueryRowContext(ctx, `SELECT 1 FROM folder_favorites WHERE user_id=? AND path=?`, userID, rel).Scan(&x) == nil
}

// folderCard describes the real folder rel for the caller, or reports false when the caller
// cannot open it (no read right, gone, inside a vault, somebody else's vault root).
func (s *Server) folderCard(ctx context.Context, f library.Filter, a *vfs.Access, rel string, marks map[string]bool) (folderJSON, bool) {
	vp, ok := a.VirtualFor(rel)
	if !ok {
		return folderJSON{}, false
	}
	t, err := a.Resolve(vp)
	if err != nil || t.IsVirtualNode() || t.Rel != rel || !t.Rights.Has(vfs.RRead) {
		return folderJSON{}, false
	}
	if s.vaultGuard(a, rel) != nil || s.vaults.containing(rel) != nil {
		return folderJSON{}, false
	}
	abs, err := s.Res.Abs(rel, t.Root)
	if err != nil {
		return folderJSON{}, false
	}
	if st, err := os.Stat(abs); err != nil || !st.IsDir() {
		return folderJSON{}, false
	}
	fj, err := s.folderFor(ctx, f, a, rel, vp, s.virtualName(a, t), marks, t.Root)
	if err != nil {
		return folderJSON{}, false
	}
	return fj, true
}

// favoriteFolders lists the caller's favorite folders that still exist and are readable.
func (s *Server) favoriteFolders(ctx context.Context, f library.Filter, a *vfs.Access) []folderJSON {
	out := []folderJSON{}
	rows, err := s.DB.R.QueryContext(ctx, `SELECT path FROM folder_favorites WHERE user_id=? ORDER BY created_at DESC, path`, a.UserID)
	if err != nil {
		return out
	}
	var paths []string
	for rows.Next() {
		var p string
		if rows.Scan(&p) == nil {
			paths = append(paths, p)
		}
	}
	rows.Close()
	marks := s.sharedMarks(ctx, a.UserID)
	for _, p := range paths {
		if fj, ok := s.folderCard(ctx, f, a, p, marks); ok {
			out = append(out, fj)
		}
	}
	return out
}

// folderFavoriteSet implements PUT/DELETE /folders/favorite.
func (s *Server) folderFavoriteSet(on bool) handlerFn {
	return func(w http.ResponseWriter, r *http.Request) error {
		var in struct {
			Path string `json:"path"`
		}
		if r.Method == http.MethodDelete && r.URL.Query().Get("path") != "" {
			in.Path = r.URL.Query().Get("path")
		} else if err := decodeJSON(w, r, &in); err != nil {
			return err
		}
		a, err := s.access(r)
		if err != nil {
			return err
		}
		t, abs, err := s.resolve(a, in.Path)
		if err != nil {
			return err
		}
		if t.IsVirtualNode() {
			return errBad("this location cannot be a favorite")
		}
		uid := getReq(r).User.ID
		if !on {
			_, err := s.DB.W.ExecContext(r.Context(), `DELETE FROM folder_favorites WHERE user_id=? AND path=?`, uid, t.Rel)
			if err != nil {
				return err
			}
			w.WriteHeader(204)
			return nil
		}
		if !t.Rights.Has(vfs.RRead) {
			return errForbidden("permission denied")
		}
		if st, err := os.Stat(abs); err != nil || !st.IsDir() {
			return errNotFound()
		}
		if _, err := s.DB.W.ExecContext(r.Context(), `INSERT OR IGNORE INTO folder_favorites(user_id,path,created_at) VALUES(?,?,?)`, uid, t.Rel, time.Now().Unix()); err != nil {
			return err
		}
		w.WriteHeader(204)
		return nil
	}
}
