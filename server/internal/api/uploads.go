package api

import (
	"bytes"
	"context"
	"database/sql"
	"encoding/hex"
	"io"
	"net/http"
	"os"
	"path"
	"path/filepath"
	"regexp"
	"strconv"
	"strings"
	"sync"
	"syscall"
	"time"

	"github.com/go-chi/chi/v5"

	"photorack/internal/auth"
	"photorack/internal/db"
	"photorack/internal/library"
	"photorack/internal/media"
	"photorack/internal/vfs"
)

const chunkSize = 8 << 20

var sha1Re = regexp.MustCompile(`^[0-9a-f]{40}$`)
var rangeRe = regexp.MustCompile(`^bytes (\d+)-(\d+)/(\d+)$`)

type upload struct {
	ID       string
	UserID   int64
	Target   string // real rel path
	Size     int64
	Offset   int64
	SHA1     string
	Modified *int64
	Conflict string
	Updated  int64
}

func (s *Server) uploadLock(id string) *sync.Mutex {
	m, _ := s.upLocks.LoadOrStore(id, &sync.Mutex{})
	return m.(*sync.Mutex)
}

func (s *Server) partPath(id string) string {
	// Parts of uploads into a vault live in the 0700 scratch directory, never in the data dir.
	if vp := s.vaultPartPath(id); fileExists(vp) {
		return vp
	}
	return filepath.Join(s.Res.Root, vfs.InternalDir, "uploads", id+".part")
}

func (s *Server) loadUpload(r *http.Request, id string) (*upload, error) {
	if !strings.HasPrefix(id, "u_") || len(id) > 40 || strings.ContainsAny(id, "/\\.") {
		return nil, errNotFound()
	}
	var u upload
	var mod sql.NullInt64
	var sh sql.NullString
	err := s.DB.R.QueryRowContext(r.Context(), `SELECT id,user_id,target_path,size,offset,sha1,modified_at,conflict,updated_at FROM uploads WHERE id=? AND user_id=?`,
		id, getReq(r).User.ID).Scan(&u.ID, &u.UserID, &u.Target, &u.Size, &u.Offset, &sh, &mod, &u.Conflict, &u.Updated)
	if err != nil {
		return nil, errNotFound()
	}
	u.SHA1 = sh.String
	if mod.Valid {
		v := mod.Int64
		u.Modified = &v
	}
	if time.Since(time.Unix(u.Updated, 0)) > 24*time.Hour {
		s.dropUpload(r, u.ID)
		return nil, errNotFound()
	}
	return &u, nil
}

func (s *Server) dropUpload(r *http.Request, id string) {
	os.Remove(s.partPath(id))
	s.DB.W.ExecContext(r.Context(), `DELETE FROM uploads WHERE id=?`, id)
	s.upLocks.Delete(id)
	s.vaults.uploads.Delete(id)
}

type uploadIn struct {
	Directory    string `json:"directory"`
	Filename     string `json:"filename"`
	Size         int64  `json:"size"`
	RelativePath string `json:"relativePath"`
	SHA1         string `json:"sha1"`
	ModifiedAt   string `json:"modifiedAt"`
	Conflict     string `json:"conflict"`
	Dedupe       bool   `json:"dedupe"`
	// Reuse answers with a copy the caller can already see, wherever it is, and places nothing:
	// for adding a photo to an album, where only the item matters (see reuseExisting).
	Reuse bool `json:"reuse"`
}

