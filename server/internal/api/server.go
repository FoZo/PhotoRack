// Package api implements the HTTP API (docs/API.md), middleware and SPA serving.
package api

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"log/slog"
	"net"
	"net/http"
	"net/url"
	"os"
	"path"
	"path/filepath"
	"strconv"
	"strings"
	"sync"
	"sync/atomic"
	"time"

	"github.com/go-chi/chi/v5"

	"photorack/internal/audit"
	"photorack/internal/auth"
	"photorack/internal/backup"
	"photorack/internal/config"
	"photorack/internal/db"
	"photorack/internal/dedupe"
	"photorack/internal/develop"
	"photorack/internal/faces"
	"photorack/internal/geo"
	"photorack/internal/jobs"
	"photorack/internal/library"
	"photorack/internal/load"
	"photorack/internal/media"
	"photorack/internal/notify"
	"photorack/internal/scanner"
	"photorack/internal/storage"
	"photorack/internal/vault"
	"photorack/internal/vfs"
)

// Server wires all dependencies for the HTTP handlers.
type Server struct {
	sid     serverIDState // see serverID
	Cfg     *config.Config
	DB      *db.DB
	Auth    *auth.Service
	Audit   *audit.Logger
	Res     *vfs.Resolver
	Lib     *library.Lib
	Scan    *scanner.Scanner
	Tools   *media.Tools
	Exif    *media.ExifPool
	Thumbs  *media.Thumbs
	Trans   *media.Transcoder
	Jobs    *jobs.Workers
	Faces   *faces.Service   // nil when PHOTORACK_ML_URL is not set
	Load    *load.Governor   // background processing limits; created from Cfg.Workers when nil
	Dupes   *dedupe.Placer   // places and merges identical files; created from the stored settings when nil
	Geo     *geo.Service     // nil only in tests
	Develop *develop.Engine  // RAW editor; created with LibRaw when nil
	Storage *storage.Manager // nil only in tests
	Backup  *backup.Service  // nil only in tests
	Hub     *Hub
	adds    sharedAdds // uploads to the shared space waiting to be announced (inbox.go)
	Log     *slog.Logger
	Rescan  chan string
	Quit    chan struct{}

	started     time.Time
	loginRL     *auth.Limiter
	apiRL       *auth.Limiter
	publicRL    *auth.Limiter
	userLock    *auth.Lockout
	pairLock    *auth.Lockout
	ipLock      *auth.Lockout
	linkLock    *auth.Lockout
	downloads   *downloadStore
	upLocks     sync.Map
	placeMu     sync.Mutex // one photo gets its place back at a time
	thumbFailed sync.Map   // previews (md, lg) that failed, logged once each
	acl         aclCache
	app         appCache
	now         func() time.Time // test hook; nil = time.Now
	privMu      sync.Mutex
	privSeen    map[string]time.Time
	vaults      *vaultMgr
	pow         *auth.Pow
	notify      *notify.Service
	sec         atomic.Pointer[securityState]
	secMu       sync.Mutex // serialises changes of the security settings
	ipMu        sync.Mutex
	ipSeen      map[string]bool // session + address pairs already checked by noteSessionIP
	dupOnce     sync.Once
	dupJob      *dupJob
	passkeys    passkeyState
}

// NewServer creates the API server.
func NewServer(s *Server) *Server {
	s.started = time.Now()
	s.loginRL = auth.NewLimiter(0.5, 10)
	s.apiRL = auth.NewLimiter(200, 1500)
	s.publicRL = auth.NewLimiter(5, 120)
	s.userLock = auth.NewLockout()
	s.pairLock = auth.NewLockout()
	s.ipLock = auth.NewLockout()
	s.linkLock = auth.NewLockout()
	s.downloads = newDownloadStore()
	s.Hub = NewHub(s)
	s.Rescan = make(chan string, 8)
	s.Quit = make(chan struct{})
	s.pow = auth.NewPow(s.Cfg.SecretKey)
	s.notify = notify.New(s.Log, s.Quit)
	s.initSecurity()
	s.initProcessing()
	s.initDedupe()
	s.vaults = newVaultMgr(s)
	s.initVaultTmp()
	if s.Develop == nil {
		s.Develop = develop.NewEngine(develop.LibRaw())
		s.Develop.Disk = develop.NewDiskCache(filepath.Join(s.Cfg.StateDir, "raw"), s.Cfg.RawCacheBytes)
		if s.Jobs != nil {
			s.Jobs.SweepRaw = s.Develop.Disk.Sweep
		}
	}
	if s.Auth != nil {
		s.Auth.OnRevoke = func(ids ...string) {
			s.vaults.lockSessions(ids...)
			s.Hub.CloseSessions(ids...)
		}
	}
	if s.Faces != nil {
		s.Faces.OnNewPeople = func(userID int64, n int) {
			s.inboxAdd(context.Background(), []int64{userID}, inboxNewPeople, "people", n, map[string]any{})
		}
	}
	s.initBackup()
	go s.vaults.janitor()
	go s.unlockWatcher()
	return s
}

