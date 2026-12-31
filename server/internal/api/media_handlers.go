package api

import (
	"context"
	"errors"
	"net/http"
	"os"
	"path/filepath"
	"strconv"
	"strings"
	"time"

	"github.com/go-chi/chi/v5"

	"photorack/internal/auth"
	"photorack/internal/library"
	"photorack/internal/media"
	"photorack/internal/vfs"
)

func (s *Server) mediaDetail(w http.ResponseWriter, r *http.Request) error {
	ia, err := s.itemAccessFor(r, chi.URLParam(r, "id"), vfs.RRead)
	if err != nil {
		return err
	}
	d := fillDetail(toMediaAlbum(ia.A, ia.It), ia.It)
	d.Albums = s.albumRefsFor(r.Context(), getReq(r).User.ID, ia.A, ia.It)
	d.Place = s.placeOf(r, ia.It.ID)
	if d.Faces, err = s.facesOf(r.Context(), getReq(r).User.ID, ia.It.ID); err != nil {
		return err
	}
	writeJSON(w, 200, d)
	return nil
}

// serveThumb serves (generating if needed) a thumbnail for an item.
func (s *Server) serveThumb(w http.ResponseWriter, r *http.Request, it *library.Item, abs, size string) error {
	if _, ok := media.ThumbSizes[size]; !ok {
		return errBad("size must be sm, md or lg")
	}
	var dur int64
	if it.DurationMs != nil {
		dur = *it.DurationMs
	}
	p, err := s.Thumbs.Ensure(r.Context(), it.FP, size, abs, it.Ext, it.Category, dur)
	if err != nil {
		if r.Context().Err() != nil {
			return nil
		}
		if errors.Is(err, media.ErrBusy) {
			// Not the file's fault: the client may try again shortly.
			s.Log.Warn("thumbnail not ready in time", "id", it.ID, "path", it.Path, "size", size, "err", err)
			w.Header().Set("Retry-After", "10")
			return &apiError{Status: 503, Code: "busy", Msg: "the thumbnail is not ready yet"}
		}
		if size != "sm" {
			// The previews are not tracked in the database: log each file and size once per run.
			if _, seen := s.thumbFailed.LoadOrStore(it.FP+"-"+size, true); !seen {
				s.Log.Warn("thumbnail failed", "id", it.ID, "path", it.Path, "ext", it.Ext, "category", it.Category, "size", size, "err", err)
			}
		}
		if size == "sm" {
			// Logged once per file (when it is first marked failed), with the tool's reason.
			if res, e := s.DB.W.ExecContext(r.Context(), `UPDATE media SET thumb_state=2 WHERE id=? AND fp=? AND thumb_state=0`, it.ID, it.FP); e == nil {
				if n, _ := res.RowsAffected(); n > 0 {
					s.Log.Warn("thumbnail failed", "id", it.ID, "path", it.Path, "ext", it.Ext, "category", it.Category, "err", err)
				}
			}
		}
		return &apiError{Status: 415, Code: "unsupported_type", Msg: "no thumbnail available for this file"}
	}
	if size == "sm" && it.ThumbState == 2 {
		// It failed before (a timeout, a tool missing then): it works now.
		s.DB.W.ExecContext(r.Context(), `UPDATE media SET thumb_state=1 WHERE id=? AND fp=? AND thumb_state=2`, it.ID, it.FP)
	}
	f, err := os.Open(p)
	if err != nil {
		return err
	}
	defer f.Close()
	st, _ := f.Stat()
	h := w.Header()
	h.Set("Content-Type", "image/webp")
	h.Set("ETag", `"`+it.FP[:16]+"-"+size+`"`)
	if r.URL.Query().Get("v") != "" {
		h.Set("Cache-Control", "private, max-age=31536000, immutable")
	} else {
		h.Set("Cache-Control", "private, max-age=0, must-revalidate")
	}
	http.ServeContent(w, r, "", st.ModTime(), f)
	return nil
}

func (s *Server) mediaThumb(w http.ResponseWriter, r *http.Request) error {
	it, _, abs, err := s.itemForUser(r, chi.URLParam(r, "id"), vfs.PermRead)
	if err != nil {
		return err
	}
	return s.serveThumb(w, r, it, abs, chi.URLParam(r, "size"))
}