func (s *Server) uploadCreate(w http.ResponseWriter, r *http.Request) error {
	var in uploadIn
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	rq := getReq(r)
	if err := vfs.ValidName(in.Filename); err != nil {
		return errBad("invalid filename")
	}
	if !media.Supported(in.Filename) {
		return &apiError{Status: 415, Code: "unsupported_type", Msg: "file type not supported"}
	}
	if in.Size < 0 {
		return errBad("invalid size")
	}
	if in.Size > s.Cfg.MaxUploadBytes {
		return &apiError{Status: 413, Code: "payload_too_large", Msg: "file too large"}
	}
	in.SHA1 = strings.ToLower(in.SHA1)
	if in.SHA1 != "" && !sha1Re.MatchString(in.SHA1) {
		return errBad("invalid sha1")
	}
	if in.Conflict == "" {
		in.Conflict = "rename"
	}
	if in.Conflict != "rename" && in.Conflict != "skip" && in.Conflict != "overwrite" {
		return errBad("invalid conflict mode")
	}
	var modified *int64
	if in.ModifiedAt != "" {
		t, err := time.Parse(time.RFC3339, in.ModifiedAt)
		if err != nil {
			return errBad("invalid modifiedAt")
		}
		v := t.Unix()
		if v < 0 || t.After(time.Now().Add(48*time.Hour)) {
			v = time.Now().Unix()
		}
		modified = &v
	}
	a, err := s.access(r)
	if err != nil {
		return err
	}
	if vt, err := s.vaultUploadTarget(r, a, in.Directory); err != nil {
		return err
	} else if vt != nil {
		return s.vaultUploadCreate(w, r, vt, in, modified)
	}
	dt, _, err := s.resolve(a, in.Directory)
	if err != nil {
		return err
	}
	if dt.IsVirtualNode() {
		return errBad("invalid directory")
	}
	if !dt.Rights.Has(vfs.RCreate) {
		return errForbidden("no create permission")
	}
	// Intermediate folders from relativePath.
	rel := dt.Rel
	if in.RelativePath != "" {
		rp := strings.Trim(in.RelativePath, "/")
		parts := strings.Split(rp, "/")
		if len(parts) > 12 {
			return errBad("relativePath too deep")
		}
		if parts[len(parts)-1] != in.Filename {
			return errBad("relativePath must end with filename")
		}
		for _, p := range parts[:len(parts)-1] {
			if err := vfs.ValidName(p); err != nil {
				return errBad("invalid relativePath")
			}
			// Every intermediate folder needs create rights before anything is looked up or
			// created, whether it exists or not (no existence oracle for denied folders).
			if !a.RightsFor(rel).Has(vfs.RCreate) {
				return errForbidden("no create permission")
			}
			rel += "/" + p
			abs, err := s.Res.Abs(rel, dt.Root)
			if err != nil {
				return err
			}
			if err := os.Mkdir(abs, 0o755); err != nil && !os.IsExist(err) {
				return err
			} else if err == nil {
				s.Scan.WatchTree(rel)
			} else if !a.RightsFor(rel).Has(vfs.RCreate) {
				return errForbidden("no create permission")
			}
		}
		if !a.RightsFor(rel).Has(vfs.RCreate) {
			return errForbidden("no create permission")
		}
	}
	dirAbs, err := s.Res.Abs(rel, dt.Root)
	if err != nil {
		return err
	}
	if st, err := os.Stat(dirAbs); err != nil || !st.IsDir() {
		return errBad("directory does not exist")
	}
	name := in.Filename
	if _, err := os.Lstat(filepath.Join(dirAbs, name)); err == nil {
		switch in.Conflict {
		case "skip":
			writeJSON(w, 200, map[string]any{"status": "skipped"})
			return nil
		case "rename":
			name = uniqueName(dirAbs, name)
		case "overwrite":
			if err := s.checkOverwrite(a, rel, rel+"/"+name); err != nil {
				return err
			}
		}
	}
	if in.Reuse && in.SHA1 != "" {
		if done, err := s.reuseExisting(w, r, a, in.SHA1); done || err != nil {
			return err
		}
	}
	// Quota is checked against the personal space of the target owner; the sizes of the
	// uploads that are still open count as already used so parallel uploads cannot exceed it.
	if dt.Kind == vfs.KindPersonal && rq.User.QuotaBytes != nil {
		if err := s.checkQuota(r.Context(), a, rq.User, "", in.Size); err != nil {
			return err
		}
	}
	// The same content is already in the library: place it here (reflink or hard link) or
	// report it, instead of receiving the bytes again.
	if in.Dedupe && in.SHA1 != "" && in.Conflict != "overwrite" {
		if done, err := s.placeExisting(w, r, a, rel, dirAbs, name, in.SHA1, modified); done || err != nil {
			return err
		}
	}
	if err := s.checkFreeDisk(r.Context(), in.Size); err != nil {
		return err
	}
	var open int
	s.DB.R.QueryRowContext(r.Context(), `SELECT COUNT(*) FROM uploads WHERE user_id=?`, rq.User.ID).Scan(&open)
	if open >= maxOpenUploads {
		return errTooMany(time.Minute)
	}
	id := "u_" + auth.RandomHex(12)
	os.MkdirAll(filepath.Dir(s.partPath(id)), 0o750)
	f, err := os.OpenFile(s.partPath(id), os.O_CREATE|os.O_EXCL|os.O_WRONLY, 0o640)
	if err != nil {
		return err
	}
	f.Close()
	_, err = s.DB.W.ExecContext(r.Context(), `INSERT INTO uploads(id,user_id,target_path,size,offset,sha1,modified_at,conflict,updated_at) VALUES(?,?,?,?,0,?,?,?,?)`,
		id, rq.User.ID, rel+"/"+name, in.Size, nullStr(in.SHA1), modified, in.Conflict, time.Now().Unix())
	if err != nil {
		os.Remove(s.partPath(id))
		return err
	}
	writeJSON(w, 200, map[string]any{"status": "created", "uploadId": id, "chunkSize": chunkSize, "offset": 0})
	return nil
}