type ctxKey int

const reqKey ctxKey = 1

// Req carries per-request authentication state.
type Req struct {
	User    *auth.User
	Session *auth.Session
	Bearer  bool
	IP      string
	acc     *vfs.Access
}

// actor is the user name for the audit log. While an administrator is signed in as the user, it
// names both: "maria (by admin)".
func (rq *Req) actor() string {
	if rq.User == nil {
		return ""
	}
	if rq.Session != nil && rq.Session.By != nil {
		return rq.User.Username + " (by " + rq.Session.By.Username + ")"
	}
	return rq.User.Username
}

func getReq(r *http.Request) *Req {
	if v, ok := r.Context().Value(reqKey).(*Req); ok {
		return v
	}
	return &Req{}
}

// ---- errors ----

type apiError struct {
	Status int
	Code   string
	Msg    string
	Extra  map[string]any
	Retry  time.Duration
}

func (e *apiError) Error() string { return e.Code + ": " + e.Msg }

func errBad(msg string) error { return &apiError{Status: 400, Code: "bad_request", Msg: msg} }
func errNotFound() error      { return &apiError{Status: 404, Code: "not_found", Msg: "not found"} }
func errForbidden(msg string) error {
	return &apiError{Status: 403, Code: "forbidden", Msg: msg}
}
func errConflict(msg string) error { return &apiError{Status: 409, Code: "conflict", Msg: msg} }
func errUnauthorized() error {
	return &apiError{Status: 401, Code: "unauthorized", Msg: "authentication required"}
}
func errTooMany(d time.Duration) error {
	return &apiError{Status: 429, Code: "too_many_requests", Msg: "too many requests, try again later", Retry: d}
}

func mapErr(err error) *apiError {
	var ae *apiError
	switch {
	case errors.As(err, &ae):
		return ae
	case errors.Is(err, vfs.ErrInvalidPath):
		return &apiError{Status: 400, Code: "bad_request", Msg: "invalid path"}
	case errors.Is(err, vfs.ErrNotFound), errors.Is(err, os.ErrNotExist):
		return &apiError{Status: 404, Code: "not_found", Msg: "not found"}
	case errors.Is(err, vfs.ErrForbidden):
		return &apiError{Status: 403, Code: "forbidden", Msg: "forbidden"}
	case errors.Is(err, vault.ErrLocked):
		return &apiError{Status: 423, Code: "vault_locked", Msg: "vault is locked"}
	case errors.Is(err, vault.ErrExists):
		return &apiError{Status: 409, Code: "conflict", Msg: "already exists"}
	case errors.Is(err, vault.ErrNotFound):
		return &apiError{Status: 404, Code: "not_found", Msg: "not found"}
	case errors.Is(err, vault.ErrCorrupt):
		return &apiError{Status: 500, Code: "vault_corrupt", Msg: "a vault file is damaged or was modified"}
	case errors.Is(err, media.ErrBadEdit):
		return &apiError{Status: 400, Code: "bad_request", Msg: err.Error()}
	case errors.Is(err, media.ErrUnsupported), errors.Is(err, media.ErrToolMissing):
		return &apiError{Status: 415, Code: "unsupported_type", Msg: "cannot process this file"}
	}
	return &apiError{Status: 500, Code: "internal", Msg: "internal error"}
}

func (s *Server) writeErr(w http.ResponseWriter, r *http.Request, err error) {
	ae := mapErr(err)
	if ae.Status == 500 {
		s.Log.Error("request failed", "method", r.Method, "path", r.URL.Path, "err", err)
	}
	if ae.Retry > 0 {
		w.Header().Set("Retry-After", strconv.Itoa(int(ae.Retry.Seconds())+1))
	}
	body := map[string]any{"error": map[string]string{"code": ae.Code, "message": ae.Msg}}
	for k, v := range ae.Extra {
		body[k] = v
	}
	writeJSON(w, ae.Status, body)
}

func writeJSON(w http.ResponseWriter, status int, v any) {
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	w.WriteHeader(status)
	json.NewEncoder(w).Encode(v)
}

// jsonReadTimeout bounds how long a client may take to send a JSON request body (slow-body
// attacks); streaming endpoints (uploads) do not use decodeJSON and keep their own limits.
const jsonReadTimeout = 30 * time.Second

func decodeJSON(w http.ResponseWriter, r *http.Request, v any) error {
	http.NewResponseController(w).SetReadDeadline(time.Now().Add(jsonReadTimeout))
	r.Body = http.MaxBytesReader(w, r.Body, 2<<20)
	dec := json.NewDecoder(r.Body)
	if err := dec.Decode(v); err != nil {
		var mbe *http.MaxBytesError
		if errors.As(err, &mbe) {
			return &apiError{Status: 413, Code: "payload_too_large", Msg: "body too large"}
		}
		return errBad("invalid JSON body")
	}
	return nil
}

