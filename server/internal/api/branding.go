package api

import (
	"context"
	"crypto/sha256"
	"encoding/hex"
	"io"
	"net/http"
	"os"
	"path/filepath"
	"regexp"
	"strconv"
	"strings"
	"time"

	"photorack/internal/auth"
	"photorack/internal/media"
	"photorack/internal/vfs"
)

// The sign-in page can have a picture as its background. It is chosen by an administrator and is
// public: everybody who opens the page sees it. So only a scaled copy without metadata (place,
// camera, date) is kept.

const (
	brandingLogin   = "login"
	maxLoginPicture = 60 << 20
)

// loginPicture is the version of the picture, "" = none.
func (s *Server) loginPicture(ctx context.Context) string {
	var h string
	_ = s.DB.R.QueryRowContext(ctx, `SELECT hash FROM branding WHERE key=?`, brandingLogin).Scan(&h)
	return h
}

// loginPictureGet implements GET /meta/login-picture (no sign-in).
func (s *Server) loginPictureGet(w http.ResponseWriter, r *http.Request) error {
	var data []byte
	var hash string
	if s.DB.R.QueryRowContext(r.Context(), `SELECT data, hash FROM branding WHERE key=?`, brandingLogin).Scan(&data, &hash) != nil {
		return errNotFound()
	}
	h := w.Header()
	h.Set("Content-Type", "image/webp")
	h.Set("Content-Security-Policy", "sandbox")
	h.Set("ETag", `"`+hash+`"`)
	h.Set("Cache-Control", "no-cache")
	if r.URL.Query().Get("v") == hash {
		h.Set("Cache-Control", "public, max-age=31536000, immutable")
	}
	if r.Header.Get("If-None-Match") == `"`+hash+`"` {
		w.WriteHeader(http.StatusNotModified)
		return nil
	}
	h.Set("Content-Length", strconv.Itoa(len(data)))
	w.WriteHeader(200)
	w.Write(data)
	return nil
}

// loginPictureSet implements PUT /admin/login-picture: {"mediaId"} takes a photo of the library the
// caller may share (it becomes public); any other content type is the picture file itself, with its name in ?name=.
func (s *Server) loginPictureSet(w http.ResponseWriter, r *http.Request) error {
	ctx := r.Context()
	var src, ext, category string
	if strings.HasPrefix(r.Header.Get("Content-Type"), "application/json") {
		var in struct {
			MediaID int64 `json:"mediaId"`
		}
		if err := decodeJSON(w, r, &in); err != nil {
			return err
		}
		ia, err := s.itemAccessFor(r, strconv.FormatInt(in.MediaID, 10), vfs.RRead|vfs.RShare)
		if err != nil {
			return err
		}
		if ia.AlbumOnly {
			return errForbidden("permission denied")
		}
		src, ext, category = ia.Abs, ia.It.Ext, ia.It.Category
	} else {
		ext = strings.ToLower(strings.TrimPrefix(filepath.Ext(r.URL.Query().Get("name")), "."))
		category = media.Category(ext)
		f, err := os.CreateTemp(s.Thumbs.TmpDir(), "login-*")
		if err != nil {
			return err
		}
		defer os.Remove(f.Name())
		http.NewResponseController(w).SetReadDeadline(time.Now().Add(5 * time.Minute))
		_, err = io.Copy(f, http.MaxBytesReader(w, r.Body, maxLoginPicture))
		if e := f.Close(); err == nil {
			err = e
		}
		if err != nil {
			return errBad("the picture could not be read or is too large")
		}
		src = f.Name()
	}
	if category != media.CatImage && category != media.CatRaw {
		return errBad("not a supported picture")
	}
	out := filepath.Join(s.Thumbs.TmpDir(), "login-"+auth.RandomToken(8)+".webp")
	defer os.Remove(out)
	if err := s.Thumbs.Render(ctx, out, src, ext, category, "lg", 0, s.Thumbs.TmpDir()); err != nil {
		s.Log.Warn("login picture", "err", err)
		return errBad("the picture could not be read")
	}
	data, err := os.ReadFile(out)
	if err != nil {
		return err
	}
	sum := sha256.Sum256(data)
	hash := hex.EncodeToString(sum[:8])
	if _, err := s.DB.W.ExecContext(ctx, `INSERT OR REPLACE INTO branding(key,data,hash,updated_at) VALUES(?,?,?,?)`, brandingLogin, data, hash, time.Now().Unix()); err != nil {
		return err
	}
	rq := getReq(r)
	s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "admin_settings", "loginPicture", hash)
	writeJSON(w, 200, map[string]string{"loginPicture": hash})
	return nil
}

// loginPictureClear implements DELETE /admin/login-picture.
func (s *Server) loginPictureClear(w http.ResponseWriter, r *http.Request) error {
	if _, err := s.DB.W.ExecContext(r.Context(), `DELETE FROM branding WHERE key=?`, brandingLogin); err != nil {
		return err
	}
	rq := getReq(r)
	s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "admin_settings", "loginPicture", "none")
	w.WriteHeader(204)
	return nil
}

var (
	themeNameRe  = regexp.MustCompile(`^[a-z0-9-]{0,24}$`)
	themeColorRe = regexp.MustCompile(`^(#[0-9a-f]{6})?$`)
)

// validTheme checks the look a user chose. The names of the themes belong to the clients.
func validTheme(t auth.Theme) bool {
	return themeNameRe.MatchString(t.Name) && themeColorRe.MatchString(t.Accent) && themeColorRe.MatchString(t.BgLight) && themeColorRe.MatchString(t.BgDark)
}
