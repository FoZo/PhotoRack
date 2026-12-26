package api

import (
	"context"
	"crypto/subtle"
	"encoding/base64"
	"net/http"
	"os"
	"strconv"
	"strings"
	"time"

	"github.com/go-chi/chi/v5"

	"photorack/internal/auth"
	"photorack/internal/media"
	"photorack/internal/vfs"
)

// Casting to a TV (Chromecast, Google TV). The TV fetches the photo or video itself, without the
// user's session: the client asks for a cast link, a signed URL for one item that works for a
// few hours and only while the session that asked for it is alive. Vault content is never cast
// (vault files are not in the library: only the vault API serves them).

// castLinkTTL is how long a cast link works (a long video is fetched in ranges while it plays).
const castLinkTTL = 6 * time.Hour

// cast link kinds: the large photo preview, the original video, the transcoded video.
const (
	castImage    = "i"
	castOriginal = "o"
	castVideo    = "v"
)

func (s *Server) castSign(payload string) string {
	return auth.MAC(s.Auth.Key, "cast|"+payload)
}

// castToken builds the token of a cast link: session, user, item, kind and expiry, signed.
func (s *Server) castToken(sessID string, userID, mediaID int64, kind string, exp time.Time) string {
	p := strings.Join([]string{sessID, strconv.FormatInt(userID, 10), strconv.FormatInt(mediaID, 10), kind, strconv.FormatInt(exp.Unix(), 10)}, ".")
	return base64.RawURLEncoding.EncodeToString([]byte(p)) + "." + s.castSign(p)
}

type castClaim struct {
	sessID  string
	userID  int64
	mediaID int64
	kind    string
}

func (s *Server) castParse(tok string) (*castClaim, bool) {
	b64, sig, ok := strings.Cut(tok, ".")
	if !ok {
		return nil, false
	}
	raw, err := base64.RawURLEncoding.DecodeString(b64)
	if err != nil {
		return nil, false
	}
	p := string(raw)
	if subtle.ConstantTimeCompare([]byte(sig), []byte(s.castSign(p))) != 1 {
		return nil, false
	}
	f := strings.Split(p, ".")
	if len(f) != 5 {
		return nil, false
	}
	uid, e1 := strconv.ParseInt(f[1], 10, 64)
	mid, e2 := strconv.ParseInt(f[2], 10, 64)
	exp, e3 := strconv.ParseInt(f[4], 10, 64)
	if e1 != nil || e2 != nil || e3 != nil || time.Now().Unix() > exp {
		return nil, false
	}
	return &castClaim{sessID: f[0], userID: uid, mediaID: mid, kind: f[3]}, true
}

// mediaCast answers how the TV can show an item: {"status":"ready","url","path","mime","title","image":bool}
// (url is absolute on PHOTORACK_BASE_URL, path the same link without the origin), or {"status":"processing","progress"} while a video
// is being converted, or 415 when the item cannot be shown on a TV.
func (s *Server) mediaCast(w http.ResponseWriter, r *http.Request) error {
	it, _, abs, err := s.itemForUser(r, chi.URLParam(r, "id"), vfs.PermRead)
	if err != nil {
		return err
	}
	rq := getReq(r)
	out := map[string]any{"status": "ready", "title": it.Name}
	link := func(kind string) string {
		p := "/api/v1/cast/" + s.castToken(rq.Session.ID, rq.User.ID, it.ID, kind, time.Now().Add(castLinkTTL))
		// The client prefers its own server address plus path: the TV is on the same network as
		// the phone or the browser, which may reach the server by another name than BaseURL.
		out["path"] = p
		return s.Cfg.BaseURL + p
	}
	switch it.Category {
	case media.CatVideo:
		// A video browsers cannot play may still play on the TV as it is (HEVC on Google TV):
		// it is sent at once instead of after a conversion. A copy converted before is used
		// instead, it is ready and lighter. When the TV cannot play the original the client asks
		// again with convert=1 and gets the converted copy, as for any other video.
		if r.URL.Query().Get("convert") != "1" {
			if vc, ac, _ := s.videoCodecs(r.Context(), it, abs); !media.BrowserVideo(it.Ext, vc, ac) && media.CastVideo(it.Ext, vc, ac) {
				if _, err := os.Stat(s.Trans.Path(it.FP)); err != nil {
					out["url"], out["mime"], out["image"], out["direct"] = link(castOriginal), "video/mp4", false, true
					writeJSON(w, 200, out)
					return nil
				}
			}
		}
		pb, err := s.videoPlayback(r.Context(), it, abs, nil)
		if err != nil {
			return err
		}
		switch pb.status {
		case "processing":
			writeJSON(w, 200, map[string]any{"status": "processing", "progress": pb.progress})
			return nil
		case "ready":
			kind := castVideo
			if pb.original {
				kind = castOriginal
			}
			out["url"], out["mime"], out["image"] = link(kind), pb.mime, false
		default:
			return &apiError{Status: 415, Code: "unsupported_type", Msg: "this video cannot be played"}
		}
	default:
		// Photos (any format with a preview, RAW and HEIC included) are sent as the large preview.
		out["url"], out["mime"], out["image"] = link(castImage), "image/webp", true
	}
	writeJSON(w, 200, out)
	return nil
}

// castServe is the cast link itself, fetched by the TV.
func (s *Server) castServe(w http.ResponseWriter, r *http.Request) error {
	c, ok := s.castParse(chi.URLParam(r, "token"))
	if !ok {
		return errNotFound()
	}
	u, err := s.Auth.GetUser(r.Context(), c.userID)
	if err != nil || u.Disabled || !s.Auth.SessionAlive(r.Context(), u.ID, c.sessID) {
		return errNotFound()
	}
	// The access of the user who cast it, checked now (a share may have ended since).
	rq := &Req{User: u, IP: s.clientIP(r)}
	r = r.WithContext(context.WithValue(r.Context(), reqKey, rq))
	it, _, abs, err := s.itemForUser(r, strconv.FormatInt(c.mediaID, 10), vfs.PermRead)
	if err != nil {
		return errNotFound()
	}
	// The receiver page of the TV is on another origin (Google's), so this one response may be
	// loaded cross-origin; the signed token is what grants access, not a cookie.
	w.Header().Set("Cross-Origin-Resource-Policy", "cross-origin")
	w.Header().Set("Access-Control-Allow-Origin", "*")
	switch c.kind {
	case castImage:
		return s.serveThumb(w, r, it, abs, "lg")
	case castOriginal:
		return s.serveOriginal(w, r, it, abs, false)
	case castVideo:
		return s.serveTranscoded(w, r, it)
	}
	return errNotFound()
}