// decodeRaw decodes into a map of raw messages to detect field presence.
func decodeRaw(w http.ResponseWriter, r *http.Request) (map[string]json.RawMessage, error) {
	var m map[string]json.RawMessage
	if err := decodeJSON(w, r, &m); err != nil {
		return nil, err
	}
	if m == nil {
		m = map[string]json.RawMessage{}
	}
	return m, nil
}

type handlerFn func(w http.ResponseWriter, r *http.Request) error

func (s *Server) h(fn handlerFn) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		if err := fn(w, r); err != nil {
			s.writeErr(w, r, err)
		}
	}
}

// ---- client IP ----

func (s *Server) trusted(ip net.IP) bool {
	for _, n := range s.Cfg.TrustedProxies {
		if n.Contains(ip) {
			return true
		}
	}
	return false
}

func (s *Server) clientIP(r *http.Request) string {
	host, _, err := net.SplitHostPort(r.RemoteAddr)
	if err != nil {
		host = r.RemoteAddr
	}
	peer := net.ParseIP(host)
	if peer == nil {
		return host
	}
	if !s.trusted(peer) {
		return peer.String()
	}
	xff := r.Header.Get("X-Forwarded-For")
	if xff == "" {
		return peer.String()
	}
	parts := strings.Split(xff, ",")
	for i := len(parts) - 1; i >= 0; i-- {
		ip := net.ParseIP(strings.TrimSpace(parts[i]))
		if ip == nil {
			break
		}
		if !s.trusted(ip) {
			return ip.String()
		}
		if i == 0 {
			return ip.String()
		}
	}
	return peer.String()
}

// ---- middleware ----

// script-src also allows Google's Cast sender SDK (only its own paths): casting to a TV from
// Chrome and Edge (web/src/lib/cast.ts).
const csp = "default-src 'self'; img-src 'self' data: blob: https://tile.openstreetmap.org; media-src 'self' blob:; object-src 'none'; style-src 'self' 'unsafe-inline'; script-src 'self' https://www.gstatic.com/cv/js/sender/ https://www.gstatic.com/cast/sdk/libs/sender/ https://www.gstatic.com/eureka/clank/; connect-src 'self' https://api.github.com; frame-ancestors 'none'; base-uri 'none'; form-action 'self'"

func (s *Server) secureHeaders(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		h := w.Header()
		h.Set("Content-Security-Policy", csp)
		h.Set("X-Content-Type-Options", "nosniff")
		h.Set("Referrer-Policy", "no-referrer")
		h.Set("X-Frame-Options", "DENY")
		h.Set("Cross-Origin-Opener-Policy", "same-origin")
		h.Set("Cross-Origin-Resource-Policy", "same-origin")
		h.Set("Permissions-Policy", "geolocation=(), camera=(), microphone=(), payment=()")
		if s.Cfg.IsHTTPS() {
			h.Set("Strict-Transport-Security", "max-age=31536000; includeSubDomains")
		}
		next.ServeHTTP(w, r)
	})
}

type statusWriter struct {
	http.ResponseWriter
	status int
}

func (sw *statusWriter) WriteHeader(c int) {
	sw.status = c
	sw.ResponseWriter.WriteHeader(c)
}
func (sw *statusWriter) Flush() {
	if f, ok := sw.ResponseWriter.(http.Flusher); ok {
		f.Flush()
	}
}
func (sw *statusWriter) Unwrap() http.ResponseWriter { return sw.ResponseWriter }

func (s *Server) logging(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		start := time.Now()
		sw := &statusWriter{ResponseWriter: w, status: 200}
		defer func() {
			if rec := recover(); rec != nil {
				if rec == http.ErrAbortHandler {
					panic(rec)
				}
				s.Log.Error("panic in handler", "path", r.URL.Path, "panic", fmt.Sprint(rec))
				if sw.status == 200 {
					writeJSON(sw, 500, map[string]any{"error": map[string]string{"code": "internal", "message": "internal error"}})
				}
			}
			// Query strings are never logged (they may contain download tokens).
			s.Log.Debug("request", "method", r.Method, "path", r.URL.Path, "status", sw.status, "ms", time.Since(start).Milliseconds())
		}()
		next.ServeHTTP(sw, r)
	})
}

func (s *Server) originAllowed(o string) bool {
	o = strings.TrimRight(o, "/")
	if o == s.Cfg.BaseOrigin {
		return true
	}
	for _, e := range s.Cfg.ExtraOrigins {
		if o == e {
			return true
		}
	}
	return false
}

// csrf enforces the origin check and the custom header for cookie-authenticated writes.
func (s *Server) csrf(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		switch r.Method {
		case http.MethodGet, http.MethodHead, http.MethodOptions:
			next.ServeHTTP(w, r)
			return
		}
		if o := r.Header.Get("Origin"); o != "" && !s.originAllowed(o) {
			s.writeErr(w, r, errForbidden("origin not allowed"))
			return
		}
		if sf := r.Header.Get("Sec-Fetch-Site"); sf == "cross-site" {
			s.writeErr(w, r, errForbidden("cross-site request blocked"))
			return
		}
		bearer := strings.HasPrefix(r.Header.Get("Authorization"), "Bearer ")
		if !bearer && r.Header.Get("X-PhotoRack-Request") != "1" && len(r.Cookies()) > 0 {
			s.writeErr(w, r, errForbidden("missing X-PhotoRack-Request header"))
			return
		}
		next.ServeHTTP(w, r)
	})
}

