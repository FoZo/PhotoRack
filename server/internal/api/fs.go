package api

import (
	"context"
	"database/sql"
	"errors"
	"io"
	"net/http"
	"os"
	"path"
	"path/filepath"
	"strconv"
	"strings"
	"syscall"
	"time"

	"github.com/go-chi/chi/v5"

	"photorack/internal/auth"
	"photorack/internal/media"
	"photorack/internal/vfs"
	"photorack/internal/zipstream"
)

func uniqueName(dirAbs, name string) string {
	if _, err := os.Lstat(filepath.Join(dirAbs, name)); os.IsNotExist(err) {
		return name
	}
	ext := filepath.Ext(name)
	base := strings.TrimSuffix(name, ext)
	if base == "" {
		base, ext = name, ""
	}
	for i := 1; i < 10000; i++ {
		c := base + " (" + strconv.Itoa(i) + ")" + ext
		if _, err := os.Lstat(filepath.Join(dirAbs, c)); os.IsNotExist(err) {
			return c
		}
	}
	return base + " (" + auth.RandomHex(4) + ")" + ext
}

// moveToTrash moves a file/dir into the trash and records it.
func (s *Server) moveToTrash(ctx context.Context, ownerID int64, rel, abs string, removeIndex bool) (string, error) {
	st, err := os.Lstat(abs)
	if err != nil {
		return "", errNotFound()
	}
	id := "t_" + auth.RandomHex(8)
	tdir := filepath.Join(s.Res.Root, vfs.InternalDir, "trash", id)
	if err := os.MkdirAll(tdir, 0o750); err != nil {
		return "", err
	}
	name := filepath.Base(abs)
	var size int64
	var mtype, fp any
	if st.IsDir() {
		size, _ = s.Lib.UsedBytes(ctx, rel)
	} else {
		size = st.Size()
		var cat, f string
		if s.DB.R.QueryRowContext(ctx, `SELECT category, fp FROM media WHERE path=?`, rel).Scan(&cat, &f) == nil {
			mtype, fp = media.TypeOf(cat), f
		} else if media.Supported(name) {
			mtype = media.TypeOf(media.Category(media.ExtOf(name)))
		}
	}
	if err := os.Rename(abs, filepath.Join(tdir, name)); err != nil {
		os.Remove(tdir)
		return "", err
	}
	// The row and the parked ACL rules are written in one transaction.
	err = s.DB.Tx(ctx, func(tx *sql.Tx) error {
		if _, err := tx.ExecContext(ctx, `INSERT INTO trash(id,owner_id,name,orig_path,is_dir,size,deleted_at,media_type,fp) VALUES(?,?,?,?,?,?,?,?,?)`,
			id, ownerID, name, rel, b2i(st.IsDir()), size, time.Now().Unix(), mtype, fp); err != nil {
			return err
		}
		if st.IsDir() {
			// Favorite folders and folder covers disappear with the folder (restore does not re-add them);
			// album folder sources stay and are reported missing until it is restored.
			for _, table := range []string{"folder_favorites", "folder_covers"} {
				if _, err := tx.ExecContext(ctx, `DELETE FROM `+table+` WHERE path = ? OR (path >= ? AND path < ?)`, rel, rel+"/", rel+"0"); err != nil {
					return err
				}
			}
		}
		if rel != vfs.SharedRoot && !strings.HasPrefix(rel, vfs.SharedRoot+"/") {
			return nil
		}
		if _, err := tx.ExecContext(ctx, `INSERT INTO trash_rules(trash_id,suffix,subject_type,subject_id,rights)
			SELECT ?, substr(path, ?), subject_type, subject_id, rights FROM shared_rules WHERE path = ? OR (path >= ? AND path < ?)`,
			id, len(rel)+1, rel, rel+"/", rel+"0"); err != nil {
			return err
		}
		_, err := tx.ExecContext(ctx, `DELETE FROM shared_rules WHERE path = ? OR (path >= ? AND path < ?)`, rel, rel+"/", rel+"0")
		return err
	})
	if err != nil {
		os.Rename(filepath.Join(tdir, name), abs)
		os.Remove(tdir)
		return "", err
	}
	s.invalidateACL()
	if removeIndex {
		s.Scan.RemovePath(ctx, rel)
	}
	return id, nil
}

