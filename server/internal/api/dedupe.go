package api

import (
	"context"
	"encoding/json"
	"errors"
	"net/http"
	"os"
	"path/filepath"
	"sort"
	"strconv"
	"strings"
	"sync"
	"time"

	"photorack/internal/dedupe"
	"photorack/internal/library"
	"photorack/internal/vfs"
)

// kvDedupe holds the admin's dedupe.Settings.
const kvDedupe = "dedupe_settings"

// initDedupe puts the stored settings in effect.
func (s *Server) initDedupe() {
	if s.Dupes == nil {
		s.Dupes = dedupe.New(dedupe.Defaults())
	}
	if s.DB == nil {
		return
	}
	var raw string
	if s.DB.R.QueryRowContext(context.Background(), `SELECT value FROM kv WHERE key=?`, kvDedupe).Scan(&raw) != nil || raw == "" {
		return
	}
	st := dedupe.Defaults()
	if json.Unmarshal([]byte(raw), &st) == nil && st.Validate() == nil {
		s.Dupes.Set(st)
	}
}

// spaceOf is the space a library path belongs to: "users/<name>" or "shared". It is the
// containment root for Res.Abs and decides whether two files may become one (hard link).
func spaceOf(rel string) string {
	parts := strings.SplitN(rel, "/", 3)
	if parts[0] == vfs.UsersRoot && len(parts) > 1 {
		return parts[0] + "/" + parts[1]
	}
	return parts[0]
}

func (s *Server) libAbs(rel string) (string, error) { return s.Res.Abs(rel, spaceOf(rel)) }

// sameContent lists the files with this content that the caller can read, their own first.
func (s *Server) sameContent(r *http.Request, a *vfs.Access, sum string) ([]library.Item, error) {
	sc := a.Scope("all")
	cands, err := s.Lib.List(r.Context(), filterFor(getReq(r).User), library.Query{Scope: &sc, Where: "m.sha1 = ?", Args: []any{sum}, NoFilter: true, Limit: 50, Order: "m.id"})
	if err != nil {
		return nil, err
	}
	pr := a.PersonalRoot()
	sort.SliceStable(cands, func(i, j int) bool {
		return strings.HasPrefix(cands[i].Path, pr+"/") && !strings.HasPrefix(cands[j].Path, pr+"/")
	})
	return cands, nil
}

// reuseExisting answers an upload with a file the caller already has or sees, without putting
// another copy into the destination folder. done is false when there is none.
func (s *Server) reuseExisting(w http.ResponseWriter, r *http.Request, a *vfs.Access, sum string) (bool, error) {
	cands, err := s.sameContent(r, a, sum)
	if err != nil {
		return false, err
	}
	for i := range cands {
		if m, ok := toMedia(a, &cands[i]); ok {
			writeJSON(w, 200, map[string]any{"status": "exists", "media": m})
			return true, nil
		}
	}
	return false, nil
}

// placeExisting puts a file the caller can read that has the same content as an upload into
// the upload's destination instead of receiving it again. done is false when nothing was
// placed and the upload must go on.
func (s *Server) placeExisting(w http.ResponseWriter, r *http.Request, a *vfs.Access, dirRel, dirAbs, name, sum string, modified *int64) (bool, error) {
	rq := getReq(r)
	cands, err := s.sameContent(r, a, sum)
	if err != nil || len(cands) == 0 {
		return false, err
	}
	pr := a.PersonalRoot()
	// Already in the destination folder (an earlier upload or placement).
	for i := range cands {
		if cands[i].Dir == dirRel {
			if m, ok := toMedia(a, &cands[i]); ok {
				writeJSON(w, 200, map[string]any{"status": "exists", "media": m})
				return true, nil
			}
		}
	}
	var mt time.Time
	if modified != nil {
		mt = time.Unix(*modified, 0)
	}
	if s.Dupes.Enabled() {
		for i := range cands {
			c := &cands[i]
			src, err := s.libAbs(c.Path)
			if err != nil {
				continue
			}
			for tries := 0; tries < 5; tries++ {
				method, err := s.Dupes.Place(src, filepath.Join(dirAbs, name), mt)
				if os.IsExist(err) {
					name = uniqueName(dirAbs, name)
					continue
				}
				if errors.Is(err, dedupe.ErrUnsupported) {
					break
				}
				if err != nil {
					s.Log.Warn("placing an existing file failed", "src", c.Path, "err", err)
					break
				}
				rel := dirRel + "/" + name
				id, err := s.Scan.IndexFile(r.Context(), rel)
				if err != nil {
					return false, err
				}
				s.DB.W.ExecContext(r.Context(), `UPDATE media SET sha1=? WHERE id=?`, sum, id)
				s.Jobs.MetaNow(r.Context(), id)
				s.Jobs.Wake()
				s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "upload_placed", rel, string(method)+" "+c.Path)
				m, err := s.reload(r, a, id)
				if err != nil {
					return false, err
				}
				writeJSON(w, 200, map[string]any{"status": "exists", "placed": method, "media": m})
				return true, nil
			}
		}
	}
	// Nothing placed: a copy in the caller's own space still counts as backed up (as before);
	// one only in a shared folder does not, others may delete it.
	for i := range cands {
		if strings.HasPrefix(cands[i].Path, pr+"/") {
			if m, ok := toMedia(a, &cands[i]); ok {
				writeJSON(w, 200, map[string]any{"status": "exists", "media": m})
				return true, nil
			}
		}
	}
	return false, nil
}