func (s *Server) rateLimitAPI(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if ok, d := s.apiRL.Allow(ipKey(s.clientIP(r))); !ok {
			s.writeErr(w, r, errTooMany(d))
			return
		}
		next.ServeHTTP(w, r)
	})
}

// authed requires a valid session; enrollment gating applies outside /auth and /meta.
func (s *Server) authed(next handlerFn) http.HandlerFunc {
	return s.h(func(w http.ResponseWriter, r *http.Request) error {
		rq, err := s.authenticate(r)
		if err != nil {
			return err
		}
		if rq.Session.By != nil {
			if err := actingAllowed(r); err != nil {
				return err
			}
		} else if s.Cfg.Require2FA && !rq.User.HasMFA() {
			p := r.URL.Path
			if !strings.HasPrefix(p, "/api/v1/auth/") && !strings.HasPrefix(p, "/api/v1/meta/") {
				return &apiError{Status: 403, Code: "mfa_enrollment_required", Msg: "two-factor enrollment required"}
			}
		}
		r = r.WithContext(context.WithValue(r.Context(), reqKey, rq))
		return next(w, r)
	})
}

func (s *Server) authenticate(r *http.Request) (*Req, error) {
	token, bearer := "", false
	if a := r.Header.Get("Authorization"); strings.HasPrefix(a, "Bearer ") {
		token, bearer = strings.TrimSpace(a[7:]), true
	} else if c, err := r.Cookie(s.Cfg.SessionCookieName()); err == nil {
		token = c.Value
	}
	if token == "" {
		return nil, errUnauthorized()
	}
	sess, u, err := s.Auth.Lookup(r.Context(), token)
	if err != nil {
		return nil, errUnauthorized()
	}
	if !bearer && sess.Client == "mobile" && false {
		return nil, errUnauthorized()
	}
	ip := s.clientIP(r)
	if sess.By != nil { // the administrator's addresses count, not the user's
		if !sess.By.IPAllowed(ip) {
			return nil, errIPNotAllowed()
		}
		return &Req{User: u, Session: sess, Bearer: bearer, IP: ip}, nil
	}
	if s.sessionIPDenied(u, sess, ip) {
		return nil, errIPNotAllowed()
	}
	s.noteSessionIP(r.Context(), u, sess, ip)
	return &Req{User: u, Session: sess, Bearer: bearer, IP: ip}, nil
}

func (s *Server) adminOnly(next handlerFn) http.HandlerFunc {
	return s.authed(func(w http.ResponseWriter, r *http.Request) error {
		if !getReq(r).User.IsAdmin {
			return errForbidden("admin only")
		}
		return next(w, r)
	})
}

func (s *Server) setSessionCookie(w http.ResponseWriter, token string, maxAge int) {
	http.SetCookie(w, &http.Cookie{Name: s.Cfg.SessionCookieName(), Value: token, Path: "/", HttpOnly: true,
		Secure: s.Cfg.SecureCookies(), SameSite: http.SameSiteStrictMode, MaxAge: maxAge})
}

// ---- router ----

// Handler builds the full HTTP handler.
func (s *Server) Handler() http.Handler {
	r := chi.NewRouter()
	r.Use(s.secureHeaders, s.logging, s.blockIPs)
	r.Route("/api/v1", func(api chi.Router) {
		api.Use(s.rateLimitAPI, s.csrf, noStore, s.storageGate)
		s.routes(api)
		api.NotFound(func(w http.ResponseWriter, r *http.Request) { s.writeErr(w, r, errNotFound()) })
		api.MethodNotAllowed(func(w http.ResponseWriter, r *http.Request) {
			writeJSON(w, 405, map[string]any{"error": map[string]string{"code": "bad_request", "message": "method not allowed"}})
		})
	})
	r.With(s.publicLimit).Get("/download/"+apkName, s.downloadAPK)
	r.With(s.publicLimit).Get("/download/"+legacyAPKName, func(w http.ResponseWriter, r *http.Request) {
		http.Redirect(w, r, "/download/"+apkName, http.StatusMovedPermanently)
	})
	r.NotFound(s.spa)
	r.MethodNotAllowed(s.spa)
	return r
}

func noStore(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Cache-Control", "no-store")
		next.ServeHTTP(w, r)
	})
}