// checkOverwrite verifies that the caller may replace (i.e. trash) the existing entry
// targetRel inside folder dirRel: edit and delete on the folder, read on the entry, and no
// nested folder inside it that the caller cannot access. Replacing is a delete in disguise.
func (s *Server) checkOverwrite(a *vfs.Access, dirRel, targetRel string) error {
	dr := a.RightsFor(dirRel)
	if !dr.Has(vfs.REdit) || !dr.Has(vfs.RDelete) {
		return errForbidden("overwriting requires edit and delete permission on the destination")
	}
	if !a.RightsFor(targetRel).Has(vfs.RRead) {
		return errForbidden("permission denied")
	}
	if a.ContainsDenied(targetRel) {
		return errForbidden("folder contains items you cannot access")
	}
	return nil
}

func b2i(b bool) int {
	if b {
		return 1
	}
	return 0
}

func parentRel(rel string) string {
	if i := strings.LastIndexByte(rel, '/'); i >= 0 {
		return rel[:i]
	}
	return ""
}

// mutableTarget resolves a virtual path that must exist, be non-root and readable, and
// checks that the caller holds `need` on the item's parent folder (move to rename or
// move away, delete to trash).
func (s *Server) mutableTarget(a *vfs.Access, vpath string, need vfs.Rights) (*vfs.Target, string, error) {
	t, abs, err := s.resolve(a, vpath)
	if err != nil {
		return nil, "", err
	}
	if t.IsVirtualNode() || t.Rel == t.Root || t.Virtual == "/shared" {
		return nil, "", errForbidden("this location cannot be modified")
	}
	if !t.Rights.Has(vfs.RRead) || !a.RightsFor(parentRel(t.Rel)).Has(need) {
		return nil, "", errForbidden("permission denied")
	}
	return t, abs, nil
}

func (s *Server) fsMkdir(w http.ResponseWriter, r *http.Request) error {
	var in struct{ Path string }
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	rq := getReq(r)
	a, err := s.access(r)
	if err != nil {
		return err
	}
	t, abs, err := s.resolve(a, in.Path)
	if err != nil {
		return err
	}
	if t.IsVirtualNode() || t.Rel == t.Root {
		return errConflict("already exists")
	}
	if !a.RightsFor(parentRel(t.Rel)).Has(vfs.RCreate) {
		return errForbidden("permission denied")
	}
	name := path.Base(t.Virtual)
	if err := vfs.ValidName(name); err != nil {
		return errBad("invalid folder name")
	}
	if err := os.Mkdir(abs, 0o755); err != nil {
		if os.IsExist(err) {
			return errConflict("already exists")
		}
		return err
	}
	s.Scan.WatchTree(t.Rel)
	s.Hub.Publish([]string{parentRel(t.Rel)})
	s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "mkdir", t.Rel, "")
	fj, err := s.folderFor(r.Context(), folderFilterFor(rq.User), a, t.Rel, t.Virtual, name, map[string]bool{}, t.Root)
	if err != nil {
		return err
	}
	writeJSON(w, 201, fj)
	return nil
}

func (s *Server) fsRename(w http.ResponseWriter, r *http.Request) error {
	var in struct{ Path, NewName string }
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	rq := getReq(r)
	a, err := s.access(r)
	if err != nil {
		return err
	}
	t, abs, err := s.mutableTarget(a, in.Path, vfs.RMove)
	if err != nil {
		return err
	}
	if err := vfs.ValidName(in.NewName); err != nil {
		return errBad("invalid name")
	}
	st, err := os.Lstat(abs)
	if err != nil {
		return errNotFound()
	}
	oldName := filepath.Base(abs)
	if !st.IsDir() && media.Supported(oldName) && !media.Supported(in.NewName) {
		return errBad("file extension must stay a supported media type")
	}
	if in.NewName == oldName {
		writeJSON(w, 200, map[string]string{"path": t.Virtual})
		return nil
	}
	dirAbs := filepath.Dir(abs)
	newName := uniqueName(dirAbs, in.NewName)
	if strings.EqualFold(newName, oldName) && newName != in.NewName {
		newName = in.NewName // case-only rename of the same file
	}
	newAbs := filepath.Join(dirAbs, newName)
	if err := os.Rename(abs, newAbs); err != nil {
		return err
	}
	newRel := parentRel(t.Rel) + "/" + newName
	if err := s.renameIndexed(r.Context(), t.Rel, newRel); err != nil {
		return err
	}
	s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "rename", t.Rel, newName)
	writeJSON(w, 200, map[string]string{"path": path.Dir(t.Virtual) + "/" + newName})
	if path.Dir(t.Virtual) == "/" {
		return nil
	}
	return nil
}