// serveOriginal streams the original file with sandboxing headers.
func (s *Server) serveOriginal(w http.ResponseWriter, r *http.Request, it *library.Item, abs string, allowDownload bool) error {
	dl := r.URL.Query().Get("download") == "1"
	if dl && !allowDownload {
		return errForbidden("download not allowed")
	}
	f, err := os.Open(abs)
	if err != nil {
		return errNotFound()
	}
	defer f.Close()
	st, err := f.Stat()
	if err != nil || !st.Mode().IsRegular() {
		return errNotFound()
	}
	h := w.Header()
	h.Set("Content-Type", media.MimeOf(it.Ext))
	h.Set("Content-Security-Policy", "sandbox")
	h.Set("X-Content-Type-Options", "nosniff")
	h.Set("Cache-Control", "private, max-age=0, must-revalidate")
	kind := "inline"
	if dl {
		kind = "attachment"
	}
	h.Set("Content-Disposition", contentDisposition(kind, it.Name))
	http.ServeContent(w, r, "", st.ModTime(), f)
	return nil
}

func (s *Server) mediaOriginal(w http.ResponseWriter, r *http.Request) error {
	it, _, abs, err := s.itemForUser(r, chi.URLParam(r, "id"), vfs.PermRead)
	if err != nil {
		return err
	}
	return s.serveOriginal(w, r, it, abs, true)
}

// videoPlay is how a video can be played: the original as it is, the converted copy, still
// converting, or not at all.
type videoPlay struct {
	status   string // ready, processing, failed
	original bool   // ready: the original file plays as it is
	direct   bool   // original: only because the client says it can play it
	quality  string // which one of the original and its smaller copy this is, when both can be had
	mime     string
	progress float64
}

// videoCodecs returns the video and audio codec and the duration of a video, probing the file
// when the scan has not stored them.
func (s *Server) videoCodecs(ctx context.Context, it *library.Item, abs string) (vc, ac string, dur int64) {
	if it.VCodec != nil {
		vc = *it.VCodec
	}
	if it.ACodec != nil {
		ac = *it.ACodec
	}
	if it.DurationMs != nil {
		dur = *it.DurationMs
	}
	if vc == "" {
		m := &media.Meta{}
		if err := media.ProbeVideo(ctx, s.Tools, abs, m); err == nil {
			vc, ac, dur = m.VCodec, m.ACodec, m.DurationMs
		}
	}
	return vc, ac, dur
}

// playerCodecs reads ?direct=hevc,av1,...: what the client can decode without a conversion.
func playerCodecs(r *http.Request) []string {
	return strings.Split(strings.ToLower(r.URL.Query().Get("direct")), ",")
}

// The values of ?quality= and of "quality" in the answer.
const (
	qualityOriginal = "original"
	// qualityCopy is the smaller copy of a large video, also when it has to be converted first.
	qualityCopy = "1080"
	// qualityAuto is for clients on mobile data: the smaller copy when it is ready; otherwise the
	// original at once, while the copy is made for the next time.
	qualityAuto = "auto"
)

// wantsCopy reports whether ?quality= asks for the smaller copy.
func wantsCopy(quality string) bool { return quality == qualityCopy || quality == qualityAuto }

// originalPlay tells how the original of a video plays, if it does: everywhere, or because the
// client decodes it (decodes, see playerCodecs).
func originalPlay(ext, vc, ac string, decodes []string) (videoPlay, bool) {
	if vc != "" && media.BrowserVideo(ext, vc, ac) {
		mime := media.MimeOf(ext)
		if ext == "mov" || ext == "m4v" {
			mime = "video/mp4"
		}
		return videoPlay{status: "ready", original: true, mime: mime}, true
	}
	if media.DirectVideo(ext, vc, ac, decodes) {
		return videoPlay{status: "ready", original: true, direct: true, mime: "video/mp4"}, true
	}
	return videoPlay{}, false
}

// videoPlayback decides how a video can be played (and starts the conversion when needed).
// decodes names the codecs the client can play beyond those every browser can. The original is
// used whenever it plays, for the best quality, also when there is a converted copy; quality can
// ask for the copy of a large video instead.
func (s *Server) videoPlayback(ctx context.Context, it *library.Item, abs string, decodes []string, quality string) (videoPlay, error) {
	if it.Category != media.CatVideo {
		return videoPlay{}, errBad("not a video")
	}
	vc, ac, dur := s.videoCodecs(ctx, it, abs)
	orig, plays := originalPlay(it.Ext, vc, ac, decodes)
	if plays {
		if it.Width != nil && it.Height != nil && media.LargeVideo(*it.Width, *it.Height) {
			orig.quality = qualityOriginal
		}
		if orig.quality == "" || !wantsCopy(quality) {
			return orig, nil
		}
	}
	st, prog := s.Trans.Status(it.FP, abs, dur)
	switch st {
	case media.TranscodeReady:
		pb := videoPlay{status: "ready", mime: "video/mp4"}
		if plays {
			pb.quality = qualityCopy
		}
		return pb, nil
	case media.TranscodeProcessing:
		if plays && quality == qualityAuto {
			return orig, nil
		}
		return videoPlay{status: "processing", progress: prog}, nil
	}
	if plays {
		orig.quality = ""
		return orig, nil
	}
	return videoPlay{status: "failed"}, nil
}