// mergeUpload lets a finished upload share its blocks with an identical file anywhere in the
// library. Only block sharing (reflink): the files stay separate, users notice nothing.
func (s *Server) mergeUpload(id int64, rel, sum string) {
	if s.Dupes == nil || !s.Dupes.Settings().MergeUploads || !s.Dupes.Enabled() {
		return
	}
	go func() {
		ctx, cancel := context.WithTimeout(context.Background(), 10*time.Minute)
		defer cancel()
		var orig string
		if s.DB.R.QueryRowContext(ctx, `SELECT path FROM media WHERE sha1=? AND id<>? ORDER BY id LIMIT 1`, sum, id).Scan(&orig) != nil {
			return
		}
		oa, err1 := s.libAbs(orig)
		na, err2 := s.libAbs(rel)
		if err1 != nil || err2 != nil {
			return
		}
		if _, err := s.Dupes.Merge(oa, na, false); err != nil && !errors.Is(err, dedupe.ErrUnsupported) {
			s.Log.Debug("merging an upload failed", "path", rel, "err", err)
		}
	}()
}

// ---- admin ----

// dupJob is the state of the admin's scan or merge run.
type dupJob struct {
	mu       sync.Mutex
	Running  bool   `json:"running"`
	Kind     string `json:"kind"` // scan | merge
	Started  int64  `json:"started"`
	Finished int64  `json:"finished,omitempty"`
	Error    string `json:"error,omitempty"`
	// Scan results.
	Groups    int   `json:"groups"`    // contents present more than once
	Files     int   `json:"files"`     // files beyond the first of each group
	Bytes     int64 `json:"bytes"`     // their size
	Unhashed  int   `json:"unhashed"`  // files without a checksum yet (not compared)
	Done      int   `json:"done"`      // merge progress (files handled)
	Merged    int   `json:"merged"`    // files that now share blocks or became a hard link
	Hardlinks int   `json:"hardlinks"` // of them, hard links
	Saved     int64 `json:"saved"`     // bytes no longer stored twice
	Already   int   `json:"already"`   // merged before
	Skipped   int   `json:"skipped"`   // not possible here (filesystem, different spaces)
	Failed    int   `json:"failed"`
}

// reset starts a new run; the caller holds j.mu.
func (j *dupJob) reset(kind string) {
	j.Running, j.Kind, j.Started, j.Finished, j.Error = true, kind, time.Now().Unix(), 0, ""
	j.Groups, j.Files, j.Bytes, j.Unhashed = 0, 0, 0, 0
	j.Done, j.Merged, j.Hardlinks, j.Saved, j.Already, j.Skipped, j.Failed = 0, 0, 0, 0, 0, 0, 0
}

func (j *dupJob) snapshot() dupJob {
	j.mu.Lock()
	defer j.mu.Unlock()
	return dupJob{Running: j.Running, Kind: j.Kind, Started: j.Started, Finished: j.Finished, Error: j.Error, Groups: j.Groups, Files: j.Files,
		Bytes: j.Bytes, Unhashed: j.Unhashed, Done: j.Done, Merged: j.Merged, Hardlinks: j.Hardlinks, Saved: j.Saved, Already: j.Already, Skipped: j.Skipped, Failed: j.Failed}
}

func (s *Server) dupJobState() *dupJob {
	s.dupOnce.Do(func() { s.dupJob = &dupJob{} })
	return s.dupJob
}

func (s *Server) adminDedupeGet(w http.ResponseWriter, r *http.Request) error {
	dir := filepath.Join(s.Res.Root, vfs.InternalDir)
	os.MkdirAll(dir, 0o750)
	writeJSON(w, 200, map[string]any{
		"settings": s.Dupes.Settings(),
		"caps":     dedupe.Probe(dir),
		"job":      s.dupJobState().snapshot(),
	})
	return nil
}

func (s *Server) adminDedupePut(w http.ResponseWriter, r *http.Request) error {
	var in dedupe.Settings
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	if err := in.Validate(); err != nil {
		return errBad(err.Error())
	}
	b, _ := json.Marshal(in)
	if err := s.kvPut(r.Context(), kvDedupe, string(b)); err != nil {
		return err
	}
	s.Dupes.Set(in)
	rq := getReq(r)
	s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "admin_dedupe", "", "mode="+in.Mode+" copy="+strconv.FormatBool(in.AllowCopy)+" mergeUploads="+strconv.FormatBool(in.MergeUploads))
	return s.adminDedupeGet(w, r)
}