func copyTree(src, dst string, allowDir func(abs string) bool) error {
	st, err := os.Lstat(src)
	if err != nil {
		return err
	}
	if st.Mode()&os.ModeSymlink != 0 {
		return nil
	}
	if st.IsDir() {
		if allowDir != nil && !allowDir(src) {
			return nil
		}
		if err := os.Mkdir(dst, 0o755); err != nil {
			return err
		}
		ents, err := os.ReadDir(src)
		if err != nil {
			return err
		}
		for _, e := range ents {
			if vfs.IsIgnoredName(e.Name()) {
				continue
			}
			if err := copyTree(filepath.Join(src, e.Name()), filepath.Join(dst, e.Name()), allowDir); err != nil {
				return err
			}
		}
		return os.Chtimes(dst, st.ModTime(), st.ModTime())
	}
	if !st.Mode().IsRegular() {
		return nil
	}
	in, err := os.Open(src)
	if err != nil {
		return err
	}
	defer in.Close()
	out, err := os.OpenFile(dst, os.O_WRONLY|os.O_CREATE|os.O_EXCL, 0o644)
	if err != nil {
		return err
	}
	if _, err := io.Copy(out, in); err != nil {
		out.Close()
		os.Remove(dst)
		return err
	}
	if err := out.Close(); err != nil {
		return err
	}
	return os.Chtimes(dst, st.ModTime(), st.ModTime())
}

type moveResult struct {
	Path      string `json:"path"`
	NewPath   string `json:"newPath,omitempty"`
	Error     string `json:"error,omitempty"`
	ErrorCode string `json:"errorCode,omitempty"`
}

