package api

import (
	"net/http"
	"strings"
	"time"

	"photorack/internal/config"
	"photorack/internal/db"
	"photorack/internal/faces"
	"photorack/internal/storage"
)

func commitOnly() string {
	_, c, _ := config.BuildInfo()
	return c
}

// schemaInfo is the migration state shown to admins.
func (s *Server) schemaInfo() map[string]any {
	var last any
	if b := s.DB.LastBackup; b != nil {
		last = map[string]any{"file": b.File, "at": rfc3339(b.At), "fromSchema": b.FromSchema, "toSchema": b.ToSchema}
	}
	return map[string]any{"current": s.DB.SchemaVersion(), "latest": db.LatestSchema(), "lastBackup": last}
}

// storageGate rejects library-changing requests while the library is in storage safe mode: they
// would write to a directory that is not the real library.
func (s *Server) storageGate(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if s.Backup.Exclusive() && r.Method != http.MethodGet && r.Method != http.MethodHead && r.Method != http.MethodOptions {
			// What is written now would vanish when the restored database takes over.
			s.writeErr(w, r, &apiError{Status: 503, Code: "restoring", Msg: "a backup is being restored; try again in a few minutes", Retry: time.Minute})
			return
		}
		if s.Storage != nil && s.Storage.Blocked() {
			switch r.Method {
			case http.MethodGet, http.MethodHead, http.MethodOptions:
			default:
				p := strings.TrimPrefix(r.URL.Path, "/api/v1")
				if !strings.HasPrefix(p, "/auth/") && !strings.HasPrefix(p, "/me/") && !strings.HasPrefix(p, "/meta/") && !strings.HasPrefix(p, "/admin/") {
					s.writeErr(w, r, &apiError{Status: 503, Code: "storage_unavailable", Msg: "the photo library is not available (storage safe mode); ask an administrator"})
					return
				}
			}
		}
		next.ServeHTTP(w, r)
	})
}

// metaHealth is a detail-free status for uptime monitors.
func (s *Server) metaHealth(w http.ResponseWriter, r *http.Request) {
	if s.Storage != nil && !s.Storage.Healthy() {
		writeJSON(w, 503, map[string]any{"status": "degraded"})
		return
	}
	writeJSON(w, 200, map[string]any{"status": "ok"})
}

func (s *Server) storageOr503() (*storage.Manager, error) {
	if s.Storage == nil {
		return nil, &apiError{Status: 503, Code: "unavailable", Msg: "storage checks are not running"}
	}
	return s.Storage, nil
}

func (s *Server) adminStorage(w http.ResponseWriter, r *http.Request) error {
	m, err := s.storageOr503()
	if err != nil {
		return err
	}
	st := m.Status()
	if st.CheckedAt == "" {
		st = m.Check(r.Context())
	}
	writeJSON(w, 200, st)
	return nil
}

func (s *Server) adminStorageCheck(w http.ResponseWriter, r *http.Request) error {
	m, err := s.storageOr503()
	if err != nil {
		return err
	}
	writeJSON(w, 200, m.Check(r.Context()))
	return nil
}

func (s *Server) adminStorageAdopt(w http.ResponseWriter, r *http.Request) error {
	m, err := s.storageOr503()
	if err != nil {
		return err
	}
	var in struct{ Confirm bool }
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	if !in.Confirm {
		return errBad("confirm must be true")
	}
	if err := m.Adopt(r.Context()); err != nil {
		return errConflict(err.Error())
	}
	rq := getReq(r)
	s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "admin_storage_adopt", "", "")
	select {
	case s.Rescan <- "":
	default:
	}
	writeJSON(w, 200, m.Status())
	return nil
}

func (s *Server) adminStorageConfirmScan(w http.ResponseWriter, r *http.Request) error {
	m, err := s.storageOr503()
	if err != nil {
		return err
	}
	if err := m.ConfirmScan(r.Context()); err != nil {
		if err == storage.ErrNothingPending {
			return errConflict(err.Error())
		}
		return err
	}
	rq := getReq(r)
	s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "admin_scan_confirm", "", "")
	select {
	case s.Rescan <- "":
	default:
	}
	w.WriteHeader(202)
	return nil
}

// ---- admin settings ----

const kvCheckUpdates = "setting_check_updates"

func (s *Server) checkUpdates() bool {
	var v string
	if err := s.DB.R.QueryRow(`SELECT value FROM kv WHERE key=?`, kvCheckUpdates).Scan(&v); err != nil {
		return true // default on
	}
	return v != "false"
}

// faceVideos reports whether videos are searched for faces (off by default).
func (s *Server) faceVideos() bool {
	var v string
	return s.DB.R.QueryRow(`SELECT value FROM kv WHERE key=?`, faces.KVVideos).Scan(&v) == nil && v == "true"
}

func (s *Server) adminSettingsGet(w http.ResponseWriter, r *http.Request) error {
	writeJSON(w, 200, map[string]any{"checkUpdates": s.checkUpdates(), "faceVideos": s.faceVideos()})
	return nil
}

func (s *Server) adminSettingsPatch(w http.ResponseWriter, r *http.Request) error {
	m, err := decodeRaw(w, r)
	if err != nil {
		return err
	}
	if v, ok := m["checkUpdates"]; ok {
		var b bool
		if jsonUnmarshal(v, &b) != nil {
			return errBad("checkUpdates must be a boolean")
		}
		val := "true"
		if !b {
			val = "false"
		}
		if _, err := s.DB.W.ExecContext(r.Context(), `INSERT OR REPLACE INTO kv(key,value) VALUES(?,?)`, kvCheckUpdates, val); err != nil {
			return err
		}
		rq := getReq(r)
		s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "admin_settings", "checkUpdates", val)
	}
	if v, ok := m["faceVideos"]; ok {
		var b bool
		if jsonUnmarshal(v, &b) != nil {
			return errBad("faceVideos must be a boolean")
		}
		val := "false"
		if b {
			val = "true"
		}
		if _, err := s.DB.W.ExecContext(r.Context(), `INSERT OR REPLACE INTO kv(key,value) VALUES(?,?)`, faces.KVVideos, val); err != nil {
			return err
		}
		rq := getReq(r)
		s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "admin_settings", "faceVideos", val)
		s.Faces.Wake() // the videos join the queue at once (nil-safe)
	}
	return s.adminSettingsGet(w, r)
}