// adminDedupeStart starts a scan (kind=scan) or a merge of all duplicates (kind=merge).
func (s *Server) adminDedupeStart(w http.ResponseWriter, r *http.Request) error {
	kind := r.URL.Query().Get("kind")
	if kind != "scan" && kind != "merge" {
		return errBad("kind must be scan or merge")
	}
	if kind == "merge" && !s.Dupes.Enabled() {
		return errBad("deduplication is switched off")
	}
	j := s.dupJobState()
	j.mu.Lock()
	if j.Running {
		j.mu.Unlock()
		return &apiError{Status: 409, Code: "busy", Msg: "a scan or merge is already running"}
	}
	j.reset(kind)
	j.mu.Unlock()
	rq := getReq(r)
	s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "admin_dedupe_"+kind, "", "")
	go s.runDupJob(j, kind == "merge")
	writeJSON(w, 202, j.snapshot())
	return nil
}

func (s *Server) runDupJob(j *dupJob, merge bool) {
	ctx := context.Background()
	err := s.dupWalk(ctx, j, merge)
	j.mu.Lock()
	j.Running = false
	j.Finished = time.Now().Unix()
	if err != nil {
		j.Error = err.Error()
	}
	j.mu.Unlock()
}

func (s *Server) dupWalk(ctx context.Context, j *dupJob, merge bool) error {
	var unhashed int
	s.DB.R.QueryRowContext(ctx, `SELECT COUNT(*) FROM media WHERE sha1 IS NULL`).Scan(&unhashed)
	rows, err := s.DB.R.QueryContext(ctx, `SELECT sha1, COUNT(*), MAX(size) FROM media WHERE sha1 IS NOT NULL GROUP BY sha1 HAVING COUNT(*) > 1`)
	if err != nil {
		return err
	}
	type grp struct {
		sum  string
		n    int
		size int64
	}
	var groups []grp
	for rows.Next() {
		var g grp
		if err := rows.Scan(&g.sum, &g.n, &g.size); err != nil {
			rows.Close()
			return err
		}
		groups = append(groups, g)
	}
	rows.Close()
	j.mu.Lock()
	j.Unhashed = unhashed
	for _, g := range groups {
		j.Groups++
		j.Files += g.n - 1
		j.Bytes += int64(g.n-1) * g.size
	}
	j.mu.Unlock()
	if !merge {
		return nil
	}
	for _, g := range groups {
		if err := s.mergeGroup(ctx, j, g.sum); err != nil {
			return err
		}
	}
	return nil
}

// mergeGroup merges every file of one content with the first file (lowest id).
func (s *Server) mergeGroup(ctx context.Context, j *dupJob, sum string) error {
	rows, err := s.DB.R.QueryContext(ctx, `SELECT id, path FROM media WHERE sha1=? ORDER BY id`, sum)
	if err != nil {
		return err
	}
	type f struct {
		id  int64
		rel string
	}
	var fs []f
	for rows.Next() {
		var x f
		if err := rows.Scan(&x.id, &x.rel); err != nil {
			rows.Close()
			return err
		}
		fs = append(fs, x)
	}
	rows.Close()
	if len(fs) < 2 {
		return nil
	}
	orig, err := s.libAbs(fs[0].rel)
	if err != nil {
		return nil
	}
	for _, d := range fs[1:] {
		res, err := s.mergeOne(ctx, orig, fs[0].rel, d.id, d.rel)
		j.mu.Lock()
		j.Done++
		switch {
		case errors.Is(err, dedupe.ErrUnsupported):
			j.Skipped++
		case err != nil:
			j.Failed++
		case res.Method == dedupe.None:
			j.Already++
		default:
			j.Merged++
			j.Saved += res.Bytes
			if res.Method == dedupe.Hardlink {
				j.Hardlinks++
			}
		}
		j.mu.Unlock()
	}
	return nil
}

func (s *Server) mergeOne(ctx context.Context, orig, origRel string, id int64, rel string) (dedupe.MergeResult, error) {
	dup, err := s.libAbs(rel)
	if err != nil {
		return dedupe.MergeResult{}, err
	}
	// A hard link makes two names one file: only within the same space, never between users.
	res, err := s.Dupes.Merge(orig, dup, spaceOf(origRel) == spaceOf(rel))
	if err != nil {
		return res, err
	}
	if res.Method == dedupe.Hardlink {
		// The file now has the original's modification time: record it so the scanner does not
		// take the merge for an edit (same content, same fingerprint).
		if st, err := os.Stat(dup); err == nil {
			s.DB.W.ExecContext(ctx, `UPDATE media SET mtime_ns=? WHERE id=?`, st.ModTime().UnixNano(), id)
		}
	}
	return res, nil
}