func (s *Server) fsMove(move bool) handlerFn {
	return func(w http.ResponseWriter, r *http.Request) error {
		var in struct {
			Paths       []string `json:"paths"`
			Destination string   `json:"destination"`
			Conflict    string   `json:"conflict"`
		}
		if err := decodeJSON(w, r, &in); err != nil {
			return err
		}
		if len(in.Paths) == 0 || len(in.Paths) > 5000 {
			return errBad("paths required (max 5000)")
		}
		if in.Conflict == "" {
			in.Conflict = "rename"
		}
		if in.Conflict != "rename" && in.Conflict != "skip" && in.Conflict != "overwrite" {
			return errBad("invalid conflict mode")
		}
		rq := getReq(r)
		a, err := s.access(r)
		if err != nil {
			return err
		}
		dt, dabs, err := s.resolve(a, in.Destination)
		if err != nil {
			return err
		}
		if dt.IsVirtualNode() {
			return errBad("invalid destination")
		}
		if !dt.Rights.Has(vfs.RCreate) {
			return errForbidden("no create permission on destination")
		}
		if rec := s.vaults.byPath(dt.Rel); rec != nil {
			return errUseVaultAPI(rec.ID) // plaintext must go through /vaults/{id}/import
		}
		if st, err := os.Stat(dabs); err != nil || !st.IsDir() {
			return errBad("destination is not a folder")
		}
		ctx := r.Context()
		results := []moveResult{}
		changed := map[string]bool{dt.Rel: true}
		for _, p := range in.Paths {
			res := moveResult{Path: p}
			var st *vfs.Target
			var sabs string
			if move {
				st, sabs, err = s.mutableTarget(a, p, vfs.RMove)
			} else {
				st, sabs, err = s.resolve(a, p)
				if err == nil && (st.IsVirtualNode() || !st.Rights.Has(vfs.RRead)) {
					err = errForbidden("cannot copy this location")
				}
			}
			if err != nil {
				me := mapErr(err)
				res.Error, res.ErrorCode = me.Msg, me.Code
				results = append(results, res)
				continue
			}
			info, err := os.Lstat(sabs)
			if err != nil {
				res.Error, res.ErrorCode = "not found", "not_found"
				results = append(results, res)
				continue
			}
			name := filepath.Base(sabs)
			if info.IsDir() && (dt.Rel == st.Rel || strings.HasPrefix(dt.Rel, st.Rel+"/")) {
				res.Error, res.ErrorCode = "cannot move or copy a folder into itself", "bad_request"
				results = append(results, res)
				continue
			}
			if s.vaultTouches(st.Rel) {
				// Vaults are never copied, never leave their owner's personal space and never
				// end up below a shared or linked folder.
				var verr string
				switch {
				case !move:
					verr = "vault folders cannot be copied"
				case dt.Root != st.Root || !strings.HasPrefix(st.Root, vfs.UsersRoot+"/"):
					verr = "vault folders cannot leave their owner's personal space"
				default:
					if bad, e := s.sharesOrLinksNear(r, dt.Rel); e != nil || bad {
						verr = "vault folders cannot be moved into shared or linked folders"
					}
				}
				if verr != "" {
					res.Error, res.ErrorCode = verr, "forbidden"
					results = append(results, res)
					continue
				}
			}
			destRel := dt.Rel + "/" + name
			destAbs := filepath.Join(dabs, name)
			dvp := strings.TrimRight(dt.Virtual, "/") + "/" + name
			if move && destRel == st.Rel {
				res.NewPath = dvp
				results = append(results, res)
				continue
			}
			if _, err := os.Lstat(destAbs); err == nil {
				switch in.Conflict {
				case "skip":
					res.Error, res.ErrorCode = "skipped", "conflict"
					results = append(results, res)
					continue
				case "overwrite":
					if s.vaultTouches(destRel) {
						res.Error, res.ErrorCode = "cannot overwrite a vault", "forbidden"
						results = append(results, res)
						continue
					}
					if err := s.checkOverwrite(a, dt.Rel, destRel); err != nil {
						me := mapErr(err)
						res.Error, res.ErrorCode = me.Msg, me.Code
						results = append(results, res)
						continue
					}
					if _, err := s.moveToTrash(ctx, rq.User.ID, destRel, destAbs, true); err != nil {
						res.Error, res.ErrorCode = "cannot overwrite", "internal"
						results = append(results, res)
						continue
					}
				default:
					name = uniqueName(dabs, name)
					destRel, destAbs = dt.Rel+"/"+name, filepath.Join(dabs, name)
					dvp = strings.TrimRight(dt.Virtual, "/") + "/" + name
				}
			}
			if move {
				// Moving a folder out of the shared space would hand over content the caller may not read.
				if info.IsDir() && a.ContainsDenied(st.Rel) && !strings.HasPrefix(destRel, "shared/") {
					res.Error, res.ErrorCode = "folder contains items you cannot access", "forbidden"
					results = append(results, res)
					continue
				}
				err = os.Rename(sabs, destAbs)
				if err != nil && errors.Is(err, syscall.EXDEV) {
					if err = copyTree(sabs, destAbs, nil); err == nil {
						err = os.RemoveAll(sabs)
					}
				}
				if err != nil {
					res.Error, res.ErrorCode = "move failed", "internal"
					results = append(results, res)
					continue
				}
				if err := s.renameIndexed(ctx, st.Rel, destRel); err != nil {
					s.Log.Error("rename index failed", "from", st.Rel, "to", destRel, "err", err)
				}
				changed[parentRel(st.Rel)] = true
				s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "move", st.Rel, destRel)
			} else {
				if err := copyTree(sabs, destAbs, s.readFilter(a)); err != nil {
					os.RemoveAll(destAbs)
					res.Error, res.ErrorCode = "copy failed", "internal"
					results = append(results, res)
					continue
				}
				if info.IsDir() {
					s.Scan.SyncTree(ctx, destRel, true)
				} else {
					s.Scan.IndexFile(ctx, destRel)
				}
			}
			res.NewPath = dvp
			results = append(results, res)
		}
		dirs := make([]string, 0, len(changed))
		for d := range changed {
			dirs = append(dirs, d)
		}
		s.Hub.Publish(dirs)
		writeJSON(w, 200, map[string]any{"results": results})
		return nil
	}
}

func (s *Server) fsDelete(w http.ResponseWriter, r *http.Request) error {
	var in struct{ Paths []string }
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	if len(in.Paths) == 0 || len(in.Paths) > 5000 {
		return errBad("paths required (max 5000)")
	}
	rq := getReq(r)
	a, err := s.access(r)
	if err != nil {
		return err
	}
	n := 0
	var firstErr error
	dirs := []string{}
	for _, p := range in.Paths {
		t, abs, err := s.mutableTarget(a, p, vfs.RDelete)
		if err == nil && s.vaultTouches(t.Rel) {
			err = errForbidden("vault folders can only be deleted through DELETE /vaults/{id}")
		}
		if err == nil && a.ContainsDenied(t.Rel) {
			err = errForbidden("folder contains items you cannot access")
		}
		if err == nil {
			_, err = s.moveToTrash(r.Context(), rq.User.ID, t.Rel, abs, true)
		}
		if err != nil {
			if firstErr == nil {
				firstErr = err
			}
			continue
		}
		n++
		dirs = append(dirs, parentRel(t.Rel))
		s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "delete", t.Rel, "")
	}
	if n == 0 && firstErr != nil {
		return firstErr
	}
	s.Hub.Publish(dirs)
	writeJSON(w, 200, map[string]int{"trashed": n})
	return nil
}

