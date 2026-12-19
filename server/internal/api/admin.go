package api

import (
	"database/sql"
	"net/http"
	"os"
	"path/filepath"
	"strconv"
	"strings"
	"syscall"
	"time"

	"github.com/go-chi/chi/v5"

	"photorack/internal/auth"
	"photorack/internal/config"
)

// EnsureUserDir creates users/<username>/.
func (s *Server) EnsureUserDir(username string) error {
	return os.MkdirAll(filepath.Join(s.Res.Root, "users", username), 0o755)
}

func (s *Server) adminUsersList(w http.ResponseWriter, r *http.Request) error {
	list, err := s.Auth.ListUsers(r.Context())
	if err != nil {
		return err
	}
	out := []userJSON{}
	for _, u := range list {
		out = append(out, s.userOut(r, u))
	}
	writeJSON(w, 200, out)
	return nil
}

func (s *Server) adminUsersCreate(w http.ResponseWriter, r *http.Request) error {
	m, err := decodeRaw(w, r)
	if err != nil {
		return err
	}
	var username, password, display string
	var isAdmin bool
	var quota *int64
	var groupIDs []int64
	if v, ok := m["groupIds"]; ok {
		if jsonUnmarshal(v, &groupIDs) != nil {
			return errBad("groupIds must be an array of ids")
		}
	}
	jsonUnmarshal(m["username"], &username)
	jsonUnmarshal(m["password"], &password)
	jsonUnmarshal(m["displayName"], &display)
	jsonUnmarshal(m["isAdmin"], &isAdmin)
	if v, ok := m["quotaBytes"]; ok && string(v) != "null" {
		var q int64
		if jsonUnmarshal(v, &q) != nil || q < 0 {
			return errBad("invalid quotaBytes")
		}
		quota = &q
	}
	if !auth.ValidUsername(username) {
		return errBad("username must match ^[a-z0-9][a-z0-9._-]{1,31}$")
	}
	if len(display) > 100 {
		return errBad("displayName too long")
	}
	for _, g := range groupIDs {
		var x int64
		if s.DB.R.QueryRowContext(r.Context(), `SELECT id FROM user_groups WHERE id=?`, g).Scan(&x) != nil {
			return errBad("unknown group id")
		}
	}
	u, err := s.Auth.CreateUser(r.Context(), username, password, display, isAdmin, quota)
	switch err {
	case nil:
	case auth.ErrUsernameTaken:
		return errConflict("username already exists")
	default:
		if strings.Contains(err.Error(), "password") {
			return errBad(err.Error())
		}
		return err
	}
	if len(groupIDs) > 0 {
		if err := s.setUserGroups(r.Context(), u.ID, groupIDs); err != nil {
			return err
		}
	}
	if err := s.EnsureUserDir(u.Username); err != nil {
		return err
	}
	s.Scan.WatchTree("users/" + u.Username)
	rq := getReq(r)
	s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "admin_user_create", u.Username, "")
	if isAdmin {
		s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "admin_granted", u.Username, "")
	}
	writeJSON(w, 201, s.userOut(r, u))
	return nil
}

func (s *Server) targetUser(r *http.Request) (*auth.User, error) {
	id, err := strconv.ParseInt(chi.URLParam(r, "id"), 10, 64)
	if err != nil {
		return nil, errNotFound()
	}
	u, err := s.Auth.GetUser(r.Context(), id)
	if err != nil {
		return nil, errNotFound()
	}
	return u, nil
}