func (s *Server) routes(r chi.Router) {
	// meta
	r.Get("/meta/info", s.h(s.metaInfo))
	r.Get("/meta/health", s.metaHealth)
	r.Get("/meta/formats", s.h(s.metaFormats))
	r.Get("/meta/app", s.h(s.metaApp))
	r.Get("/meta/login-picture", s.h(s.loginPictureGet))
	r.Get("/meta/privacy", s.authed(s.metaPrivacy))
	// auth
	r.Post("/auth/login", s.h(s.login))
	r.Post("/auth/login/totp", s.h(s.loginTOTP))
	r.Post("/auth/login/email", s.h(s.loginEmailResend))
	r.Post("/auth/email-2fa/setup", s.authed(s.emailMFASetup))
	r.Post("/auth/email-2fa/enable", s.authed(s.emailMFAEnable))
	r.Post("/auth/email-2fa/send", s.authed(s.emailMFASend))
	r.Post("/auth/passkey/login/begin", s.h(s.passkeyLoginBegin))
	r.Post("/auth/passkey/login/finish", s.h(s.passkeyLoginFinish))
	r.Get("/auth/passkeys", s.authed(s.passkeysList))
	r.Post("/auth/passkeys/register/begin", s.authed(s.passkeyRegisterBegin))
	r.Post("/auth/passkeys/register/finish", s.authed(s.passkeyRegisterFinish))
	r.Patch("/auth/passkeys/{id}", s.authed(s.passkeyRename))
	r.Delete("/auth/passkeys/{id}", s.authed(s.passkeyDelete))
	r.Post("/auth/logout", s.authed(s.logout))
	r.Get("/auth/me", s.authed(s.me))
	r.Post("/auth/login-as/end", s.h(s.loginAsEnd))
	r.Post("/auth/password", s.authed(s.changePassword))
	r.Post("/auth/totp/setup", s.authed(s.totpSetup))
	r.Post("/auth/totp/enable", s.authed(s.totpEnable))
	r.Post("/auth/totp/disable", s.authed(s.totpDisable))
	r.Post("/auth/totp/recovery-codes", s.authed(s.totpRecovery))
	r.Get("/auth/sessions", s.authed(s.listSessions))
	r.Post("/auth/sessions/revoke-others", s.authed(s.revokeOthers))
	r.Delete("/auth/sessions/{id}", s.authed(s.deleteSession))
	r.Get("/auth/allowed-ips", s.authed(s.allowedIPsGet))
	r.Put("/auth/allowed-ips", s.authed(s.allowedIPsPut))
	// settings
	r.Get("/me/settings", s.authed(s.getSettings))
	r.Put("/me/settings", s.authed(s.putSettings))
	// browsing
	r.Get("/browse", s.authed(s.browse))
	r.Get("/timeline/buckets", s.authed(s.timelineBuckets))
	r.Get("/timeline", s.authed(s.timeline))
	r.Get("/search", s.authed(s.search))
	r.Get("/favorites", s.authed(s.favorites))
	r.Put("/folders/favorite", s.authed(s.folderFavoriteSet(true)))
	r.Delete("/folders/favorite", s.authed(s.folderFavoriteSet(false)))
	r.Put("/folders/cover", s.authed(s.folderCoverSet))
	r.Delete("/folders/cover", s.authed(s.folderCoverClear))
	r.Get("/memories", s.authed(s.memories))
	r.Get("/map", s.authed(s.mapPoints))
	r.Get("/events", s.authed(s.events))
	r.Get("/places", s.authed(s.places))
	// people (faces)
	r.Get("/people", s.authed(s.peopleList))
	r.Get("/people/{id}", s.authed(s.personGet))
	r.Get("/people/{id}/thumb", s.authed(s.personThumb))
	r.Patch("/people/{id}", s.authed(s.personPatch))
	r.Post("/people/{id}/merge", s.authed(s.personMerge))
	r.Get("/people/{id}/similar", s.authed(s.personSimilar))
	r.Post("/people/{id}/not-same", s.authed(s.personNotSame))
	r.Get("/media/{id}/faces", s.authed(s.mediaFaces))
	r.Get("/media/{id}/cover-folders", s.authed(s.mediaCoverFolders))
	r.Patch("/faces/{faceId}", s.authed(s.facePatch))
	r.Post("/admin/faces/reindex", s.adminOnly(s.adminFacesReindex))
	// media
	r.Get("/media/{id}", s.authed(s.mediaDetail))
	r.Get("/media/{id}/thumb/{size}", s.authed(s.mediaThumb))
	r.Get("/media/{id}/original", s.authed(s.mediaOriginal))
	r.Get("/media/{id}/playback", s.authed(s.mediaPlayback))
	r.Get("/media/{id}/video", s.authed(s.mediaVideo))
	r.Post("/media/{id}/cast", s.authed(s.mediaCast))
	r.Get("/cast/{token}", s.h(s.castServe))
	r.Put("/media/{id}/favorite", s.authed(s.favoriteSet(true)))
	r.Delete("/media/{id}/favorite", s.authed(s.favoriteSet(false)))
	r.Post("/media/{id}/edit", s.authed(s.mediaEdit))
	r.Get("/media/{id}/develop", s.authed(s.developGet))
	r.Post("/media/{id}/develop/preview", s.authed(s.developPreview))
	r.Post("/media/{id}/develop/detail", s.authed(s.developDetail))
	r.Post("/media/{id}/develop", s.authed(s.developSave))
	r.Get("/develop/films", s.authed(s.filmsList))
	r.Post("/develop/films", s.adminOnly(s.filmAdd))
	r.Delete("/develop/films/{id}", s.adminOnly(s.filmDelete))
	r.Get("/develop/recipes", s.authed(s.recipesList))
	r.Post("/develop/recipes", s.authed(s.recipeSave))
	r.Delete("/develop/recipes/{id}", s.authed(s.recipeDelete))
	r.Patch("/media/{id}", s.authed(s.mediaPatch))
	// filesystem
	r.Post("/fs/mkdir", s.authed(s.fsMkdir))
	r.Post("/fs/rename", s.authed(s.fsRename))
	r.Post("/fs/move", s.authed(s.fsMove(true)))
	r.Post("/fs/copy", s.authed(s.fsMove(false)))
	r.Post("/fs/delete", s.authed(s.fsDelete))
	r.Post("/fs/download", s.authed(s.fsDownload))
	r.Get("/fs/download/{token}", s.h(s.fsDownloadGet))
	// trash
	r.Get("/trash", s.authed(s.trashList))
	r.Get("/trash/{id}/thumb", s.authed(s.trashThumb))
	r.Post("/trash/restore", s.authed(s.trashRestore))
	r.Post("/trash/purge", s.authed(s.trashPurge))
	// uploads
	r.Get("/inbox", s.authed(s.inboxList))
	r.Get("/inbox/unread", s.authed(s.inboxCount))
	r.Post("/inbox/read", s.authed(s.inboxRead))
	r.Delete("/inbox", s.authed(s.inboxClear))
	r.Post("/uploads", s.authed(s.uploadCreate))
	r.Get("/uploads/{id}", s.authed(s.uploadStatus))
	r.Put("/uploads/{id}", s.authed(s.uploadChunk))
	r.Post("/uploads/{id}/complete", s.authed(s.uploadComplete))
	r.Delete("/uploads/{id}", s.authed(s.uploadDelete))
	r.Post("/backup/check", s.authed(s.backupCheck))
	r.Post("/backup/places/check", s.authed(s.placesCheck))
	r.Post("/backup/places/restore", s.authed(s.placesRestore))
	// vaults
	r.Get("/vaults", s.authed(s.vaultsList))
	r.Post("/vaults", s.authed(s.vaultsCreate))
	r.Route("/vaults/{id}", func(v chi.Router) {
		v.Get("/", s.authed(s.vaultGet))
		v.Delete("/", s.authed(s.vaultDelete))
		v.Patch("/", s.authed(s.vaultPatch))
		v.Post("/unlock", s.authed(s.vaultUnlock))
		v.Post("/lock", s.authed(s.vaultLock))
		v.Post("/password", s.authed(s.vaultPassword))
		v.Post("/recovery-key", s.authed(s.vaultRecoveryKey))
		v.Post("/devices", s.authed(s.vaultDeviceAdd))
		v.Delete("/devices/{deviceId}", s.authed(s.vaultDeviceRemove))
		v.Post("/decrypt", s.authed(s.vaultDecrypt))
		v.Post("/encrypt-plaintext", s.authed(s.vaultEncryptPlaintext))
		v.Get("/browse", s.authed(s.vaultBrowse))
		v.Get("/items/{itemId}", s.authed(s.vaultItemDetail))
		v.Get("/items/{itemId}/thumb/{size}", s.authed(s.vaultThumbHandler))
		v.Get("/items/{itemId}/original", s.authed(s.vaultOriginal))
		v.Get("/items/{itemId}/playback", s.authed(s.vaultPlayback))
		v.Get("/items/{itemId}/video", s.authed(s.vaultVideo))
		v.Post("/items/{itemId}/edit", s.authed(s.vaultEdit))
		v.Post("/fs/mkdir", s.authed(s.vaultFsMkdir))
		v.Post("/fs/rename", s.authed(s.vaultFsRename))
		v.Post("/fs/move", s.authed(s.vaultFsMove))
		v.Post("/fs/copy", s.authed(s.vaultFsCopy))
		v.Post("/fs/delete", s.authed(s.vaultFsDelete))
		v.Post("/import", s.authed(s.vaultImport))
		v.Post("/export", s.authed(s.vaultExport))
		v.Post("/download", s.authed(s.vaultDownload))
	})
	// shares and links
	r.Get("/users/lookup", s.authed(s.usersLookup))
	r.Get("/groups/lookup", s.authed(s.groupsLookup))
	// albums
	r.Get("/albums", s.authed(s.albumsList))
	r.Post("/albums", s.authed(s.albumsCreate))
	r.Post("/albums/import", s.authed(s.albumsImport))
	r.Get("/albums/{id}", s.authed(s.albumGet))
	r.Patch("/albums/{id}", s.authed(s.albumPatch))
	r.Delete("/albums/{id}", s.authed(s.albumDelete))
	r.Post("/albums/{id}/items", s.authed(s.albumItems(true)))
	r.Post("/albums/{id}/items/remove", s.authed(s.albumItems(false)))
	r.Post("/albums/{id}/folders", s.authed(s.albumFolderAdd))
	r.Delete("/albums/{id}/folders/{sourceId}", s.authed(s.albumFolderRemove))
	r.Post("/albums/{id}/folder-items", s.authed(s.albumFolderItems))
	r.Get("/albums/{id}/shares", s.authed(s.albumSharesList))
	r.Post("/albums/{id}/shares", s.authed(s.albumSharesCreate))
	r.Patch("/albums/{id}/shares/{shareId}", s.authed(s.albumSharesPatch))
	r.Delete("/albums/{id}/shares/{shareId}", s.authed(s.albumSharesDelete))
	r.Get("/shares", s.authed(s.sharesList))
	r.Post("/shares", s.authed(s.sharesCreate))
	r.Patch("/shares/{id}", s.authed(s.sharesPatch))
	r.Delete("/shares/{id}", s.authed(s.sharesDelete))
	r.Get("/shares/received", s.authed(s.sharesReceived))
	r.Get("/links", s.authed(s.linksList))
	r.Post("/links", s.authed(s.linksCreate))
	r.Patch("/links/{id}", s.authed(s.linksPatch))
	r.Delete("/links/{id}", s.authed(s.linksDelete))
	// public
	r.Route("/public/{token}", func(p chi.Router) {
		p.Use(s.publicLimit)
		p.Get("/", s.h(s.publicInfo))
		p.Post("/unlock", s.h(s.publicUnlock))
		p.Get("/browse", s.h(s.publicBrowse))
		p.Get("/media/{id}/thumb/{size}", s.h(s.publicThumb))
		p.Get("/media/{id}/original", s.h(s.publicOriginal))
		p.Get("/media/{id}/playback", s.h(s.publicPlayback))
		p.Get("/media/{id}/video", s.h(s.publicVideo))
		p.Post("/download", s.h(s.publicDownload))
	})
	// admin
	r.Get("/admin/settings", s.adminOnly(s.adminSettingsGet))
	r.Patch("/admin/settings", s.adminOnly(s.adminSettingsPatch))
	r.Put("/admin/login-picture", s.adminOnly(s.loginPictureSet))
	r.Delete("/admin/login-picture", s.adminOnly(s.loginPictureClear))
	r.Get("/admin/security", s.adminOnly(s.adminSecurityGet))
	r.Patch("/admin/security", s.adminOnly(s.adminSecurityPatch))
	r.Post("/admin/security/unlock", s.adminOnly(s.adminSecurityUnlock))
	r.Put("/admin/security/notifications", s.adminOnly(s.adminNotifyPut))
	r.Post("/admin/security/notifications/{id}/test", s.adminOnly(s.adminNotifyTest))
	r.Get("/admin/storage", s.adminOnly(s.adminStorage))
	r.Post("/admin/storage/check", s.adminOnly(s.adminStorageCheck))
	r.Post("/admin/storage/adopt", s.adminOnly(s.adminStorageAdopt))
	r.Post("/admin/storage/confirm-scan", s.adminOnly(s.adminStorageConfirmScan))
	r.Get("/admin/users", s.adminOnly(s.adminUsersList))
	r.Post("/admin/users", s.adminOnly(s.adminUsersCreate))
	r.Patch("/admin/users/{id}", s.adminOnly(s.adminUsersPatch))
	r.Delete("/admin/users/{id}", s.adminOnly(s.adminUsersDelete))
	r.Post("/admin/users/{id}/login-as", s.adminOnly(s.loginAs))
	r.Get("/admin/groups", s.adminOnly(s.adminGroupsList))
	r.Post("/admin/groups", s.adminOnly(s.adminGroupsCreate))
	r.Patch("/admin/groups/{id}", s.adminOnly(s.adminGroupsPatch))
	r.Delete("/admin/groups/{id}", s.adminOnly(s.adminGroupsDelete))
	r.Get("/admin/shared-acl", s.adminOnly(s.adminACLGet))
	r.Put("/admin/shared-acl", s.adminOnly(s.adminACLPut))
	r.Put("/admin/shared-acl/folder", s.adminOnly(s.adminACLFolderPut))
	r.Get("/admin/shared-acl/effective", s.adminOnly(s.adminACLEffective))
	r.Get("/admin/status", s.adminOnly(s.adminStatus))
	r.Get("/admin/processing", s.adminOnly(s.adminProcessingGet))
	r.Put("/admin/processing", s.adminOnly(s.adminProcessingPut))
	r.Get("/admin/dedupe", s.adminOnly(s.adminDedupeGet))
	r.Put("/admin/dedupe", s.adminOnly(s.adminDedupePut))
	r.Post("/admin/dedupe/run", s.adminOnly(s.adminDedupeStart))
	r.Get("/admin/backups", s.adminOnly(s.adminBackups))
	r.Get("/admin/server-backup", s.adminOnly(s.backupStatus))
	r.Post("/admin/server-backup/tasks", s.adminOnly(s.backupTaskCreate))
	r.Put("/admin/server-backup/tasks/{id}", s.adminOnly(s.backupTaskUpdate))
	r.Delete("/admin/server-backup/tasks/{id}", s.adminOnly(s.backupTaskDelete))
	r.Post("/admin/server-backup/tasks/{id}/run", s.adminOnly(s.backupTaskRun))
	r.Get("/admin/server-backup/tasks/{id}/snapshots", s.adminOnly(s.backupSnapshots))
	r.Post("/admin/server-backup/tasks/{id}/restore", s.adminOnly(s.backupRestore))
	r.Post("/admin/server-backup/cancel", s.adminOnly(s.backupCancel))
	r.Post("/backup/report", s.authed(s.backupReport))
	r.Post("/admin/rescan", s.adminOnly(s.adminRescan))
	r.Get("/admin/audit", s.adminOnly(s.adminAudit))
}

