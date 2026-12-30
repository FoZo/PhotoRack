package api

import (
	"context"
	"database/sql"
	"encoding/json"
	"errors"
	"fmt"
	"net/http"
	"os"
	"path/filepath"
	"strings"
	"sync"
	"time"

	"github.com/go-chi/chi/v5"

	"photorack/internal/auth"
	"photorack/internal/develop"
	"photorack/internal/media"
	"photorack/internal/vfs"
)

// The RAW editor: settings like a RAW converter's (exposure, shadows, white balance, curves...),
// a live preview while they change, and a JPEG next to the RAW file when saved. Editing needs the
// right to create files in the folder, like saving an edited copy.

// developAccess loads a RAW file the caller may develop.
func (s *Server) developAccess(r *http.Request) (*itemAccess, error) {
	ia, err := s.itemAccessFor(r, chi.URLParam(r, "id"), vfs.RRead)
	if err != nil {
		return nil, err
	}
	if ia.It.Category != media.CatRaw {
		return nil, errBad("not a RAW file")
	}
	if ia.AlbumOnly || !ia.Rights.Has(vfs.RCreate) {
		return nil, errForbidden("permission denied")
	}
	if !s.Develop.Available() {
		return nil, &apiError{Status: 501, Code: "unavailable", Msg: "RAW editing is not available on this server"}
	}
	return ia, nil
}

type developRow struct {
	settings develop.Settings
	saved    bool
	outputID int64 // 0 = none
}

func (s *Server) developRow(ctx context.Context, mediaID int64) (developRow, error) {
	var raw string
	var out sql.NullInt64
	err := s.DB.R.QueryRowContext(ctx, `SELECT settings, output_id FROM raw_develop WHERE media_id=?`, mediaID).Scan(&raw, &out)
	if errors.Is(err, sql.ErrNoRows) {
		return developRow{}, nil
	}
	if err != nil {
		return developRow{}, err
	}
	row := developRow{saved: true, outputID: out.Int64}
	if json.Unmarshal([]byte(raw), &row.settings) != nil || row.settings.Validate() != nil {
		row.settings = develop.Settings{} // stored by an older version and no longer valid
	}
	return row, nil
}

func (s *Server) developGet(w http.ResponseWriter, r *http.Request) error {
	ia, err := s.developAccess(r)
	if err != nil {
		return err
	}
	row, err := s.developRow(r.Context(), ia.It.ID)
	if err != nil {
		return err
	}
	var out any
	if row.outputID != 0 {
		if m, err := s.reload(r, ia.A, row.outputID); err == nil {
			out = m
		}
	}
	writeJSON(w, 200, map[string]any{"name": ia.It.Name, "settings": row.settings, "saved": row.saved, "output": out})
	return nil
}