func (s *Server) fsDownload(w http.ResponseWriter, r *http.Request) error {
	var in struct {
		Paths   []string `json:"paths"`
		AlbumID int64    `json:"albumId"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	if in.AlbumID > 0 {
		return s.albumDownload(w, r, in.AlbumID)
	}
	if len(in.Paths) == 0 || len(in.Paths) > 5000 {
		return errBad("paths required (max 5000)")
	}
	a, err := s.access(r)
	if err != nil {
		return err
	}
	var targets []dlTarget
	for _, p := range in.Paths {
		t, abs, err := s.resolve(a, p)
		if err != nil {
			return err
		}
		if t.IsVirtualNode() || !t.Rights.Has(vfs.RRead) || s.vaults.byPath(t.Rel) != nil {
			return errForbidden("cannot download this location")
		}
		targets = append(targets, dlTarget{abs: abs, allowDir: s.readFilter(a)})
	}
	tok, err := s.buildDownload(targets, getReq(r).User.ID)
	if err != nil {
		return err
	}
	rq := getReq(r)
	s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "download_zip", strconv.Itoa(len(in.Paths))+" paths", "")
	writeJSON(w, 200, map[string]string{"url": "/api/v1/fs/download/" + tok})
	return nil
}

type dlTarget struct {
	abs      string
	allowDir func(abs string) bool
}

func (s *Server) buildDownload(targets []dlTarget, owner int64) (string, error) {
	used := map[string]bool{}
	e := &dlEntry{name: "photos.zip", owner: owner}
	for _, t := range targets {
		st, err := os.Lstat(t.abs)
		if err != nil || st.Mode()&os.ModeSymlink != 0 {
			return "", errNotFound()
		}
		if s.isVaultDir(t.abs) {
			return "", errNotFound()
		}
		prev := t.allowDir
		t.allowDir = func(abs string) bool { return !s.isVaultDir(abs) && (prev == nil || prev(abs)) }
		name := filepath.Base(t.abs)
		if !st.IsDir() && !media.Supported(name) {
			return "", errBad("only media files and folders can be downloaded")
		}
		e.items = append(e.items, dlItem{Abs: t.abs, Name: zipstream.UniqueName(used, name), IsDir: st.IsDir(), AllowDir: t.allowDir})
	}
	if len(e.items) == 1 && e.items[0].IsDir {
		e.name = e.items[0].Name + ".zip"
	}
	tok := s.downloads.put(e)
	if tok == "" {
		return "", errTooMany(time.Minute)
	}
	return tok, nil
}

func (s *Server) fsDownloadGet(w http.ResponseWriter, r *http.Request) error {
	// A token minted by a logged-in user only works for that user's session.
	var uid int64
	if rq, err := s.authenticate(r); err == nil {
		uid = rq.User.ID
	}
	e := s.downloads.take(chi.URLParam(r, "token"), uid)
	if e == nil {
		return errNotFound()
	}
	if e.gen != nil {
		return e.gen(r.Context(), w)
	}
	return s.streamZip(w, r, e)
}

func (s *Server) streamZip(w http.ResponseWriter, r *http.Request, e *dlEntry) error {
	var entries []zipstream.Entry
	for _, it := range e.items {
		if it.IsDir {
			if err := zipstream.ExpandDirFiltered(&entries, it.Name, it.Abs, media.Supported, it.AllowDir); err != nil {
				return err
			}
		} else {
			entries = append(entries, zipstream.Entry{Name: it.Name, Abs: it.Abs})
		}
	}
	h := w.Header()
	h.Set("Content-Type", "application/zip")
	h.Set("Content-Disposition", contentDisposition("attachment", e.name))
	h.Set("Content-Security-Policy", "sandbox")
	h.Set("Cache-Control", "no-store")
	rc := http.NewResponseController(w)
	rc.SetWriteDeadline(time.Time{})
	w.WriteHeader(200)
	if err := zipstream.Write(r.Context(), w, entries); err != nil {
		s.Log.Debug("zip stream ended", "err", err)
		if r.Context().Err() == nil {
			panic(http.ErrAbortHandler) // make the failure visible instead of a clean short archive
		}
	}
	return nil
}
