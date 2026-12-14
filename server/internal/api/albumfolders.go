package api

import (
	"context"
	"database/sql"
	"net/http"
	"os"
	"path"
	"strconv"
	"time"

	"github.com/go-chi/chi/v5"

	"photorack/internal/library"
	"photorack/internal/vfs"
)

// albumFolderJSON is a linked folder source of an album as one viewer may see it. Path is the
// viewer's virtual path ("" when the viewer cannot address it, e.g. the owner lost access);
// Folder is the card object, only filled for GET /albums/{id}.
type albumFolderJSON struct {
	ID        int64       `json:"id"`
	Name      string      `json:"name"`
	Path      string      `json:"path"`
	Recursive bool        `json:"recursive"`
	Missing   bool        `json:"missing"`
	Folder    *folderJSON `json:"folder"`
}

// albumFoldersOut lists the linked folder sources visible to the viewer. The owner sees all of
// them; everybody else only those they can read themselves AND where the owner may share, so a
// folder path is never revealed to somebody who could not open it.
func (s *Server) albumFoldersOut(ctx context.Context, a *vfs.Access, f library.Filter, alb *albumRow, perm string, cards bool) []albumFolderJSON {
	out := []albumFolderJSON{}
	srcs := s.albumSources(ctx, alb.ID)
	if len(srcs) == 0 || a == nil {
		return out
	}
	var oa *vfs.Access
	if perm != "owner" {
		if oa = s.ownerAccess(ctx, alb.OwnerID); oa == nil {
			return out
		}
	}
	marks := map[string]bool(nil)
	for _, src := range srcs {
		e, ok := s.albumFolderEntry(ctx, a, oa, f, src, perm == "owner", cards, &marks)
		if ok {
			out = append(out, e)
		}
	}
	return out
}

func (s *Server) albumFolderEntry(ctx context.Context, a, oa *vfs.Access, f library.Filter, src albumSrc, isOwner, cards bool, marks *map[string]bool) (albumFolderJSON, bool) {
	e := albumFolderJSON{ID: src.ID, Name: path.Base(src.Path), Recursive: src.Recursive}
	vp, vok := a.VirtualFor(src.Path)
	if !isOwner {
		if !vok || !a.RightsFor(src.Path).Has(vfs.RRead) || oa == nil || !oa.RightsFor(src.Path).Has(vfs.RShare) {
			return e, false
		}
		if s.vaults.byPath(src.Path) != nil || s.vaults.containing(src.Path) != nil {
			return e, false
		}
	}
	e.Missing = true
	if vok {
		e.Path = vp
		if root, rok := vfs.RootOfReal(src.Path); rok && s.vaults.byPath(src.Path) == nil && s.vaults.containing(src.Path) == nil {
			if abs, err := s.Res.Abs(src.Path, root); err == nil {
				if st, err := os.Stat(abs); err == nil && st.IsDir() {
					e.Missing = false
				}
			}
		}
	}
	if cards && !e.Missing {
		if *marks == nil {
			*marks = s.sharedMarks(ctx, a.UserID)
		}
		if fj, ok := s.folderCard(ctx, f, a, src.Path, *marks); ok {
			e.Folder = &fj
		} else if !isOwner {
			return e, false
		}
	}
	return e, true
}

// linkTarget resolves the folder a client wants to link or snapshot. Vault folders (and
// anything inside) are refused with 403 for their owner and 404 for everybody else.
func (s *Server) albumFolderTarget(a *vfs.Access, vpath string) (*vfs.Target, error) {
	t, err := a.Resolve(vpath)
	if err != nil {
		return nil, err
	}
	if t.IsVirtualNode() {
		return nil, errBad("this location cannot be added")
	}
	if rec := s.vaults.byPath(t.Rel); rec != nil {
		return t, s.vaultRefusal(a, rec.OwnerID)
	}
	if rec := s.vaults.containing(t.Rel); rec != nil {
		return t, s.vaultRefusal(a, rec.OwnerID)
	}
	abs, err := s.Res.Abs(t.Rel, t.Root)
	if err != nil {
		return nil, err
	}
	if st, err := os.Stat(abs); err != nil || !st.IsDir() {
		return nil, errNotFound()
	}
	return t, nil
}

func (s *Server) vaultRefusal(a *vfs.Access, owner int64) error {
	if owner != a.UserID {
		return errNotFound()
	}
	return errForbidden("vault folders cannot be added to albums")
}