func (s *Server) publicLimit(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if ok, d := s.publicRL.Allow(ipKey(s.clientIP(r))); !ok {
			s.writeErr(w, r, errTooMany(d))
			return
		}
		next.ServeHTTP(w, r)
	})
}

// ---- SPA ----

func (s *Server) spa(w http.ResponseWriter, r *http.Request) {
	if strings.HasPrefix(r.URL.Path, "/api/") {
		s.writeErr(w, r, errNotFound())
		return
	}
	if r.Method != http.MethodGet && r.Method != http.MethodHead {
		http.Error(w, "method not allowed", 405)
		return
	}
	clean := path.Clean("/" + r.URL.Path)
	rel := strings.TrimPrefix(clean, "/")
	root := s.Cfg.WebDir
	if rel != "" && !strings.ContainsRune(rel, 0) {
		full := filepath.Join(root, filepath.FromSlash(rel))
		if st, err := os.Stat(full); err == nil && st.Mode().IsRegular() && strings.HasPrefix(full, filepath.Clean(root)+string(filepath.Separator)) {
			if strings.HasPrefix(clean, "/assets/") {
				w.Header().Set("Cache-Control", "public, max-age=31536000, immutable")
			} else if filepath.Base(full) == "index.html" {
				w.Header().Set("Cache-Control", "no-cache")
			} else {
				w.Header().Set("Cache-Control", "public, max-age=3600")
			}
			f, err := os.Open(full)
			if err == nil {
				defer f.Close()
				http.ServeContent(w, r, filepath.Base(full), st.ModTime(), f)
				return
			}
		}
	}
	if strings.HasPrefix(clean, "/assets/") {
		http.NotFound(w, r)
		return
	}
	idx := filepath.Join(root, "index.html")
	f, err := os.Open(idx)
	if err != nil {
		http.Error(w, "web UI not installed", 404)
		return
	}
	defer f.Close()
	st, _ := f.Stat()
	w.Header().Set("Cache-Control", "no-cache")
	w.Header().Set("Content-Type", "text/html; charset=utf-8")
	http.ServeContent(w, r, "index.html", st.ModTime(), f)
}