// maxOpenUploads bounds the number of unfinished uploads per user.
const maxOpenUploads = 50

// checkQuota verifies used + reserved (open uploads into the personal space, except
// exceptID) + size against the user's quota.
func (s *Server) checkQuota(ctx context.Context, a *vfs.Access, u *auth.User, exceptID string, size int64) error {
	if u.QuotaBytes == nil {
		return nil
	}
	pr := a.PersonalRoot()
	used, _ := s.Lib.UsedBytes(ctx, pr)
	var reserved int64
	s.DB.R.QueryRowContext(ctx, `SELECT COALESCE(SUM(size),0) FROM uploads WHERE user_id=? AND id<>? AND target_path >= ? AND target_path < ?`,
		u.ID, exceptID, pr+"/", pr+"0").Scan(&reserved)
	if used+reserved+size > *u.QuotaBytes {
		return &apiError{Status: 403, Code: "quota_exceeded", Msg: "storage quota exceeded"}
	}
	return nil
}

// checkFreeDisk refuses an upload that would eat into the configured free-space reserve of
// the data volume, counting what the other open uploads still have to write.
func (s *Server) checkFreeDisk(ctx context.Context, size int64) error {
	if s.Cfg.MinFreeBytes <= 0 {
		return nil
	}
	var st syscall.Statfs_t
	if syscall.Statfs(s.Res.Root, &st) != nil {
		return nil
	}
	free := int64(st.Bavail) * int64(st.Bsize)
	var pending int64
	s.DB.R.QueryRowContext(ctx, `SELECT COALESCE(SUM(size-offset),0) FROM uploads`).Scan(&pending)
	if free-pending-size < s.Cfg.MinFreeBytes {
		return &apiError{Status: 507, Code: "insufficient_storage", Msg: "not enough free disk space on the server"}
	}
	return nil
}

func nullStr(s string) any {
	if s == "" {
		return nil
	}
	return s
}

func (s *Server) uploadStatus(w http.ResponseWriter, r *http.Request) error {
	u, err := s.loadUpload(r, chi.URLParam(r, "id"))
	if err != nil {
		return err
	}
	writeJSON(w, 200, map[string]any{"offset": u.Offset, "size": u.Size})
	return nil
}

func (s *Server) uploadChunk(w http.ResponseWriter, r *http.Request) error {
	u, err := s.loadUpload(r, chi.URLParam(r, "id"))
	if err != nil {
		return err
	}
	lk := s.uploadLock(u.ID)
	lk.Lock()
	defer lk.Unlock()
	// Re-read the offset under the lock.
	if err := s.DB.R.QueryRowContext(r.Context(), `SELECT offset FROM uploads WHERE id=?`, u.ID).Scan(&u.Offset); err != nil {
		return errNotFound()
	}
	m := rangeRe.FindStringSubmatch(r.Header.Get("Content-Range"))
	if m == nil {
		return errBad("Content-Range header required (bytes start-end/total)")
	}
	start, _ := strconv.ParseInt(m[1], 10, 64)
	end, _ := strconv.ParseInt(m[2], 10, 64)
	total, _ := strconv.ParseInt(m[3], 10, 64)
	if total != u.Size || end < start || end >= total || end-start+1 > chunkSize {
		return errBad("invalid Content-Range")
	}
	if start != u.Offset {
		return &apiError{Status: 409, Code: "conflict", Msg: "offset mismatch, current offset " + strconv.FormatInt(u.Offset, 10),
			Extra: map[string]any{"offset": u.Offset}}
	}
	f, err := os.OpenFile(s.partPath(u.ID), os.O_WRONLY, 0)
	if err != nil {
		return errNotFound()
	}
	defer f.Close()
	if _, err := f.Seek(start, io.SeekStart); err != nil {
		return err
	}
	body := http.MaxBytesReader(w, r.Body, chunkSize)
	n, err := io.Copy(f, body)
	if err != nil {
		// Keep what was written only if complete; otherwise truncate back to the known offset.
		f.Truncate(u.Offset)
		return errBad("upload interrupted")
	}
	if n != end-start+1 {
		f.Truncate(u.Offset)
		return errBad("body length does not match Content-Range")
	}
	u.Offset = start + n
	if _, err := s.DB.W.ExecContext(r.Context(), `UPDATE uploads SET offset=?, updated_at=? WHERE id=?`, u.Offset, time.Now().Unix(), u.ID); err != nil {
		return err
	}
	writeJSON(w, 200, map[string]any{"offset": u.Offset})
	return nil
}