func (s *Server) adminUsersPatch(w http.ResponseWriter, r *http.Request) error {
	u, err := s.targetUser(r)
	if err != nil {
		return err
	}
	m, err := decodeRaw(w, r)
	if err != nil {
		return err
	}
	rq := getReq(r)
	var p auth.UserPatch
	if v, ok := m["displayName"]; ok {
		var d string
		if jsonUnmarshal(v, &d) != nil || len(d) > 100 {
			return errBad("invalid displayName")
		}
		p.DisplayName = &d
	}
	if v, ok := m["isAdmin"]; ok {
		var b bool
		if jsonUnmarshal(v, &b) != nil {
			return errBad("invalid isAdmin")
		}
		p.IsAdmin = &b
	}
	if v, ok := m["disabled"]; ok {
		var b bool
		if jsonUnmarshal(v, &b) != nil {
			return errBad("invalid disabled")
		}
		p.Disabled = &b
	}
	if v, ok := m["quotaBytes"]; ok {
		p.QuotaSet = true
		if string(v) != "null" {
			var q int64
			if jsonUnmarshal(v, &q) != nil || q < 0 {
				return errBad("invalid quotaBytes")
			}
			p.Quota = &q
		}
	}
	var fullAccess *bool
	if v, ok := m["fullAccess"]; ok {
		var b bool
		if jsonUnmarshal(v, &b) != nil {
			return errBad("invalid fullAccess")
		}
		// Only an effective full-access caller may grant or revoke the flag.
		if !rq.User.FullAccessActive() {
			return errForbidden("full access required to change fullAccess")
		}
		fullAccess = &b
	}
	var groupIDs []int64
	setGroups := false
	if v, ok := m["groupIds"]; ok {
		if jsonUnmarshal(v, &groupIDs) != nil {
			return errBad("groupIds must be an array of ids")
		}
		setGroups = true
	}
	var allowedIPs []string
	setIPs := false
	if v, ok := m["allowedIps"]; ok {
		var in []string
		if jsonUnmarshal(v, &in) != nil {
			return errBad("allowedIps must be an array of addresses")
		}
		if allowedIPs, err = normalizeNets(in); err != nil {
			return err
		}
		setIPs = strings.Join(allowedIPs, ",") != strings.Join(u.AllowedIPs, ",")
		if setIPs && u.ID == rq.User.ID {
			return errBad("change your own addresses with PUT /auth/allowed-ips")
		}
	}
	// A non-full-access admin must not be able to take over a full-access account.
	var newPw string
	if v, ok := m["password"]; ok {
		jsonUnmarshal(v, &newPw)
	}
	resetTotp := false
	if v, ok := m["resetTotp"]; ok {
		jsonUnmarshal(v, &resetTotp)
	}
	if u.FullAccess && !rq.User.FullAccessActive() && (newPw != "" || resetTotp || setIPs || p.Disabled != nil || p.IsAdmin != nil) {
		return errForbidden("full access required to change the credentials or state of a full-access account")
	}
	if newPw != "" {
		if u.ID == rq.User.ID {
			return errBad("change your own password with POST /auth/password")
		}
		if err := auth.ValidatePassword(newPw); err != nil {
			return errBad(err.Error())
		}
	}
	p.FullAccess = fullAccess
	if fullAccess != nil && *fullAccess == u.FullAccess {
		p.FullAccess = nil
	}
	if err := s.Auth.PatchUser(r.Context(), u.ID, p); err != nil {
		switch err {
		case auth.ErrLastAdmin, auth.ErrLastFullAccess:
			return errConflict(err.Error())
		}
		return err
	}
	if p.IsAdmin != nil && *p.IsAdmin != u.IsAdmin {
		act := "admin_revoked"
		if *p.IsAdmin {
			act = "admin_granted"
		}
		s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, act, u.Username, "")
	}
	if fullAccess != nil && *fullAccess != u.FullAccess {
		act := "full_access_revoked"
		if *fullAccess {
			act = "full_access_granted"
		}
		s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, act, u.Username, "")
		if s.Faces != nil {
			s.Faces.MarkUserDirty(r.Context(), u.ID)
		}
	}
	if setIPs {
		if err := s.saveAllowedIPs(r, u, allowedIPs); err != nil {
			return err
		}
	}
	if setGroups {
		if err := s.setUserGroups(r.Context(), u.ID, groupIDs); err != nil {
			return err
		}
	}
	s.invalidateACL()
	revoke := p.Disabled != nil && *p.Disabled
	if revoke {
		s.Hub.CloseUser(u.ID)
	}
	if newPw != "" {
		if err := s.Auth.SetPassword(r.Context(), u.ID, newPw); err != nil {
			return err
		}
		revoke = true
		s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "admin_password_reset", u.Username, "")
	}
	if resetTotp {
		s.Auth.DisableTOTP(r.Context(), u.ID)
		revoke = true
		s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "admin_totp_reset", u.Username, "")
	}
	if newPw != "" || resetTotp {
		// A reset after a lost phone or a stolen password: the passkeys may be on that phone.
		if err := s.Auth.DeleteAllPasskeys(r.Context(), u.ID); err != nil {
			return err
		}
	}
	if revoke {
		s.Auth.RevokeOthers(r.Context(), u.ID, "")
	}
	s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "admin_user_update", u.Username, "")
	nu, err := s.Auth.GetUser(r.Context(), u.ID)
	if err != nil {
		return err
	}
	writeJSON(w, 200, s.userOut(r, nu))
	return nil
}

