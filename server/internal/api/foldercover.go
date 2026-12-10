package api

import (
	"context"
	"net/http"
	"os"
	"path"
	"strconv"
	"strings"
	"time"

	"github.com/go-chi/chi/v5"

	"photorack/internal/library"
	"photorack/internal/vfs"
)

// Folder covers chosen by hand are stored per real folder path and are the same for everybody
// who can open the folder. Setting one needs the edit right on the folder; the item may come
// from anywhere in the folder's tree, so a parent can show a photo from a subfolder. Readers
// only see it while the item is inside the tree and visible to them (library.FolderInfo).

// coverFolder resolves the real folder rel for setting or clearing its cover: a real folder
// (not a virtual node) the caller may edit, that is neither a vault nor inside one.
func (s *Server) coverFolder(a *vfs.Access, rel string) (*vfs.Target, bool) {
	vp, ok := a.VirtualFor(rel)
	if !ok {
		return nil, false
	}
	t, err := a.Resolve(vp)
	if err != nil || t.IsVirtualNode() || t.Rel != rel || !t.Rights.Has(vfs.REdit) {
		return nil, false
	}
	if s.vaultGuard(a, rel) != nil || s.vaults.byPath(rel) != nil || s.vaults.containing(rel) != nil {
		return nil, false
	}
	return t, true
}

type coverTargetJSON struct {
	Path    string `json:"path"`
	Name    string `json:"name"`
	IsCover bool   `json:"isCover"`
}

// coverTargets lists the folders on the branch from the item's folder up to the root of its
// space whose cover the caller may set to the item, nearest first.
func (s *Server) coverTargets(ctx context.Context, a *vfs.Access, it *library.Item) []coverTargetJSON {
	out := []coverTargetJSON{}
	root, ok := vfs.RootOfReal(it.Path)
	if !ok {
		return out
	}
	for d := it.Dir; d == root || strings.HasPrefix(d, root+"/"); d = path.Dir(d) {
		if t, ok := s.coverFolder(a, d); ok {
			var cur int64
			_ = s.DB.R.QueryRowContext(ctx, `SELECT media_id FROM folder_covers WHERE path=?`, d).Scan(&cur)
			out = append(out, coverTargetJSON{Path: t.Virtual, Name: s.virtualName(a, t), IsCover: cur == it.ID})
		}
		if d == root {
			break
		}
	}
	return out
}

// mediaCoverFolders implements GET /media/{id}/cover-folders.
func (s *Server) mediaCoverFolders(w http.ResponseWriter, r *http.Request) error {
	ia, err := s.itemAccessFor(r, chi.URLParam(r, "id"), vfs.RRead)
	if err != nil {
		return err
	}
	folders := []coverTargetJSON{}
	if !ia.AlbumOnly {
		folders = s.coverTargets(r.Context(), ia.A, ia.It)
	}
	writeJSON(w, 200, map[string]any{"folders": folders})
	return nil
}

// folderCoverSet implements PUT /folders/cover ({"path","mediaId"}).
func (s *Server) folderCoverSet(w http.ResponseWriter, r *http.Request) error {
	var in struct {
		Path    string `json:"path"`
		MediaID int64  `json:"mediaId"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	if in.MediaID <= 0 {
		return errBad("mediaId is required")
	}
	ia, err := s.itemAccessFor(r, strconv.FormatInt(in.MediaID, 10), vfs.RRead)
	if err != nil {
		return err
	}
	if ia.AlbumOnly {
		return errForbidden("permission denied")
	}
	t, err := ia.A.Resolve(in.Path)
	if err != nil {
		return err
	}
	if _, ok := s.coverFolder(ia.A, t.Rel); !ok || t.IsVirtualNode() {
		return errForbidden("permission denied")
	}
	abs, err := s.Res.Abs(t.Rel, t.Root)
	if err != nil {
		return errNotFound()
	}
	if st, err := os.Stat(abs); err != nil || !st.IsDir() {
		return errNotFound()
	}
	if !strings.HasPrefix(ia.It.Path, t.Rel+"/") {
		return errBad("the item is not inside this folder")
	}
	_, err = s.DB.W.ExecContext(r.Context(), `INSERT INTO folder_covers(path, media_id, set_by, set_at) VALUES(?,?,?,?)
		ON CONFLICT(path) DO UPDATE SET media_id=excluded.media_id, set_by=excluded.set_by, set_at=excluded.set_at`,
		t.Rel, ia.It.ID, getReq(r).User.ID, time.Now().Unix())
	if err != nil {
		return err
	}
	w.WriteHeader(204)
	return nil
}

// folderCoverClear implements DELETE /folders/cover?path=: the folder goes back to its
// automatic cover.
func (s *Server) folderCoverClear(w http.ResponseWriter, r *http.Request) error {
	a, err := s.access(r)
	if err != nil {
		return err
	}
	t, err := a.Resolve(r.URL.Query().Get("path"))
	if err != nil {
		return err
	}
	if _, ok := s.coverFolder(a, t.Rel); !ok || t.IsVirtualNode() {
		return errForbidden("permission denied")
	}
	if _, err := s.DB.W.ExecContext(r.Context(), `DELETE FROM folder_covers WHERE path=?`, t.Rel); err != nil {
		return err
	}
	w.WriteHeader(204)
	return nil
}