// sniffOK rejects content that clearly is not media (scripts, markup, executables).
func sniffOK(ext string, head []byte) bool {
	h := bytes.TrimLeft(head, "\xef\xbb\xbf \t\r\n")
	low := bytes.ToLower(h[:min(len(h), 64)])
	for _, bad := range []string{"<?xml", "<html", "<!doctype", "<svg", "<script", "#!", "mz", "\x7felf"} {
		if bytes.HasPrefix(low, []byte(bad)) {
			return false
		}
	}
	has := func(prefix string) bool { return bytes.HasPrefix(head, []byte(prefix)) }
	switch ext {
	case "jpg", "jpeg":
		return has("\xff\xd8\xff")
	case "png":
		return has("\x89PNG\r\n\x1a\n")
	case "gif":
		return has("GIF87a") || has("GIF89a")
	case "webp":
		return has("RIFF") && len(head) >= 12 && string(head[8:12]) == "WEBP"
	case "bmp":
		return has("BM")
	}
	if media.Category(ext) == media.CatVideo {
		// Only binary containers ffmpeg can be pinned to; manifests/playlists/text are refused.
		return media.SniffContainer(head) != ""
	}
	return true
}

// imageExtOf names the image format of head by its signature: "" when it is none of the formats
// a photo is commonly saved as.
func imageExtOf(head []byte) string {
	has := func(prefix string) bool { return bytes.HasPrefix(head, []byte(prefix)) }
	switch {
	case has("\xff\xd8\xff"):
		return "jpg"
	case has("\x89PNG\r\n\x1a\n"):
		return "png"
	case has("GIF87a"), has("GIF89a"):
		return "gif"
	case has("RIFF") && len(head) >= 12 && string(head[8:12]) == "WEBP":
		return "webp"
	case len(head) >= 12 && string(head[4:8]) == "ftyp":
		switch string(head[8:12]) {
		case "heic", "heix", "heim", "heis", "mif1", "msf1":
			return "heic"
		case "avif", "avis":
			return "avif"
		}
	}
	return ""
}

// uploadExt is the extension an uploaded file is stored with. An image whose name says one format
// and whose content is another (messaging apps save WebP or HEIC pictures as .jpg) keeps its name
// with the extension of what it really is: thumbnails and edits pick the decoder by extension.
// ok is false for content that must be refused.
func uploadExt(ext string, head []byte) (string, bool) {
	if sniffOK(ext, head) {
		return ext, true
	}
	if media.Category(ext) != media.CatImage {
		return "", false
	}
	if real := imageExtOf(head); real != "" && sniffOK(real, head) {
		return real, true
	}
	return "", false
}