func (s *Server) adminUsersDelete(w http.ResponseWriter, r *http.Request) error {
	u, err := s.targetUser(r)
	if err != nil {
		return err
	}
	rq := getReq(r)
	if u.ID == rq.User.ID {
		return errConflict("cannot delete yourself")
	}
	if u.FullAccess && !rq.User.FullAccessActive() {
		return errForbidden("full access required to delete a full-access account")
	}
	if err := s.Auth.DeleteUserGuarded(r.Context(), u.ID); err != nil {
		if err == auth.ErrLastAdmin || err == auth.ErrLastFullAccess {
			return errConflict(err.Error())
		}
		return err
	}
	s.Hub.CloseUser(u.ID)
	s.vaults.reload() // the vault registry rows went away with the owner (cascade)
	rel := "users/" + u.Username
	if r.URL.Query().Get("deleteFiles") == "true" {
		abs := filepath.Join(s.Res.Root, rel)
		if _, err := os.Lstat(abs); err == nil {
			if _, err := s.moveToTrash(r.Context(), rq.User.ID, rel, abs, true); err != nil {
				return err
			}
		}
	} else {
		s.Scan.RemovePath(r.Context(), rel)
	}
	s.invalidateACL()
	s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "admin_user_delete", u.Username, r.URL.Query().Get("deleteFiles"))
	w.WriteHeader(204)
	return nil
}

func (s *Server) adminStatus(w http.ResponseWriter, r *http.Request) error {
	ctx := r.Context()
	var imgs, vids, raws int
	var total sql.NullInt64
	s.DB.R.QueryRowContext(ctx, `SELECT COALESCE(SUM(category='image'),0), COALESCE(SUM(category='video'),0), COALESCE(SUM(category='raw'),0), SUM(size) FROM media`).Scan(&imgs, &vids, &raws, &total)
	mq, tq, hq, trq := s.Jobs.Queue(ctx)
	running, last, ms := s.Scan.Status()
	var lastScan any
	if !last.IsZero() {
		lastScan = rfc3339(last)
	}
	var st syscall.Statfs_t
	var free, tot uint64
	if syscall.Statfs(s.Res.Root, &st) == nil {
		free, tot = st.Bavail*uint64(st.Bsize), st.Blocks*uint64(st.Bsize)
	}
	tools := map[string]any{}
	for _, k := range []string{"ffmpeg", "imagemagick", "exiftool"} {
		if v := s.Tools.Versions[k]; v != "" {
			tools[k] = v
		} else {
			tools[k] = nil
		}
	}
	tools["video encoding"] = s.Tools.HWAccelLabel()
	writeJSON(w, 200, map[string]any{
		"version": config.Version, "commit": commitOnly(), "buildDate": config.BuildDate, "schema": s.schemaInfo(), "uptimeSec": int64(time.Since(s.started).Seconds()),
		"media": map[string]any{"images": imgs, "videos": vids, "raw": raws, "totalBytes": total.Int64},
		"queue": map[string]any{"metadata": mq, "thumbnails": tq, "hash": hq, "transcode": trq},
		"scan":  map[string]any{"running": running, "lastFullScanAt": lastScan, "lastDurationMs": ms},
		"tools": tools,
		"disk":  map[string]any{"dataFreeBytes": free, "dataTotalBytes": tot},
		"faces": s.facesStatus(ctx),
	})
	return nil
}

func (s *Server) adminRescan(w http.ResponseWriter, r *http.Request) error {
	var in struct{ Path string }
	if r.ContentLength != 0 {
		if err := decodeJSON(w, r, &in); err != nil {
			return err
		}
	}
	rel := ""
	if in.Path != "" && in.Path != "/" {
		a, err := s.access(r)
		if err != nil {
			return err
		}
		t, _, err := s.resolve(a, in.Path)
		if err != nil {
			return err
		}
		if t.IsVirtualNode() {
			return errBad("invalid path")
		}
		rel = t.Rel
	}
	select {
	case s.Rescan <- rel:
	default:
		return errConflict("a rescan is already queued")
	}
	rq := getReq(r)
	s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "admin_rescan", rel, "")
	w.WriteHeader(202)
	return nil
}

func (s *Server) adminAudit(w http.ResponseWriter, r *http.Request) error {
	off, lim := pageParams(r)
	var uid int64
	if v := r.URL.Query().Get("userId"); v != "" {
		uid, _ = strconv.ParseInt(v, 10, 64)
	}
	list, total, err := s.Audit.List(r.Context(), uid, off, lim)
	if err != nil {
		return err
	}
	writeJSON(w, 200, map[string]any{"entries": list, "total": total})
	return nil
}