func (s *Server) readSettings(w http.ResponseWriter, r *http.Request) (develop.Settings, error) {
	var in struct {
		Settings develop.Settings `json:"settings"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return in.Settings, err
	}
	if err := in.Settings.Validate(); err != nil {
		return in.Settings, errBad(err.Error())
	}
	return in.Settings, s.loadFilm(r.Context(), &in.Settings)
}

func (s *Server) developError(id int64, err error) error {
	if errors.Is(err, context.Canceled) {
		return err
	}
	s.Log.Warn("RAW development failed", "id", id, "err", err)
	return &apiError{Status: 415, Code: "unsupported_type", Msg: "this RAW file cannot be developed"}
}

// developPreview renders the settings at preview size (a JPEG); the client sends one per change.
func (s *Server) developPreview(w http.ResponseWriter, r *http.Request) error {
	ia, err := s.developAccess(r)
	if err != nil {
		return err
	}
	st, err := s.readSettings(w, r)
	if err != nil {
		return err
	}
	b, err := s.Develop.Preview(r.Context(), ia.It.FP, ia.Abs, st)
	if err != nil {
		if r.Context().Err() != nil {
			return nil // replaced by a newer preview
		}
		return s.developError(ia.It.ID, err)
	}
	h := w.Header()
	h.Set("Content-Type", "image/jpeg")
	h.Set("Cache-Control", "no-store")
	// The size of the full image, for the editor's zoom (100% = one pixel of it per screen pixel).
	if fw, fh := s.Develop.FullSize(ia.It.FP); fw > 0 {
		h.Set("X-Full-Size", fmt.Sprintf("%dx%d", fw, fh))
	}
	w.Write(b)
	return nil
}

// developDetail renders a region of the RAW file at full size (the zoomed editor): the body is
// the settings and the region, {"settings":..., "region":{"x":0.4,"y":0.3,"w":0.1,"h":0.1}}, in
// fractions of the image.
func (s *Server) developDetail(w http.ResponseWriter, r *http.Request) error {
	ia, err := s.developAccess(r)
	if err != nil {
		return err
	}
	var in struct {
		Settings develop.Settings `json:"settings"`
		Region   struct {
			X float64 `json:"x"`
			Y float64 `json:"y"`
			W float64 `json:"w"`
			H float64 `json:"h"`
		} `json:"region"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	if err := in.Settings.Validate(); err != nil {
		return errBad(err.Error())
	}
	if err := s.loadFilm(r.Context(), &in.Settings); err != nil {
		return err
	}
	b, err := s.Develop.Detail(r.Context(), ia.It.FP, ia.Abs, in.Settings, develop.Region(in.Region))
	if err != nil {
		if r.Context().Err() != nil {
			return nil // replaced by a newer one
		}
		if errors.Is(err, develop.ErrBadRegion) {
			return errBad(err.Error())
		}
		return s.developError(ia.It.ID, err)
	}
	h := w.Header()
	h.Set("Content-Type", "image/jpeg")
	h.Set("Cache-Control", "no-store")
	w.Write(b)
	return nil
}

// developLocks serializes saves of one RAW file.
var developLocks sync.Map

// developSave renders at full size into a JPEG next to the RAW file and remembers the settings.
// The JPEG of the previous save, if it is still there, is replaced (the old one goes to the trash).
func (s *Server) developSave(w http.ResponseWriter, r *http.Request) error {
	ia, err := s.developAccess(r)
	if err != nil {
		return err
	}
	it, abs := ia.It, ia.Abs
	st, err := s.readSettings(w, r)
	if err != nil {
		return err
	}
	l, _ := developLocks.LoadOrStore(it.ID, &sync.Mutex{})
	mu := l.(*sync.Mutex)
	mu.Lock()
	defer mu.Unlock()
	rc := http.NewResponseController(w)
	rc.SetReadDeadline(time.Time{})
	rc.SetWriteDeadline(time.Time{})
	ctx, cancel := context.WithTimeout(context.WithoutCancel(r.Context()), 10*time.Minute)
	defer cancel()

	tmpOut := filepath.Join(s.tmpDir(), "develop-"+auth.RandomHex(8)+".jpg")
	defer os.Remove(tmpOut)
	if err := s.Develop.RenderFile(ctx, it.FP, abs, st, tmpOut); err != nil {
		return s.developError(it.ID, err)
	}
	if err := media.CopyMetadata(ctx, s.Tools, abs, tmpOut); err != nil {
		s.Log.Warn("RAW development: metadata not copied", "id", it.ID, "err", err)
	}
	row, err := s.developRow(ctx, it.ID)
	if err != nil {
		return err
	}
	rq := getReq(r)
	dirAbs := filepath.Dir(abs)
	destName := ""
	if row.outputID != 0 {
		// The earlier JPEG, if it is still in the same folder.
		var path, dir string
		if s.DB.R.QueryRowContext(ctx, `SELECT path, dir FROM media WHERE id=?`, row.outputID).Scan(&path, &dir) == nil && dir == it.Dir {
			oldAbs := filepath.Join(dirAbs, filepath.Base(path))
			if _, err := os.Stat(oldAbs); err == nil {
				if _, err := s.moveToTrash(ctx, rq.User.ID, path, oldAbs, false); err != nil {
					return err
				}
				destName = filepath.Base(path)
			}
		}
	}
	replaced := destName != ""
	if destName == "" {
		stem := strings.TrimSuffix(it.Name, filepath.Ext(it.Name))
		destName = uniqueName(dirAbs, stem+"_edited.jpg")
	}
	destRel := it.Dir + "/" + destName
	if err := os.Chmod(tmpOut, 0o644); err != nil {
		return err
	}
	if err := os.Rename(tmpOut, filepath.Join(dirAbs, destName)); err != nil {
		return err
	}
	id, err := s.Scan.IndexFile(ctx, destRel)
	if err != nil {
		return err
	}
	s.Jobs.MetaNow(ctx, id)
	js, _ := json.Marshal(st)
	if _, err := s.DB.W.ExecContext(ctx, `INSERT INTO raw_develop(media_id, settings, output_id, updated_by, updated_at) VALUES(?,?,?,?,?)
		ON CONFLICT(media_id) DO UPDATE SET settings=excluded.settings, output_id=excluded.output_id, updated_by=excluded.updated_by, updated_at=excluded.updated_at`,
		it.ID, string(js), id, rq.User.ID, time.Now().Unix()); err != nil {
		return err
	}
	s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "media_develop", destRel, it.Path)
	s.Hub.Publish([]string{it.Dir})
	m, err := s.reload(r, ia.A, id)
	if err != nil {
		return err
	}
	writeJSON(w, 200, map[string]any{"media": m, "replaced": replaced})
	return nil
}