// playback answers how a video can be played, with the URLs of the original and the converted copy.
func (s *Server) playback(w http.ResponseWriter, r *http.Request, it *library.Item, abs, origURL, videoURL string) error {
	pb, err := s.videoPlayback(r.Context(), it, abs, playerCodecs(r), r.URL.Query().Get("quality"))
	if err != nil {
		return err
	}
	switch {
	case pb.original:
		writePlay(w, pb, origURL)
	case pb.status == "ready":
		writePlay(w, pb, videoURL)
	case pb.status == "processing":
		writeJSON(w, 200, map[string]any{"status": "processing", "progress": pb.progress})
	default:
		writeJSON(w, 200, map[string]any{"status": "failed"})
	}
	return nil
}

// writePlay answers a playback request with a video that is ready.
func writePlay(w http.ResponseWriter, pb videoPlay, url string) {
	out := map[string]any{"status": "ready", "url": url, "mime": pb.mime}
	if pb.direct {
		out["direct"] = true
	}
	if pb.quality != "" {
		out["quality"] = pb.quality
	}
	writeJSON(w, 200, out)
}

func (s *Server) mediaPlayback(w http.ResponseWriter, r *http.Request) error {
	it, _, abs, err := s.itemForUser(r, chi.URLParam(r, "id"), vfs.PermRead)
	if err != nil {
		return err
	}
	id := strconv.FormatInt(it.ID, 10)
	return s.playback(w, r, it, abs, "/api/v1/media/"+id+"/original", "/api/v1/media/"+id+"/video")
}

func (s *Server) serveTranscoded(w http.ResponseWriter, r *http.Request, it *library.Item) error {
	p := s.Trans.Path(it.FP)
	f, err := os.Open(p)
	if err != nil {
		return errNotFound()
	}
	defer f.Close()
	st, _ := f.Stat()
	h := w.Header()
	h.Set("Content-Type", "video/mp4")
	h.Set("Content-Security-Policy", "sandbox")
	h.Set("Cache-Control", "private, max-age=3600")
	http.ServeContent(w, r, "", st.ModTime(), f)
	return nil
}

func (s *Server) mediaVideo(w http.ResponseWriter, r *http.Request) error {
	it, _, _, err := s.itemForUser(r, chi.URLParam(r, "id"), vfs.PermRead)
	if err != nil {
		return err
	}
	return s.serveTranscoded(w, r, it)
}

func (s *Server) favoriteSet(on bool) handlerFn {
	return func(w http.ResponseWriter, r *http.Request) error {
		it, _, _, err := s.itemForUser(r, chi.URLParam(r, "id"), vfs.PermRead)
		if err != nil {
			return err
		}
		if err := s.Lib.SetFavorite(r.Context(), getReq(r).User.ID, it.ID, on); err != nil {
			return err
		}
		w.WriteHeader(204)
		return nil
	}
}

// reload returns the Media JSON for an id as seen by the caller.
func (s *Server) reload(r *http.Request, a *vfs.Access, id int64) (mediaJSON, error) {
	it, err := s.Lib.Get(r.Context(), filterFor(getReq(r).User), id)
	if err != nil {
		return mediaJSON{}, errNotFound()
	}
	m, ok := toMedia(a, it)
	if !ok {
		return m, errNotFound()
	}
	return m, nil
}

func (s *Server) tmpDir() string {
	d := filepath.Join(s.Res.Root, vfs.InternalDir, "tmp")
	os.MkdirAll(d, 0o750)
	return d
}

