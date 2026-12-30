package api

import (
	"context"
	"net"
	"net/http"
	"regexp"
	"sort"
	"strconv"
	"strings"
	"time"

	"github.com/go-chi/chi/v5"

	"photorack/internal/auth"
	"photorack/internal/media"
	"photorack/internal/notify"
)

// languageRe accepts a language code such as en, bg or pt-BR: the clients have one translation file per
// code (web/src/i18n/locales, mobile/lib/l10n), and the server only stores the choice.
var languageRe = regexp.MustCompile(`^[a-z]{2,3}(-[A-Za-z0-9]{2,8}){0,2}$`)

type userJSON struct {
	ID          int64  `json:"id"`
	Username    string `json:"username"`
	DisplayName string `json:"displayName"`
	IsAdmin     bool   `json:"isAdmin"`
	TOTPEnabled bool   `json:"totpEnabled"`
	// MFAEmail is the address of two-step verification by e-mail; "" = not used.
	MFAEmail   string     `json:"mfaEmail"`
	Disabled   bool       `json:"disabled"`
	CreatedAt  string     `json:"createdAt"`
	QuotaBytes *int64     `json:"quotaBytes"`
	UsedBytes  int64      `json:"usedBytes"`
	Groups     []groupRef `json:"groups"`
	FullAccess bool       `json:"fullAccess"`
	// FullAccessActive is true when the flag is set and effective, see auth.User.FullAccessActive.
	FullAccessActive bool `json:"fullAccessActive"`
	HasPasskey       bool `json:"hasPasskey"`
	// AllowedIPs are the only addresses the account may be used from; empty = everywhere.
	AllowedIPs []string `json:"allowedIps"`
}

func (s *Server) userOut(r *http.Request, u *auth.User) userJSON {
	used, _ := s.Lib.UsedBytes(r.Context(), "users/"+u.Username)
	return userJSON{ID: u.ID, Username: u.Username, DisplayName: u.DisplayName, IsAdmin: u.IsAdmin, TOTPEnabled: u.TOTPEnabled, MFAEmail: u.MFAEmail,
		Disabled: u.Disabled, CreatedAt: rfc3339(u.CreatedAt), QuotaBytes: u.QuotaBytes, UsedBytes: used, Groups: s.explicitGroups(r.Context(), u.ID),
		FullAccess: u.FullAccess, FullAccessActive: u.FullAccessActive(), HasPasskey: u.HasPasskey, AllowedIPs: append([]string{}, u.AllowedIPs...)}
}

func (s *Server) enrollmentRequired(u *auth.User) bool { return s.Cfg.Require2FA && !u.HasMFA() }

// ipKey maps a client address to its rate-limit bucket: IPv4 addresses individually, IPv6
// addresses by /64 (a single host can use billions of addresses inside its /64).
func ipKey(ip string) string {
	p := net.ParseIP(ip)
	if p == nil {
		return ip
	}
	if p4 := p.To4(); p4 != nil {
		return p4.String()
	}
	return p.Mask(net.CIDRMask(64, 128)).String() + "/64"
}

// Login lockout keys. Failures are keyed by (ip bucket, username) so one attacker cannot lock
// a victim out from everywhere; a looser per-username cap still stops distributed guessing but
// is not applied to clients presenting a valid known-device token for that account. The limits
// come from the security settings (applySecurity).

func pairKey(ip, ukey string) string { return "p:" + ipKey(ip) + "|" + ukey }

// lockCheck returns a 429 error when the ip, the (ip, username) pair or the username is locked.
func (s *Server) lockCheck(ip, ukey string) error {
	return s.lockCheckKnown(ip, ukey, false)
}

func (s *Server) lockCheckKnown(ip, ukey string, known bool) error {
	if l, d := s.ipLock.Locked(ipKey(ip)); l {
		return errTooMany(d)
	}
	if ukey != "" {
		if l, d := s.pairLock.Locked(pairKey(ip, ukey)); l {
			return errTooMany(d)
		}
		if !known {
			if l, d := s.userLock.Locked(ukey); l {
				return errTooMany(d)
			}
		}
	}
	return nil
}