func (s *Server) uploadComplete(w http.ResponseWriter, r *http.Request) error {
	u, err := s.loadUpload(r, chi.URLParam(r, "id"))
	if err != nil {
		return err
	}
	lk := s.uploadLock(u.ID)
	lk.Lock()
	defer lk.Unlock()
	rq := getReq(r)
	a, err := s.access(r)
	if err != nil {
		return err
	}
	part := s.partPath(u.ID)
	st, err := os.Stat(part)
	if err != nil {
		return errNotFound()
	}
	if st.Size() != u.Size {
		return errBad("upload incomplete: have " + strconv.FormatInt(st.Size(), 10) + " of " + strconv.FormatInt(u.Size, 10) + " bytes")
	}
	f, err := os.Open(part)
	if err != nil {
		return err
	}
	head := make([]byte, 512)
	n, _ := io.ReadFull(f, head)
	head = head[:n]
	ext, extOK := uploadExt(media.ExtOf(u.Target), head)
	_, inVault := s.vaults.uploads.Load(u.ID)
	if !extOK || (inVault && ext != media.ExtOf(u.Target)) {
		f.Close()
		s.dropUpload(r, u.ID)
		return &apiError{Status: 415, Code: "unsupported_type", Msg: "file content does not match its type"}
	}
	sum := ""
	if u.SHA1 != "" {
		f.Seek(0, io.SeekStart)
		sum, err = media.SHA1Reader(r.Context(), f)
		if err != nil {
			f.Close()
			return err
		}
		if sum != u.SHA1 {
			f.Close()
			s.dropUpload(r, u.ID)
			return errBad("sha1 mismatch")
		}
	}
	f.Close()
	if v, ok := s.vaults.uploads.Load(u.ID); ok {
		return s.vaultUploadComplete(w, r, u, v.(*vaultUpload), part)
	}
	// Re-validate permissions and the target directory at completion time.
	dirRel := parentRel(u.Target)
	if rec := s.vaults.byPath(dirRel); rec != nil || s.vaults.containing(dirRel) != nil {
		// The folder became (part of) a vault after the upload started: never write plaintext into it.
		s.dropUpload(r, u.ID)
		return &apiError{Status: 409, Code: "use_vault_api", Msg: "the target folder is now a vault"}
	}
	dirRights := a.RightsFor(dirRel)
	if !dirRights.Has(vfs.RCreate) {
		return errForbidden("no create permission")
	}
	root, ok := a.RootFor(dirRel)
	if !ok {
		return errForbidden("no access")
	}
	dirAbs, err := s.Res.Abs(dirRel, root)
	if err != nil {
		return err
	}
	name := path.Base(u.Target)
	if ext != media.ExtOf(name) {
		name = strings.TrimSuffix(name, path.Ext(name)) + "." + ext
	}
	finalAbs := filepath.Join(dirAbs, name)
	finalRel := dirRel + "/" + name
	if u.Modified != nil {
		mt := time.Unix(*u.Modified, 0)
		os.Chtimes(part, mt, mt)
	}
	os.Chmod(part, 0o644)
	if rq.User.QuotaBytes != nil && strings.HasPrefix(finalRel, a.PersonalRoot()+"/") {
		if err := s.checkQuota(r.Context(), a, rq.User, u.ID, u.Size); err != nil {
			return err
		}
	}
	if _, err := os.Lstat(finalAbs); err == nil && u.Conflict == "overwrite" {
		if err := s.checkOverwrite(a, dirRel, finalRel); err != nil {
			return err
		}
		if st, e := os.Lstat(finalAbs); e != nil || !st.Mode().IsRegular() {
			return errForbidden("only a file can be overwritten by an upload")
		}
		if _, err := s.moveToTrash(r.Context(), rq.User.ID, finalRel, finalAbs, false); err != nil {
			return err
		}
	}
	for tries := 0; ; tries++ {
		// os.Link fails when the target exists, so a concurrent writer is never clobbered.
		err = os.Link(part, finalAbs)
		if err == nil {
			os.Remove(part)
			break
		}
		if os.IsExist(err) && tries < 50 {
			name = uniqueName(dirAbs, name)
			finalAbs, finalRel = filepath.Join(dirAbs, name), dirRel+"/"+name
			continue
		}
		if !os.IsExist(err) && tries == 0 {
			// Hard links unsupported (some network filesystems): fall back to rename.
			if _, e := os.Lstat(finalAbs); e == nil {
				name = uniqueName(dirAbs, name)
				finalAbs, finalRel = filepath.Join(dirAbs, name), dirRel+"/"+name
			}
			if err = os.Rename(part, finalAbs); err != nil {
				return err
			}
			break
		}
		return err
	}
	s.DB.W.ExecContext(r.Context(), `DELETE FROM uploads WHERE id=?`, u.ID)
	s.upLocks.Delete(u.ID)
	id, err := s.Scan.IndexFile(r.Context(), finalRel)
	if err != nil {
		return err
	}
	if sum != "" {
		s.DB.W.ExecContext(r.Context(), `UPDATE media SET sha1=? WHERE id=?`, sum, id)
		s.mergeUpload(id, finalRel, sum)
	}
	s.Jobs.MetaNow(r.Context(), id)
	s.Jobs.Wake()
	s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "upload", finalRel, strconv.FormatInt(u.Size, 10))
	if !inVault {
		s.noteSharedAdd(rq.User.ID, displayName(rq.User.Username, rq.User.DisplayName), dirRel)
	}
	m, err := s.reload(r, a, id)
	if err != nil {
		return err
	}
	writeJSON(w, 200, map[string]any{"status": "done", "media": m})
	return nil
}