func (s *Server) mediaEdit(w http.ResponseWriter, r *http.Request) error {
	ia, err := s.itemAccessFor(r, chi.URLParam(r, "id"), vfs.RRead)
	if err != nil {
		return err
	}
	it, a, abs := ia.It, ia.A, ia.Abs
	var in struct {
		SaveMode string         `json:"saveMode"`
		Ops      []media.EditOp `json:"ops"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	if in.SaveMode == "" {
		in.SaveMode = "overwrite"
	}
	if in.SaveMode != "overwrite" && in.SaveMode != "copy" {
		return errBad("saveMode must be overwrite or copy")
	}
	// Saving a copy needs create on the folder, overwriting needs edit.
	need := vfs.REdit
	if in.SaveMode == "copy" {
		need = vfs.RCreate
	}
	if ia.AlbumOnly || !ia.Rights.Has(need) {
		return errForbidden("permission denied")
	}
	isVideo := it.Category == media.CatVideo
	if err := media.ValidateOps(in.Ops, isVideo); err != nil {
		return err
	}
	if it.Category == media.CatRaw && in.SaveMode != "copy" {
		return errBad("RAW files can only be edited with saveMode copy")
	}
	rc := http.NewResponseController(w)
	rc.SetReadDeadline(time.Time{})
	rc.SetWriteDeadline(time.Time{})
	ctx, cancel := context.WithTimeout(r.Context(), 30*time.Minute)
	defer cancel()

	outExt := it.Ext
	switch it.Category {
	case media.CatVideo:
		outExt = "mp4"
	case media.CatRaw:
		outExt = "jpg"
	}
	tmpOut := filepath.Join(s.tmpDir(), "edit-"+auth.RandomHex(8)+"."+outExt)
	defer os.Remove(tmpOut)
	if isVideo {
		err = media.EditVideo(ctx, s.Tools, abs, tmpOut, in.Ops)
	} else {
		src, coder := abs, media.CoderForFile(abs, it.Ext)
		if it.Category == media.CatRaw {
			prev, perr := media.ExtractRawPreview(ctx, s.Tools, s.tmpDir(), abs)
			if perr != nil {
				return &apiError{Status: 415, Code: "unsupported_type", Msg: "cannot decode this RAW file"}
			}
			defer os.Remove(prev)
			src, coder = prev, "jpeg"
		}
		err = media.EditImage(ctx, s.Tools, coder, src, tmpOut, outExt, in.Ops)
		if err == nil {
			err = media.CopyMetadata(ctx, s.Tools, abs, tmpOut)
		}
	}
	if err != nil {
		if errors.Is(err, media.ErrBadEdit) {
			return err
		}
		s.Log.Warn("edit failed", "id", it.ID, "err", err)
		return &apiError{Status: 415, Code: "unsupported_type", Msg: "editing failed for this file"}
	}
	dirRel := it.Dir
	dirAbs := filepath.Dir(abs)
	stem := strings.TrimSuffix(it.Name, filepath.Ext(it.Name))
	var destName string
	rq := getReq(r)
	if in.SaveMode == "copy" {
		destName = uniqueName(dirAbs, stem+"_edited."+outExt)
	} else {
		destName = stem + "." + outExt
		if strings.EqualFold(destName, it.Name) {
			// DSCF0001.JPG keeps its name, and with it its row: id, favorites, albums.
			destName = it.Name
		} else {
			destName = uniqueName(dirAbs, destName)
		}
		samePath := destName == it.Name
		if _, err := s.moveToTrash(ctx, rq.User.ID, it.Path, abs, !samePath); err != nil {
			return err
		}
	}
	destRel := dirRel + "/" + destName
	destAbs := filepath.Join(dirAbs, destName)
	if err := os.Chmod(tmpOut, 0o644); err != nil {
		return err
	}
	if err := os.Rename(tmpOut, destAbs); err != nil {
		return err
	}
	id, err := s.Scan.IndexFile(ctx, destRel)
	if err != nil {
		return err
	}
	s.Jobs.MetaNow(ctx, id)
	s.Audit.Log(rq.User.ID, rq.actor(), rq.IP, "media_edit", destRel, in.SaveMode)
	m, err := s.reload(r, a, id)
	if err != nil {
		return err
	}
	writeJSON(w, 200, m)
	return nil
}

func (s *Server) mediaPatch(w http.ResponseWriter, r *http.Request) error {
	ia, err := s.itemAccessFor(r, chi.URLParam(r, "id"), vfs.REdit)
	if err != nil {
		return err
	}
	it, a, abs := ia.It, ia.A, ia.Abs
	var in struct {
		TakenAt *string `json:"takenAt"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	if in.TakenAt == nil {
		return errBad("takenAt required")
	}
	t, err := time.Parse(time.RFC3339, *in.TakenAt)
	if err != nil || t.Year() < 1971 || t.Year() > time.Now().Year()+1 {
		return errBad("takenAt must be an RFC 3339 time")
	}
	if err := media.SetTakenAt(r.Context(), s.Tools, abs, it.Ext, it.Category, t); err != nil {
		if mapErr(err).Status == 500 {
			return errBad("cannot write metadata for this file")
		}
		return err
	}
	id, err := s.Scan.IndexFile(r.Context(), it.Path)
	if err != nil {
		return err
	}
	s.Jobs.MetaNow(r.Context(), id)
	s.DB.W.ExecContext(r.Context(), `UPDATE media SET taken_at=? WHERE id=?`, t.Unix(), id)
	rq := getReq(r)
	s.Audit.Log(rq.User.ID, rq.actor(), rq.IP, "media_set_date", it.Path, "")
	s.Hub.Publish([]string{it.Dir})
	m, err := s.reload(r, a, id)
	if err != nil {
		return err
	}
	writeJSON(w, 200, m)
	return nil
}