func (s *Server) authFail(ip, ukey string) {
	s.ipLock.Fail(ipKey(ip))
	if ukey != "" {
		s.pairLock.Fail(pairKey(ip, ukey))
		s.userLock.Fail(ukey)
	}
}

// loginAttempt is one atomically reserved credential check (see Lockout.Reserve).
type loginAttempt struct {
	s           *Server
	ipk, pk, uk string
	useUser     bool
}

// reserveLogin counts an attempt on the ip, (ip, username) and (unless the caller is a known
// device) username keys before any expensive hashing happens; it fails with 429 when one of
// them is locked.
func (s *Server) reserveLogin(ip, ukey string, known bool) (*loginAttempt, error) {
	la := &loginAttempt{s: s, ipk: ipKey(ip), pk: pairKey(ip, ukey), uk: ukey, useUser: !known}
	if ok, d := s.ipLock.Reserve(la.ipk); !ok {
		return nil, errTooMany(d)
	}
	if ok, d := s.pairLock.Reserve(la.pk); !ok {
		s.ipLock.Refund(la.ipk)
		return nil, errTooMany(d)
	}
	if la.useUser {
		if ok, d := s.userLock.Reserve(la.uk); !ok {
			s.ipLock.Refund(la.ipk)
			s.pairLock.Refund(la.pk)
			return nil, errTooMany(d)
		}
	}
	return la, nil
}

// Release gives the reserved attempt back without clearing earlier failures (password
// accepted, second factor still pending).
func (la *loginAttempt) Release() {
	la.s.ipLock.Refund(la.ipk)
	la.s.pairLock.Refund(la.pk)
	if la.useUser {
		la.s.userLock.Refund(la.uk)
	}
}

// Success clears the failure state after the whole login succeeded.
func (la *loginAttempt) Success() {
	la.s.ipLock.Refund(la.ipk)
	la.s.pairLock.Reset(la.pk)
	if la.useUser {
		la.s.userLock.Reset(la.uk)
	}
}

// ---- known devices ----

const knownDeviceTTL = 180 * 24 * time.Hour

func (s *Server) knownDeviceCookieName() string { return "photorack_known" }

func (s *Server) knownDeviceToken(username string, exp int64) string {
	e := strconv.FormatInt(exp, 10)
	return e + "." + auth.MAC(s.Cfg.SecretKey, "known|"+username+"|"+e)
}

func (s *Server) validKnownDevice(tok, username string) bool {
	e, _, ok := strings.Cut(tok, ".")
	n, err := strconv.ParseInt(e, 10, 64)
	if !ok || err != nil || time.Now().Unix() > n {
		return false
	}
	return auth.EqualStrings(tok, s.knownDeviceToken(username, n))
}

// isKnownDevice looks for a known-device token in the cookie or, for mobile clients, the
// request body field.
func (s *Server) isKnownDevice(r *http.Request, username, bodyTok string) bool {
	if bodyTok != "" && s.validKnownDevice(bodyTok, username) {
		return true
	}
	if c, err := r.Cookie(s.knownDeviceCookieName()); err == nil {
		return s.validKnownDevice(c.Value, username)
	}
	return false
}

func (s *Server) finishLogin(w http.ResponseWriter, r *http.Request, u *auth.User, client, device string, known, passkey bool) error {
	ip := s.clientIP(r)
	token, _, err := s.Auth.CreateSession(r.Context(), u.ID, client, device, ip, r.UserAgent(), auth.SessionOptions{Passkey: passkey})
	if err != nil {
		return err
	}
	u.ByPasskey = passkey
	fresh := !known || !s.ipKnown(r.Context(), u.ID, ip)
	s.Audit.Log(u.ID, u.Username, ip, "login", "", client)
	s.notifyLogin(u, ip, notify.Device(device, r.UserAgent()), fresh)
	resp := map[string]any{"user": s.userOut(r, u), "enrollmentRequired": s.enrollmentRequired(u)}
	kd := s.knownDeviceToken(u.Username, time.Now().Add(knownDeviceTTL).Unix())
	if client == "mobile" {
		resp["token"] = token
		resp["knownDevice"] = kd
	} else {
		s.setOwnCookie(w, "", -1)
		s.setSessionCookie(w, token, int(90*24*time.Hour/time.Second))
		http.SetCookie(w, &http.Cookie{Name: s.knownDeviceCookieName(), Value: kd, Path: "/api/v1/auth", HttpOnly: true,
			Secure: s.Cfg.SecureCookies(), SameSite: http.SameSiteStrictMode, MaxAge: int(knownDeviceTTL / time.Second)})
	}
	writeJSON(w, 200, resp)
	return nil
}

