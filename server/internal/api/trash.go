package api

import (
	"database/sql"
	"net/http"
	"os"
	"path/filepath"
	"strings"
	"time"

	"github.com/go-chi/chi/v5"

	"photorack/internal/library"
	"photorack/internal/media"
	"photorack/internal/vfs"
)

type trashRow struct {
	ID        string
	OwnerID   int64
	Name      string
	Orig      string
	IsDir     bool
	Size      int64
	DeletedAt int64
	MType     *string
	FP        *string
}

func (s *Server) trashRows(r *http.Request, a *vfs.Access) ([]trashRow, error) {
	rows, err := s.DB.R.QueryContext(r.Context(), `SELECT id,owner_id,name,orig_path,is_dir,size,deleted_at,media_type,fp FROM trash ORDER BY deleted_at DESC`)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	var out []trashRow
	for rows.Next() {
		var t trashRow
		var d int
		if err := rows.Scan(&t.ID, &t.OwnerID, &t.Name, &t.Orig, &d, &t.Size, &t.DeletedAt, &t.MType, &t.FP); err != nil {
			return nil, err
		}
		t.IsDir = d != 0
		// Visible (and restorable/purgeable) to whoever holds the delete right on the original
		// parent folder; owners of personal folders have it implicitly.
		if a.RightsFor(parentRel(t.Orig)).Has(vfs.RDelete) || ((a.IsAdmin || a.FullAccess) && parentRel(t.Orig) == "users") {
			out = append(out, t)
		}
	}
	if err := rows.Err(); err != nil {
		return nil, err
	}
	return s.filterTrashByRules(r, a, out)
}

// trashRulesFor loads the ACL rules parked with the given trash entries, keyed by entry id,
// with absolute (original) rule paths.
func (s *Server) trashRulesFor(r *http.Request, rows []trashRow) (map[string][]vfs.Rule, error) {
	orig := map[string]string{}
	for _, t := range rows {
		orig[t.ID] = t.Orig
	}
	rs, err := s.DB.R.QueryContext(r.Context(), `SELECT trash_id, suffix, subject_type, subject_id, rights FROM trash_rules`)
	if err != nil {
		return nil, err
	}
	defer rs.Close()
	out := map[string][]vfs.Rule{}
	for rs.Next() {
		var id, suffix, typ string
		var subj int64
		var rt int
		if err := rs.Scan(&id, &suffix, &typ, &subj, &rt); err != nil {
			return nil, err
		}
		o, ok := orig[id]
		if !ok {
			continue
		}
		ru := vfs.Rule{Path: o + suffix, Type: vfs.SubjectUser, Subject: subj, Rights: vfs.Rights(rt)}
		if typ == "group" {
			ru.Type = vfs.SubjectGroup
		}
		out[id] = append(out[id], ru)
	}
	return out, rs.Err()
}

// filterTrashByRules hides trash entries the viewer could not have read before deletion:
// the parked rules of the trashed subtree are evaluated for the viewer together with the live
// rules above it. Hidden entries are also not restorable or purgeable by that viewer.
func (s *Server) filterTrashByRules(r *http.Request, a *vfs.Access, rows []trashRow) ([]trashRow, error) {
	if len(rows) == 0 || a.IsAdmin || a.FullAccess {
		return rows, nil
	}
	parked, err := s.trashRulesFor(r, rows)
	if err != nil {
		return nil, err
	}
	out := rows[:0:0]
	for _, t := range rows {
		extra := parked[t.ID]
		if len(extra) == 0 {
			out = append(out, t)
			continue
		}
		rs := a.Rules.With(extra)
		ok := true
		paths := map[string]bool{t.Orig: true}
		for _, e := range extra {
			paths[e.Path] = true
		}
		for p := range paths {
			if rt, _, _ := rs.Resolve(a.UserID, a.Groups, p); !rt.Has(vfs.RRead) {
				ok = false
				break
			}
		}
		if ok {
			out = append(out, t)
		}
	}
	return out, nil
}

// restoreRules re-applies the parked rules of a trash entry to the restored path.
func (s *Server) restoreRules(r *http.Request, id, newRel string) {
	if newRel != vfs.SharedRoot && !strings.HasPrefix(newRel, vfs.SharedRoot+"/") {
		return
	}
	s.DB.W.ExecContext(r.Context(), `INSERT OR IGNORE INTO shared_rules(path,subject_type,subject_id,rights)
		SELECT ? || suffix, subject_type, subject_id, rights FROM trash_rules WHERE trash_id = ?`, newRel, id)
	s.invalidateACL()
}

func (s *Server) trashList(w http.ResponseWriter, r *http.Request) error {
	a, err := s.access(r)
	if err != nil {
		return err
	}
	rows, err := s.trashRows(r, a)
	if err != nil {
		return err
	}
	items := []map[string]any{}
	for _, t := range rows {
		op, ok := a.VirtualFor(t.Orig)
		if !ok {
			op = "/" + t.Orig
		}
		var mt any
		if t.MType != nil {
			mt = *t.MType
		}
		items = append(items, map[string]any{"id": t.ID, "name": t.Name, "originalPath": op, "isDir": t.IsDir, "size": t.Size,
			"deletedAt": rfc3339(time.Unix(t.DeletedAt, 0)), "mediaType": mt})
	}
	writeJSON(w, 200, map[string]any{"items": items})
	return nil
}