func (s *Server) albumFolderAdd(w http.ResponseWriter, r *http.Request) error {
	alb, perm, a, err := s.albumFromRequest(r)
	if err != nil {
		return err
	}
	if perm == "read" {
		return errForbidden("read-only album")
	}
	var in struct {
		Path      string `json:"path"`
		Recursive bool   `json:"recursive"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	t, err := s.albumFolderTarget(a, in.Path)
	if err != nil {
		return err
	}
	if !t.Rights.Has(vfs.RRead) {
		return errForbidden("permission denied")
	}
	var oa *vfs.Access
	if alb.OwnerID != a.UserID {
		if oa = s.ownerAccess(r.Context(), alb.OwnerID); oa == nil {
			return errNotFound()
		}
		if !oa.RightsFor(t.Rel).Has(vfs.RRead) {
			return errForbidden("the album owner cannot read this folder")
		}
	}
	var id int64
	status := 201
	err = s.DB.Tx(r.Context(), func(tx *sql.Tx) error {
		e := tx.QueryRowContext(r.Context(), `SELECT id FROM album_folders WHERE album_id=? AND path=?`, alb.ID, t.Rel).Scan(&id)
		if e == nil {
			status = 200
			_, e = tx.ExecContext(r.Context(), `UPDATE album_folders SET recursive=? WHERE id=?`, b2i(in.Recursive), id)
			return e
		}
		if e != sql.ErrNoRows {
			return e
		}
		var n int
		if e := tx.QueryRowContext(r.Context(), `SELECT COUNT(*) FROM album_folders WHERE album_id=?`, alb.ID).Scan(&n); e != nil {
			return e
		}
		if n >= maxAlbumFolders {
			return errConflict("too many linked folders")
		}
		res, e := tx.ExecContext(r.Context(), `INSERT INTO album_folders(album_id,path,recursive,added_by,created_at) VALUES(?,?,?,?,?)`,
			alb.ID, t.Rel, b2i(in.Recursive), a.UserID, time.Now().Unix())
		if e != nil {
			return e
		}
		id, _ = res.LastInsertId()
		return nil
	})
	if err != nil {
		return err
	}
	s.touchAlbum(r.Context(), alb.ID)
	rq := getReq(r)
	s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "album_folder_add", strconv.FormatInt(alb.ID, 10), t.Rel)
	var marks map[string]bool
	e, _ := s.albumFolderEntry(r.Context(), a, oa, folderFilterFor(rq.User), albumSrc{ID: id, Path: t.Rel, Recursive: in.Recursive}, oa == nil, false, &marks)
	writeJSON(w, status, e)
	return nil
}

func (s *Server) albumFolderRemove(w http.ResponseWriter, r *http.Request) error {
	alb, perm, _, err := s.albumFromRequest(r)
	if err != nil {
		return err
	}
	if perm == "read" {
		return errForbidden("read-only album")
	}
	id, err := strconv.ParseInt(chi.URLParam(r, "sourceId"), 10, 64)
	if err != nil {
		return errNotFound()
	}
	res, err := s.DB.W.ExecContext(r.Context(), `DELETE FROM album_folders WHERE id=? AND album_id=?`, id, alb.ID)
	if err != nil {
		return err
	}
	if n, _ := res.RowsAffected(); n == 0 {
		return errNotFound()
	}
	s.touchAlbum(r.Context(), alb.ID)
	w.WriteHeader(204)
	return nil
}

// albumFolderItems is the snapshot mode: it adds the media currently in the given folders as
// explicit items. Folders the caller cannot read and vault folders are skipped silently.
func (s *Server) albumFolderItems(w http.ResponseWriter, r *http.Request) error {
	alb, perm, a, err := s.albumFromRequest(r)
	if err != nil {
		return err
	}
	if perm == "read" {
		return errForbidden("read-only album")
	}
	var in struct {
		Paths     []string `json:"paths"`
		Recursive bool     `json:"recursive"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	if len(in.Paths) == 0 || len(in.Paths) > 200 {
		return errBad("paths required (max 200)")
	}
	rq := getReq(r)
	f := folderFilterFor(rq.User)
	which := "all"
	if a.FullAccess {
		which = "library"
	}
	sc := a.Scope(which)
	seen := map[int64]bool{}
	var ids []int64
	for _, p := range in.Paths {
		t, err := s.albumFolderTarget(a, p)
		if err != nil {
			if e := mapErr(err); e.Status == 400 || e.Status == 403 || e.Status == 404 {
				if e.Status == 400 && p == "" {
					return err
				}
				continue
			}
			return err
		}
		if !t.Rights.Has(vfs.RRead) {
			continue
		}
		q := library.Query{Scope: &sc, Order: "m.taken_at ASC, m.id ASC", Limit: 20001}
		if in.Recursive {
			q.Where, q.Args = "m.path >= ? AND m.path < ?", []any{t.Rel + "/", t.Rel + "0"}
		} else {
			q.Dir = t.Rel
		}
		items, err := s.Lib.List(r.Context(), f, q)
		if err != nil {
			return err
		}
		for _, it := range items {
			if !seen[it.ID] {
				seen[it.ID] = true
				ids = append(ids, it.ID)
			}
		}
		if len(ids) > 20000 {
			return errBad("too many photos (max 20000)")
		}
	}
	n := 0
	err = s.DB.Tx(r.Context(), func(tx *sql.Tx) error {
		var e error
		n, e = s.addAlbumItems(r.Context(), tx, a, alb, ids)
		return e
	})
	if err != nil {
		return err
	}
	if n > 0 {
		s.touchAlbum(r.Context(), alb.ID)
	}
	writeJSON(w, 200, map[string]int{"added": n})
	return nil
}
