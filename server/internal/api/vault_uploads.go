package api

import (
	"net/http"
	"os"
	"path/filepath"
	"strconv"
	"strings"
	"time"

	"photorack/internal/auth"
	"photorack/internal/media"
	"photorack/internal/vault"
	"photorack/internal/vfs"
)

// Uploads into a vault: the chunks are collected in the 0700 scratch directory (never in the
// data directory), and on complete the file is encrypted into the vault. The DB row only
// carries an opaque target (vault root + upload id), the real name and folder live in RAM.

type vaultUpload struct {
	vaultID  int64
	dirID    string
	name     string
	conflict string
}

type vaultUploadTargetT struct {
	rec *vaultRec
	st  *vault.Store
	sub string // vault relative folder path as typed by the client
}

func fileExists(p string) bool {
	_, err := os.Stat(p)
	return err == nil
}

func (s *Server) vaultPartPath(id string) string {
	return filepath.Join(s.vaultTmpDir(), vaultTmpPrefix+"up-"+id+".part")
}

// vaultUploadTarget detects an upload directory inside a vault. It returns nil for normal
// folders, 404 for foreign vaults and 423 / 409 for a locked or busy vault.
func (s *Server) vaultUploadTarget(r *http.Request, a *vfs.Access, directory string) (*vaultUploadTargetT, error) {
	t, err := a.Resolve(directory)
	if err != nil || t.IsVirtualNode() {
		return nil, nil // normal handling reports the error
	}
	rec := s.vaults.byPath(t.Rel)
	if rec == nil {
		rec = s.vaults.containing(t.Rel)
	}
	if rec == nil {
		return nil, nil
	}
	if rec.OwnerID != a.UserID {
		return nil, errNotFound()
	}
	st := s.vaults.storeFor(rec, getReq(r).Session.ID, true)
	if st == nil {
		return nil, errVaultLocked(rec.ID)
	}
	if s.vaults.busy(rec.ID) {
		return nil, errVaultBusy()
	}
	sub := strings.TrimPrefix(t.Rel, rec.Path)
	if sub == "" {
		sub = "/"
	}
	return &vaultUploadTargetT{rec, st, sub}, nil
}

func (s *Server) vaultUploadCreate(w http.ResponseWriter, r *http.Request, vt *vaultUploadTargetT, in uploadIn, modified *int64) error {
	rq := getReq(r)
	dirID, ok := vt.st.ResolveDir(vt.sub)
	if !ok {
		return errBad("directory does not exist")
	}
	if in.RelativePath != "" {
		parts := strings.Split(strings.Trim(in.RelativePath, "/"), "/")
		if len(parts) > 12 || parts[len(parts)-1] != in.Filename {
			return errBad("invalid relativePath")
		}
		for _, p := range parts[:len(parts)-1] {
			if vfs.ValidName(p) != nil {
				return errBad("invalid relativePath")
			}
			var err error
			if dirID, err = vt.st.EnsureDir(dirID, p); err != nil {
				return err
			}
		}
	}
	if in.Conflict == "skip" && vt.st.NameTaken(dirID, in.Filename, "", "") {
		writeJSON(w, 200, map[string]any{"status": "skipped"})
		return nil
	}
	var open int
	s.DB.R.QueryRowContext(r.Context(), `SELECT COUNT(*) FROM uploads WHERE user_id=?`, rq.User.ID).Scan(&open)
	if open > 500 {
		return errTooMany(time.Minute)
	}
	id := "u_" + auth.RandomHex(12)
	f, err := os.OpenFile(s.vaultPartPath(id), os.O_CREATE|os.O_EXCL|os.O_WRONLY, 0o600)
	if err != nil {
		if os.IsNotExist(err) {
			os.MkdirAll(s.vaultTmpDir(), 0o700)
			f, err = os.OpenFile(s.vaultPartPath(id), os.O_CREATE|os.O_EXCL|os.O_WRONLY, 0o600)
		}
		if err != nil {
			return err
		}
	}
	f.Close()
	_, err = s.DB.W.ExecContext(r.Context(), `INSERT INTO uploads(id,user_id,target_path,size,offset,sha1,modified_at,conflict,updated_at) VALUES(?,?,?,?,0,?,?,?,?)`,
		id, rq.User.ID, vt.rec.Path+"/"+id, in.Size, nullStr(in.SHA1), modified, in.Conflict, time.Now().Unix())
	if err != nil {
		os.Remove(s.vaultPartPath(id))
		return err
	}
	s.vaults.uploads.Store(id, &vaultUpload{vaultID: vt.rec.ID, dirID: dirID, name: in.Filename, conflict: in.Conflict})
	writeJSON(w, 200, map[string]any{"status": "created", "uploadId": id, "chunkSize": chunkSize, "offset": 0})
	return nil
}

// vaultUploadComplete encrypts the finished part file into the vault and always removes the
// plaintext part afterwards (also on errors, except while the vault is merely locked so the
// client can unlock and retry).
func (s *Server) vaultUploadComplete(w http.ResponseWriter, r *http.Request, u *upload, vu *vaultUpload, part string) error {
	rec := s.vaults.get(vu.vaultID)
	rq := getReq(r)
	if rec == nil || rec.OwnerID != rq.User.ID {
		s.dropUpload(r, u.ID)
		return errNotFound()
	}
	st := s.vaults.storeFor(rec, rq.Session.ID, true)
	if st == nil {
		return errVaultLocked(rec.ID)
	}
	if s.vaults.busy(rec.ID) {
		return errVaultBusy()
	}
	defer s.dropUpload(r, u.ID) // removes the plaintext part and the DB row
	if pf, err := os.Open(part); err == nil {
		head := make([]byte, 512)
		n, _ := pf.Read(head)
		pf.Close()
		if !sniffOK(media.ExtOf(vu.name), head[:n]) {
			return &apiError{Status: 415, Code: "unsupported_type", Msg: "file content does not match its type"}
		}
	}
	if _, ok := st.Folder(vu.dirID); vu.dirID != "" && !ok {
		return errBad("directory does not exist")
	}
	mtime := time.Now()
	if u.Modified != nil {
		mtime = time.Unix(*u.Modified, 0)
	}
	var old *vault.Item
	if vu.conflict == "overwrite" {
		if p, ok := st.PathOfDir(vu.dirID); ok {
			if it, ok := st.ResolveItem(strings.TrimRight(p, "/") + "/" + vu.name); ok {
				old = &it
			}
		}
	}
	it, err := s.vaultIngest(r.Context(), st, vu.dirID, vu.name, part, mtime)
	if err != nil {
		s.Log.Warn("vault upload failed", "vault", rec.ID)
		return &apiError{Status: 415, Code: "unsupported_type", Msg: "cannot store this file"}
	}
	if old != nil {
		st.DeleteItem(old.ID)
		if st.RenameItem(it.ID, vu.name) == nil {
			if x, ok := st.Item(it.ID); ok {
				it = &x
			}
		}
	}
	st.Flush()
	s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "vault_upload", "vault:"+strconv.FormatInt(rec.ID, 10), "")
	writeJSON(w, 200, map[string]any{"status": "done", "vaultItem": s.vaultItemOut(r, rec, st, *it)})
	return nil
}