func (s *Server) findTrash(r *http.Request, a *vfs.Access, id string) (*trashRow, error) {
	if !strings.HasPrefix(id, "t_") || strings.ContainsAny(id, "/\\.") {
		return nil, errNotFound()
	}
	rows, err := s.trashRows(r, a)
	if err != nil {
		return nil, err
	}
	for i := range rows {
		if rows[i].ID == id {
			return &rows[i], nil
		}
	}
	return nil, errNotFound()
}

func (s *Server) trashPath(t *trashRow) string {
	return filepath.Join(s.Res.Root, vfs.InternalDir, "trash", t.ID, t.Name)
}

func (s *Server) trashThumb(w http.ResponseWriter, r *http.Request) error {
	a, err := s.access(r)
	if err != nil {
		return err
	}
	t, err := s.findTrash(r, a, chi.URLParam(r, "id"))
	if err != nil {
		return err
	}
	if t.IsDir || t.MType == nil || !media.Supported(t.Name) {
		return errNotFound()
	}
	ext := media.ExtOf(t.Name)
	abs := s.trashPath(t)
	fp := ""
	if t.FP != nil {
		fp = *t.FP
	}
	if fp == "" {
		st, err := os.Stat(abs)
		if err != nil {
			return errNotFound()
		}
		if fp, err = media.Fingerprint(abs, st.Size()); err != nil {
			return errNotFound()
		}
	}
	it := &library.Item{FP: fp, Ext: ext, Category: media.Category(ext)}
	it.ID = 0
	return s.serveThumb(w, r, it, abs, "sm")
}

// ensureDirs creates missing directories for rel (a real path) within root.
func (s *Server) ensureDirs(rel, root string) (string, error) {
	parts := strings.Split(rel, "/")
	cur := ""
	var abs string
	for _, p := range parts {
		if cur == "" {
			cur = p
		} else {
			cur += "/" + p
		}
		if cur == root || !strings.HasPrefix(cur, root) {
			continue
		}
		a, err := s.Res.Abs(cur, root)
		if err != nil {
			return "", err
		}
		if _, err := os.Stat(a); os.IsNotExist(err) {
			if err := os.Mkdir(a, 0o755); err != nil {
				return "", err
			}
		}
		abs = a
	}
	return abs, nil
}

func (s *Server) trashRestore(w http.ResponseWriter, r *http.Request) error {
	var in struct {
		IDs []string `json:"ids"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	a, err := s.access(r)
	if err != nil {
		return err
	}
	rq := getReq(r)
	n := 0
	dirs := []string{}
	for _, id := range in.IDs {
		t, err := s.findTrash(r, a, id)
		if err != nil {
			continue
		}
		parent := parentRel(t.Orig)
		if !a.RightsFor(parent).Has(vfs.RDelete) || s.vaults.byPath(parent) != nil || s.vaults.containing(parent) != nil {
			continue
		}
		root, ok := a.RootFor(parent)
		if !ok {
			continue
		}
		pabs, err := s.ensureDirs(parent, root)
		if err != nil || pabs == "" {
			if pabs, err = s.Res.Abs(parent, root); err != nil {
				continue
			}
		}
		name := uniqueName(pabs, t.Name)
		src := s.trashPath(t)
		if err := os.Rename(src, filepath.Join(pabs, name)); err != nil {
			continue
		}
		os.Remove(filepath.Dir(src))
		rel := parent + "/" + name
		s.restoreRules(r, t.ID, rel)
		s.DB.W.ExecContext(r.Context(), `DELETE FROM trash WHERE id=?`, t.ID)
		if t.IsDir {
			s.Scan.SyncTree(r.Context(), rel, true)
		} else {
			s.Scan.IndexFile(r.Context(), rel)
		}
		dirs = append(dirs, parent)
		n++
		s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "trash_restore", rel, "")
	}
	s.Hub.Publish(dirs)
	writeJSON(w, 200, map[string]int{"restored": n})
	return nil
}

func (s *Server) trashPurge(w http.ResponseWriter, r *http.Request) error {
	var in struct {
		IDs []string `json:"ids"`
	}
	if r.ContentLength != 0 {
		if err := decodeJSON(w, r, &in); err != nil {
			return err
		}
	}
	a, err := s.access(r)
	if err != nil {
		return err
	}
	rows, err := s.trashRows(r, a)
	if err != nil {
		return err
	}
	want := map[string]bool{}
	for _, id := range in.IDs {
		want[id] = true
	}
	rq := getReq(r)
	n := 0
	for _, t := range rows {
		if len(want) > 0 && !want[t.ID] {
			continue
		}
		if err := os.RemoveAll(filepath.Join(s.Res.Root, vfs.InternalDir, "trash", t.ID)); err != nil {
			continue
		}
		if _, err := s.DB.W.ExecContext(r.Context(), `DELETE FROM trash WHERE id=?`, t.ID); err == nil {
			n++
			s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "trash_purge", t.Orig, "")
		}
	}
	writeJSON(w, 200, map[string]int{"purged": n})
	return nil
}

var _ = sql.ErrNoRows