func (s *Server) uploadDelete(w http.ResponseWriter, r *http.Request) error {
	u, err := s.loadUpload(r, chi.URLParam(r, "id"))
	if err != nil {
		return err
	}
	lk := s.uploadLock(u.ID)
	lk.Lock()
	defer lk.Unlock()
	s.dropUpload(r, u.ID)
	w.WriteHeader(204)
	return nil
}

func (s *Server) backupCheck(w http.ResponseWriter, r *http.Request) error {
	var in struct {
		SHA1s []string `json:"sha1s"`
		// Directory is the backup folder (newer apps). With it, existing lists only the files
		// already inside it while the server can place the others there (see placeExisting);
		// the app then sends those through the upload, which returns at once without the bytes.
		Directory string `json:"directory"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	if len(in.SHA1s) > 5000 {
		return errBad("at most 5000 hashes")
	}
	clean := make([]string, 0, len(in.SHA1s))
	for _, h := range in.SHA1s {
		h = strings.ToLower(h)
		if _, err := hex.DecodeString(h); err != nil || len(h) != 40 {
			return errBad("invalid sha1")
		}
		clean = append(clean, h)
	}
	a, err := s.access(r)
	if err != nil {
		return err
	}
	prefix := a.PersonalRoot()
	placing := in.Directory != "" && s.Dupes.Enabled()
	if placing {
		t, _, err := s.resolve(a, in.Directory)
		if err != nil {
			// The folder does not exist yet: nothing is inside it.
			writeJSON(w, 200, map[string]any{"existing": []string{}, "placing": true})
			return nil
		}
		prefix = t.Rel
	}
	ex, err := s.Lib.ExistingSHA1s(r.Context(), prefix, clean)
	if err != nil {
		return err
	}
	out := map[string]any{"existing": ex, "placing": placing}
	if placing {
		// Elsewhere: the rest that the caller can see somewhere in the library, which the upload
		// will place instead of receiving (lets the app say how much really has to be sent).
		in := make(map[string]bool, len(ex))
		for _, h := range ex {
			in[h] = true
		}
		rest := make([]string, 0, len(clean))
		for _, h := range clean {
			if !in[h] {
				rest = append(rest, h)
			}
		}
		el, err := s.visibleSHA1s(r, a, rest)
		if err != nil {
			return err
		}
		out["elsewhere"] = el
	}
	writeJSON(w, 200, out)
	return nil
}

// visibleSHA1s returns which of sums the caller can see anywhere (personal space, shared space,
// folders shared with them).
func (s *Server) visibleSHA1s(r *http.Request, a *vfs.Access, sums []string) ([]string, error) {
	out := []string{}
	if len(sums) == 0 {
		return out, nil
	}
	seen := map[string]bool{}
	sc := a.Scope("all")
	f := filterFor(getReq(r).User)
	for i := 0; i < len(sums); i += 400 {
		chunk := sums[i:min(i+400, len(sums))]
		args := make([]any, len(chunk))
		for j, h := range chunk {
			args[j] = h
		}
		items, err := s.Lib.List(r.Context(), f, library.Query{Scope: &sc, Where: "m.sha1 IN (" + db.Placeholders(len(chunk)) + ")", Args: args, NoFilter: true, Collapse: true, Limit: len(chunk) * 2})
		if err != nil {
			return nil, err
		}
		for _, m := range items {
			if m.SHA1 != nil && !seen[*m.SHA1] {
				seen[*m.SHA1] = true
				out = append(out, *m.SHA1)
			}
		}
	}
	return out, nil
}