func normClient(c string) string {
	if c == "mobile" {
		return "mobile"
	}
	return "web"
}

func (s *Server) login(w http.ResponseWriter, r *http.Request) error {
	var in struct {
		Username    string          `json:"username"`
		Password    string          `json:"password"`
		Client      string          `json:"client"`
		DeviceName  string          `json:"deviceName"`
		KnownDevice string          `json:"knownDevice"`
		Captcha     *auth.PowAnswer `json:"captcha"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	ip := s.clientIP(r)
	if ok, d := s.loginRL.Allow(ipKey(ip)); !ok {
		return errTooMany(d)
	}
	uname := strings.ToLower(strings.TrimSpace(in.Username))
	if len(uname) > 64 || len(in.Password) > auth.MaxPasswordLength {
		return &apiError{Status: 401, Code: "unauthorized", Msg: "invalid username or password"}
	}
	ukey := "u:" + uname
	known := s.isKnownDevice(r, uname, in.KnownDevice)
	if err := s.checkCaptcha(ip, ukey, known, in.Captcha); err != nil {
		return err
	}
	la, err := s.reserveLogin(ip, ukey, known)
	if err != nil {
		s.Audit.Log(0, uname, ip, "login_blocked", "", "")
		return err
	}
	u, err := s.Auth.Authenticate(r.Context(), uname, in.Password)
	if err != nil {
		s.Audit.Log(0, uname, ip, "login_failed", "", "")
		return &apiError{Status: 401, Code: "unauthorized", Msg: "invalid username or password"}
	}
	if s.loginIPDenied(u, ip, notify.Device(in.DeviceName, r.UserAgent())) {
		return &apiError{Status: 401, Code: "unauthorized", Msg: "invalid username or password"}
	}
	client := normClient(in.Client)
	if u.HasMFA() {
		// The attempt stays reserved until the second factor is verified (see loginTOTP).
		tok := s.Auth.NewMFAToken(u.ID, client, in.DeviceName)
		la.Release()
		if tok == "" {
			return errTooMany(time.Minute)
		}
		writeJSON(w, 200, s.mfaChallenge(u, tok))
		return nil
	}
	la.Success()
	return s.finishLogin(w, r, u, client, in.DeviceName, known, false)
}

func (s *Server) loginTOTP(w http.ResponseWriter, r *http.Request) error {
	var in struct {
		MFAToken    string `json:"mfaToken"`
		Code        string `json:"code"`
		KnownDevice string `json:"knownDevice"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	ip := s.clientIP(r)
	if ok, d := s.loginRL.Allow(ipKey(ip)); !ok {
		return errTooMany(d)
	}
	if err := s.lockCheck(ip, ""); err != nil {
		return err
	}
	res, ok := s.Auth.UseMFAAttempt(in.MFAToken)
	if !ok {
		s.ipLock.Fail(ipKey(ip))
		return &apiError{Status: 401, Code: "unauthorized", Msg: "invalid or expired code"}
	}
	u, err := s.Auth.GetUser(r.Context(), res.UserID)
	if err != nil || u.Disabled {
		return &apiError{Status: 401, Code: "unauthorized", Msg: "invalid or expired code"}
	}
	ukey := "u:" + u.Username
	known := s.isKnownDevice(r, u.Username, in.KnownDevice)
	la, err := s.reserveLogin(ip, ukey, known)
	if err != nil {
		return err
	}
	if s.loginIPDenied(u, ip, notify.Device(res.Device, r.UserAgent())) {
		return &apiError{Status: 401, Code: "unauthorized", Msg: "invalid or expired code"}
	}
	if !s.Auth.VerifySecondFactor(r.Context(), u, in.Code) {
		s.Audit.Log(u.ID, u.Username, ip, "totp_failed", "", "")
		return &apiError{Status: 401, Code: "unauthorized", Msg: "invalid or expired code"}
	}
	la.Success()
	if auth.LooksLikeRecovery(in.Code) {
		s.Audit.Log(u.ID, u.Username, ip, "recovery_code_used", "", "")
	}
	s.Auth.FinishMFA(in.MFAToken)
	return s.finishLogin(w, r, u, res.Client, res.Device, known, false)
}

func (s *Server) logout(w http.ResponseWriter, r *http.Request) error {
	rq := getReq(r)
	s.Auth.RevokeSession(r.Context(), rq.User.ID, rq.Session.ID)
	if rq.Session.By != nil { // signing out ends the administrator's own session too
		if own, u, err := s.ownSession(r); err == nil {
			s.Auth.RevokeSession(r.Context(), u.ID, own.ID)
		}
	}
	s.setOwnCookie(w, "", -1)
	s.setSessionCookie(w, "", -1)
	w.WriteHeader(204)
	return nil
}

func (s *Server) me(w http.ResponseWriter, r *http.Request) error {
	rq := getReq(r)
	u := rq.User
	var by any // the administrator who is signed in as this user
	if b := rq.Session.By; b != nil {
		by = map[string]any{"username": b.Username, "displayName": b.DisplayName}
	}
	writeJSON(w, 200, map[string]any{"user": s.userOut(r, u), "enrollmentRequired": by == nil && s.enrollmentRequired(u), "settings": u.Settings, "actingBy": by})
	return nil
}

// checkPassword verifies the current password with lockout accounting.
func (s *Server) checkPassword(r *http.Request, u *auth.User, pw string) error {
	ip := getReq(r).IP
	ukey := "u:" + u.Username
	if err := s.lockCheck(ip, ukey); err != nil {
		return err
	}
	if !auth.VerifyPassword(pw, u.PasswordHash) {
		s.authFail(ip, ukey)
		s.Audit.Log(u.ID, u.Username, ip, "reauth_failed", "", "")
		return &apiError{Status: 403, Code: "forbidden", Msg: "wrong password"}
	}
	return nil
}

func (s *Server) changePassword(w http.ResponseWriter, r *http.Request) error {
	var in struct{ CurrentPassword, NewPassword string }
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	rq := getReq(r)
	if err := s.checkPassword(r, rq.User, in.CurrentPassword); err != nil {
		return err
	}
	if err := auth.ValidatePassword(in.NewPassword); err != nil {
		return errBad(err.Error())
	}
	if err := s.Auth.SetPassword(r.Context(), rq.User.ID, in.NewPassword); err != nil {
		return err
	}
	s.Auth.RevokeOthers(r.Context(), rq.User.ID, rq.Session.ID)
	s.vaults.lockUser(rq.User.ID) // vaults must be unlocked again after a password change
	s.Audit.Log(rq.User.ID, rq.actor(), rq.IP, "password_changed", "", "")
	w.WriteHeader(204)
	return nil
}

func (s *Server) totpSetup(w http.ResponseWriter, r *http.Request) error {
	var in struct{ Password string }
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	rq := getReq(r)
	if err := s.checkPassword(r, rq.User, in.Password); err != nil {
		return err
	}
	if err := needsPasskey(rq.User); err != nil {
		return err
	}
	secret, url, qr, err := s.Auth.BeginTOTPSetup(r.Context(), rq.User)
	if err == auth.ErrTOTPState {
		return errConflict("two-factor authentication is already enabled")
	}
	if err != nil {
		return err
	}
	writeJSON(w, 200, map[string]any{"secret": secret, "otpauthUrl": url, "qrPng": qr})
	return nil
}

func (s *Server) totpEnable(w http.ResponseWriter, r *http.Request) error {
	var in struct{ Code string }
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	rq := getReq(r)
	if err := s.lockCheck(rq.IP, "u:"+rq.User.Username); err != nil {
		return err
	}
	codes, err := s.Auth.EnableTOTP(r.Context(), rq.User, in.Code)
	if err == auth.ErrInvalidCreds {
		s.authFail(rq.IP, "u:"+rq.User.Username)
		return errBad("invalid code")
	}
	if err == auth.ErrTOTPState {
		return errConflict("no pending setup or already enabled")
	}
	if err != nil {
		return err
	}
	// Enabling 2FA ends every other session: they were established without the second factor.
	s.Auth.RevokeOthers(r.Context(), rq.User.ID, rq.Session.ID)
	s.Audit.Log(rq.User.ID, rq.actor(), rq.IP, "totp_enabled", "", "")
	writeJSON(w, 200, map[string]any{"recoveryCodes": codes})
	return nil
}

func (s *Server) totpReauth(w http.ResponseWriter, r *http.Request) (*auth.User, error) {
	var in struct{ Password, Code string }
	if err := decodeJSON(w, r, &in); err != nil {
		return nil, err
	}
	rq := getReq(r)
	if !rq.User.HasMFA() {
		return nil, errConflict("two-factor authentication is not enabled")
	}
	if err := s.checkPassword(r, rq.User, in.Password); err != nil {
		return nil, err
	}
	if !s.Auth.VerifySecondFactor(r.Context(), rq.User, in.Code) {
		s.authFail(rq.IP, "u:"+rq.User.Username)
		return nil, &apiError{Status: 403, Code: "forbidden", Msg: "invalid code"}
	}
	return rq.User, nil
}

func (s *Server) totpDisable(w http.ResponseWriter, r *http.Request) error {
	if s.Cfg.Require2FA {
		return errForbidden("two-factor authentication is mandatory on this server")
	}
	u, err := s.totpReauth(w, r)
	if err != nil {
		return err
	}
	if err := s.Auth.DisableTOTP(r.Context(), u.ID); err != nil {
		return err
	}
	s.Audit.Log(u.ID, u.Username, getReq(r).IP, "totp_disabled", "", "")
	w.WriteHeader(204)
	return nil
}

func (s *Server) totpRecovery(w http.ResponseWriter, r *http.Request) error {
	u, err := s.totpReauth(w, r)
	if err != nil {
		return err
	}
	codes, err := s.Auth.RegenerateRecovery(r.Context(), u.ID)
	if err != nil {
		return err
	}
	s.Audit.Log(u.ID, u.Username, getReq(r).IP, "recovery_codes_regenerated", "", "")
	writeJSON(w, 200, map[string]any{"recoveryCodes": codes})
	return nil
}

func (s *Server) listSessions(w http.ResponseWriter, r *http.Request) error {
	rq := getReq(r)
	list, err := s.Auth.ListSessions(r.Context(), rq.User.ID)
	if err != nil {
		return err
	}
	// Current session first, then most recently seen.
	sort.SliceStable(list, func(i, j int) bool {
		ci, cj := list[i].ID == rq.Session.ID, list[j].ID == rq.Session.ID
		if ci != cj {
			return ci
		}
		return list[i].LastSeenAt.After(list[j].LastSeenAt)
	})
	out := make([]map[string]any, 0, len(list))
	for _, x := range list {
		out = append(out, map[string]any{"id": x.ID, "client": x.Client, "deviceName": x.DeviceName, "ip": x.IP, "userAgent": x.UserAgent,
			"createdAt": rfc3339(x.CreatedAt), "lastSeenAt": rfc3339(x.LastSeenAt), "current": x.ID == rq.Session.ID})
	}
	writeJSON(w, 200, out)
	return nil
}

// revokeOthers signs out every session of the caller except the current one.
func (s *Server) revokeOthers(w http.ResponseWriter, r *http.Request) error {
	rq := getReq(r)
	n, err := s.Auth.RevokeOthersCount(r.Context(), rq.User.ID, rq.Session.ID)
	if err != nil {
		return err
	}
	s.Audit.Log(rq.User.ID, rq.actor(), rq.IP, "sessions_revoked_others", "", strconv.Itoa(n))
	writeJSON(w, 200, map[string]int{"revoked": n})
	return nil
}

func (s *Server) deleteSession(w http.ResponseWriter, r *http.Request) error {
	rq := getReq(r)
	ok, err := s.Auth.RevokeSession(r.Context(), rq.User.ID, chi.URLParam(r, "id"))
	if err != nil {
		return err
	}
	if !ok {
		return errNotFound()
	}
	s.Audit.Log(rq.User.ID, rq.actor(), rq.IP, "session_revoked", chi.URLParam(r, "id"), "")
	w.WriteHeader(204)
	return nil
}

// ---- settings ----

func (s *Server) getSettings(w http.ResponseWriter, r *http.Request) error {
	writeJSON(w, 200, getReq(r).User.Settings)
	return nil
}

func (s *Server) putSettings(w http.ResponseWriter, r *http.Request) error {
	m, err := decodeRaw(w, r)
	if err != nil {
		return err
	}
	rq := getReq(r)
	st := rq.User.Settings
	if v, ok := m["visibleExtensions"]; ok {
		var exts []string
		if err := jsonUnmarshal(v, &exts); err != nil {
			return errBad("visibleExtensions must be an array or null")
		}
		if string(v) == "null" {
			st.VisibleExtensions = nil
		} else {
			clean := []string{}
			seen := map[string]bool{}
			for _, e := range exts {
				e = strings.ToLower(strings.TrimPrefix(strings.TrimSpace(e), "."))
				if media.Category(e) == "" {
					return errBad("unsupported extension: " + e)
				}
				if !seen[e] {
					seen[e] = true
					clean = append(clean, e)
				}
			}
			st.VisibleExtensions = clean
		}
	}
	if v, ok := m["hideRawDuplicates"]; ok { // older apps
		var hide bool
		if err := jsonUnmarshal(v, &hide); err != nil {
			return errBad("hideRawDuplicates must be boolean")
		}
		if hide {
			st.SetRawPairs(auth.RawPairsJPEG)
		} else if st.RawPairs == auth.RawPairsJPEG {
			st.SetRawPairs(auth.RawPairsBoth)
		}
	}
	if v, ok := m["rawPairs"]; ok {
		var p string
		if err := jsonUnmarshal(v, &p); err != nil || !auth.ValidRawPairs(p) {
			return errBad("rawPairs must be jpeg, raw or both")
		}
		st.SetRawPairs(p)
	}
	if v, ok := m["language"]; ok {
		var l string
		if err := jsonUnmarshal(v, &l); err != nil || !languageRe.MatchString(l) {
			return errBad("language must be a language code such as en, bg or pt-BR")
		}
		st.Language = l
	}
	if v, ok := m["defaultView"]; ok {
		var l string
		if err := jsonUnmarshal(v, &l); err != nil || (l != "timeline" && l != "folders") {
			return errBad("defaultView must be timeline or folders")
		}
		st.DefaultView = l
	}
	if v, ok := m["theme"]; ok {
		var th auth.Theme
		if err := jsonUnmarshal(v, &th); err != nil || !validTheme(th) {
			return errBad("theme must hold a name and #rrggbb colors")
		}
		st.Theme = th
	}
	if v, ok := m["backupFolder"]; ok {
		var l string
		if err := jsonUnmarshal(v, &l); err != nil {
			return errBad("backupFolder must be a string")
		}
		l = strings.Trim(strings.TrimSpace(l), "/")
		if l != "" {
			for _, c := range strings.Split(l, "/") {
				if err := validName(c); err != nil {
					return errBad("invalid backupFolder")
				}
			}
		}
		if l != "" {
			if err := s.ensureBackupFolder(r, l); err != nil {
				return err
			}
		}
		st.BackupFolder = l
	}
	if err := s.Auth.SaveSettings(r.Context(), rq.User.ID, st); err != nil {
		return err
	}
	writeJSON(w, 200, st)
	return nil
}

// unlockWatcher applies "photorack user unlock <name>" requests written by the CLI: it
// clears the username and (ip, username) lock state held in this process.
func (s *Server) unlockWatcher() {
	t := time.NewTicker(3 * time.Second)
	defer t.Stop()
	for {
		select {
		case <-s.Quit:
			return
		case <-t.C:
		}
		s.loadSecurity(context.Background())
		rows, err := s.DB.R.Query(`SELECT username FROM unlock_requests`)
		if err != nil {
			continue
		}
		var names []string
		for rows.Next() {
			var n string
			if rows.Scan(&n) == nil {
				names = append(names, n)
			}
		}
		rows.Close()
		for _, n := range names {
			uk := "u:" + n
			s.userLock.Reset(uk)
			s.pairLock.ResetMatching(func(k string) bool { return strings.HasSuffix(k, "|"+uk) })
			s.DB.W.Exec(`DELETE FROM unlock_requests WHERE username=?`, n)
		}
	}
}