// ---- misc helpers ----

func (s *Server) metaInfo(w http.ResponseWriter, r *http.Request) error {
	v, commit, built := config.BuildInfo()
	writeJSON(w, 200, map[string]any{"name": "PhotoRack", "version": v, "commit": commit, "buildDate": built, "apiMajor": config.APIMajor,
		"storageOk": s.Storage == nil || !s.Storage.Blocked(), "require2fa": s.Cfg.Require2FA, "features": s.featureFlags(), "geodataAttribution": geo.Attribution,
		"serverId": s.serverID(r.Context()), "loginPicture": s.loginPicture(r.Context())})
	return nil
}

func (s *Server) metaFormats(w http.ResponseWriter, r *http.Request) error {
	cats := []map[string]any{}
	for _, c := range media.Categories() {
		cats = append(cats, map[string]any{"key": c.Key, "extensions": c.Extensions})
	}
	writeJSON(w, 200, map[string]any{"categories": cats})
	return nil
}

func rfc3339(t time.Time) string { return t.UTC().Format(time.RFC3339) }

func queryInt(r *http.Request, key string, def, min, max int) int {
	v := r.URL.Query().Get(key)
	if v == "" {
		return def
	}
	n, err := strconv.Atoi(v)
	if err != nil || n < min {
		return def
	}
	if n > max {
		return max
	}
	return n
}

func pageParams(r *http.Request) (offset, limit int) {
	return queryInt(r, "offset", 0, 0, 1<<30), queryInt(r, "limit", 200, 1, 1000)
}

func urlEscapeFilename(n string) string { return url.PathEscape(n) }

func contentDisposition(kind, name string) string {
	ascii := strings.Map(func(r rune) rune {
		if r < 0x20 || r > 0x7e || r == '"' || r == '\\' || r == '%' || r == ';' {
			return '_'
		}
		return r
	}, name)
	return kind + `; filename="` + ascii + `"; filename*=UTF-8''` + urlEscapeFilename(name)
}
