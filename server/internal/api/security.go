package api

import (
	"context"
	"database/sql"
	"encoding/base64"
	"encoding/json"
	"errors"
	"net"
	"net/http"
	"sort"
	"strconv"
	"strings"
	"time"

	"github.com/go-chi/chi/v5"

	"photorack/internal/auth"
	"photorack/internal/notify"
)

// Security settings an administrator can change at runtime: sign-in lockout, captcha, blocked
// addresses and notifications. They live in the kv table; `photorack security reset` removes the
// first three from outside, which is the way back in for somebody who locked himself out.
const (
	KVSecurity = "security_settings"
	kvNotify   = "notify_settings" // encrypted with the server key: it holds passwords and tokens
)

// Captcha modes.
const (
	captchaOff    = "off"
	captchaAuto   = "auto" // after failed attempts
	captchaAlways = "always"

	captchaAfter  = 2 // failures of one address and account in mode auto
	maxBlockedIPs = 500
)

type securitySettings struct {
	MaxFailures int      `json:"maxFailures"`
	LockMinutes int      `json:"lockMinutes"`
	Captcha     string   `json:"captcha"`
	BlockedIPs  []string `json:"blockedIps"`
}

func defaultSecurity() securitySettings {
	return securitySettings{MaxFailures: 5, LockMinutes: 15, Captcha: captchaOff, BlockedIPs: []string{}}
}

// securityState is an immutable snapshot of the settings in effect.
type securityState struct {
	securitySettings
	nets              []*net.IPNet
	rawSec, rawNotify string
}

func (s *Server) initSecurity() {
	s.ipSeen = map[string]bool{}
	s.applySecurity(&securityState{securitySettings: defaultSecurity()})
	s.loadSecurity(context.Background())
	if s.Audit != nil {
		s.Audit.OnEvent = s.onAudit
	}
}

func (s *Server) applySecurity(st *securityState) {
	base := time.Duration(st.LockMinutes) * time.Minute
	s.pairLock.SetLimits(st.MaxFailures, base)
	// The caps per address and per account are looser: several people share an address, and an
	// attacker must not be able to lock an account for everybody.
	s.ipLock.SetLimits(5*st.MaxFailures, base)
	s.userLock.SetLimits(6*st.MaxFailures, base)
	s.sec.Store(st)
}

// loadSecurity picks up the stored settings when they changed (also from the command line).
func (s *Server) loadSecurity(ctx context.Context) {
	if s.DB == nil {
		return
	}
	s.secMu.Lock()
	defer s.secMu.Unlock()
	s.reloadSecurityLocked(ctx)
}

func (s *Server) reloadSecurityLocked(ctx context.Context) {
	get := func(key string) (string, bool) {
		var v string
		err := s.DB.R.QueryRowContext(ctx, `SELECT value FROM kv WHERE key=?`, key).Scan(&v)
		return v, err == nil || err == sql.ErrNoRows
	}
	rawSec, ok1 := get(KVSecurity)
	rawNotify, ok2 := get(kvNotify)
	cur := s.sec.Load()
	if !ok1 || !ok2 {
		return // keep what is in effect while the database cannot be read
	}
	if rawSec != cur.rawSec {
		st := &securityState{securitySettings: defaultSecurity(), rawSec: rawSec, rawNotify: cur.rawNotify}
		if rawSec != "" {
			if err := json.Unmarshal([]byte(rawSec), &st.securitySettings); err != nil {
				s.Log.Error("security settings unreadable, using the defaults", "err", err)
				st.securitySettings = defaultSecurity()
			}
		}
		for _, e := range st.BlockedIPs {
			if n := auth.ParseNet(e); n != nil {
				st.nets = append(st.nets, n)
			}
		}
		s.applySecurity(st)
		cur = st
	}
	if rawNotify != cur.rawNotify {
		c := notify.Config{Lang: "bg", Events: notify.DefaultEvents()}
		if rawNotify != "" {
			enc, err := base64.StdEncoding.DecodeString(rawNotify)
			var plain []byte
			if err == nil {
				plain, err = auth.Decrypt(s.Cfg.SecretKey, enc)
			}
			if err == nil {
				err = json.Unmarshal(plain, &c)
			}
			if err != nil {
				s.Log.Error("notification settings unreadable (was the server key changed?), notifications are off", "err", err)
				c = notify.Config{Lang: "bg", Events: notify.DefaultEvents()}
			}
		}
		s.notify.SetConfig(c)
		st := *cur
		st.rawNotify = rawNotify
		s.sec.Store(&st)
	}
}

func (s *Server) kvPut(ctx context.Context, key, val string) error {
	_, err := s.DB.W.ExecContext(ctx, `INSERT OR REPLACE INTO kv(key,value) VALUES(?,?)`, key, val)
	return err
}

func (st *securityState) blocked(ip string) bool {
	if len(st.nets) == 0 {
		return false
	}
	p := net.ParseIP(ip)
	if p == nil {
		return false
	}
	for _, n := range st.nets {
		if n.Contains(p) {
			return true
		}
	}
	return false
}

// blockIPs refuses everything from blocked addresses except the container health check.
func (s *Server) blockIPs(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if st := s.sec.Load(); len(st.nets) > 0 && r.URL.Path != "/api/v1/meta/health" && st.blocked(s.clientIP(r)) {
			s.writeErr(w, r, &apiError{Status: 403, Code: "ip_blocked", Msg: "this address is blocked"})
			return
		}
		next.ServeHTTP(w, r)
	})
}

func normalizeNets(in []string) ([]string, error) {
	if len(in) > maxBlockedIPs {
		return nil, errBad("at most " + strconv.Itoa(maxBlockedIPs) + " addresses")
	}
	out, err := auth.NormalizeNets(in)
	var bad *auth.BadNetError
	if errors.As(err, &bad) {
		return nil, &apiError{Status: 400, Code: "bad_ip", Msg: err.Error(), Extra: map[string]any{"value": bad.Value}}
	}
	return out, err
}

// ---- addresses an account may be used from ----

func errIPNotAllowed() error {
	return &apiError{Status: 403, Code: "ip_not_allowed", Msg: "this account cannot be used from this address"}
}

// loginIPDenied refuses a sign-in with the right password from an address the account is not
// allowed at. The answer is the one for a wrong password, so that the attempt does not confirm
// the password; the audit log and the notification say what really happened.
func (s *Server) loginIPDenied(u *auth.User, ip, device string) bool {
	if u.IPAllowed(ip) {
		return false
	}
	s.Audit.Log(u.ID, u.Username, ip, "login_ip_denied", "", "")
	s.notify.Send(notify.Event{Group: notify.GroupFailures, Action: "login_ip_denied", User: u.Username, IP: ip, Device: device})
	return true
}

// sessionIPDenied checks an open session. The session stays valid: a phone or laptop works again
// as soon as it is back at an allowed address. Uses of browser sessions are recorded once.
func (s *Server) sessionIPDenied(u *auth.User, sess *auth.Session, ip string) bool {
	if u.IPAllowed(ip) {
		return false
	}
	if sess.Client != "mobile" && s.firstSight("denied|"+sess.ID+"|"+ipKey(ip)) {
		s.Audit.Log(u.ID, u.Username, ip, "session_ip_denied", "", sess.DeviceName)
		s.notify.Send(notify.Event{Group: notify.GroupSessionIP, Action: "session_ip_denied", User: u.Username, IP: ip, Device: notify.Device(sess.DeviceName, sess.UserAgent)})
	}
	return true
}

// firstSight remembers a key and reports whether it is new.
func (s *Server) firstSight(k string) bool {
	s.ipMu.Lock()
	defer s.ipMu.Unlock()
	if s.ipSeen[k] {
		return false
	}
	if len(s.ipSeen) > 10000 {
		s.ipSeen = map[string]bool{}
	}
	s.ipSeen[k] = true
	return true
}

// allowedIPsGet and allowedIPsPut are the caller's own restriction. Changing it needs the
// password, and a list without the current address is refused.
func (s *Server) allowedIPsGet(w http.ResponseWriter, r *http.Request) error {
	rq := getReq(r)
	list := rq.User.AllowedIPs
	if list == nil {
		list = []string{}
	}
	writeJSON(w, 200, map[string]any{"allowedIps": list, "yourIp": rq.IP})
	return nil
}

func (s *Server) allowedIPsPut(w http.ResponseWriter, r *http.Request) error {
	var in struct {
		Password   string   `json:"password"`
		AllowedIPs []string `json:"allowedIps"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	rq := getReq(r)
	list, err := normalizeNets(in.AllowedIPs)
	if err != nil {
		return err
	}
	if len(list) > 0 && !auth.NetsContain(list, rq.IP) {
		return &apiError{Status: 409, Code: "own_ip_missing", Msg: "the list must contain the address you are using now"}
	}
	if err := s.checkPassword(r, rq.User, in.Password); err != nil {
		return err
	}
	if err := s.saveAllowedIPs(r, rq.User, list); err != nil {
		return err
	}
	writeJSON(w, 200, map[string]any{"allowedIps": list, "yourIp": rq.IP})
	return nil
}

func (s *Server) saveAllowedIPs(r *http.Request, u *auth.User, list []string) error {
	if err := s.Auth.SetAllowedIPs(r.Context(), u.ID, list); err != nil {
		return err
	}
	rq := getReq(r)
	s.Audit.Log(rq.User.ID, rq.actor(), rq.IP, "allowed_ips_changed", u.Username, strings.Join(list, ", "))
	s.Hub.CloseUser(u.ID) // open event streams reconnect and are checked again
	return nil
}

// ---- captcha ----

// checkCaptcha asks for a proof of work (428 with a fresh challenge) when the settings demand one
// for this attempt. It depends only on what was tried before, not on whether the account exists.
func (s *Server) checkCaptcha(ip, ukey string, known bool, a *auth.PowAnswer) error {
	switch s.sec.Load().Captcha {
	case captchaAlways:
	case captchaAuto:
		if s.pairLock.Failures(pairKey(ip, ukey)) < captchaAfter && s.ipLock.Failures(ipKey(ip)) < 2*captchaAfter &&
			(known || s.userLock.Failures(ukey) < 3*captchaAfter) {
			return nil
		}
	default:
		return nil
	}
	if s.lockCheckKnown(ip, ukey, known) != nil {
		return nil // locked anyway; the caller answers 429
	}
	subject := ipKey(ip) + "|" + ukey
	if s.pow.Verify(a, subject) {
		return nil
	}
	return &apiError{Status: 428, Code: "captcha_required", Msg: "solve the challenge and repeat the request with it",
		Extra: map[string]any{"captcha": s.pow.Issue(subject)}}
}

// ---- events ----

var auditGroups = map[string]string{
	"password_changed": notify.GroupAccount, "totp_disabled": notify.GroupAccount, "passkey_added": notify.GroupAccount, "passkey_removed": notify.GroupAccount, "recovery_code_used": notify.GroupAccount,
	"recovery_codes_regenerated": notify.GroupAccount, "admin_password_reset": notify.GroupAccount, "admin_totp_reset": notify.GroupAccount,
	"admin_user_create": notify.GroupAccount, "admin_user_delete": notify.GroupAccount, "admin_granted": notify.GroupAccount,
	"admin_revoked": notify.GroupAccount, "full_access_granted": notify.GroupAccount, "private_space_access": notify.GroupAccount, "login_as": notify.GroupAccount,
	"admin_security": notify.GroupAccount, "allowed_ips_changed": notify.GroupAccount, "link_create": notify.GroupLinks, "link_download": notify.GroupLinks,
}

// onAudit turns audit entries into notifications. Sign-ins are reported by finishLogin, which
// knows the device. File names, folder names and link ids are never passed on.
func (s *Server) onAudit(_ int64, username, ip, action, target string) {
	switch action {
	case "login_failed", "login_blocked", "totp_failed", "reauth_failed", "link_unlock_failed", "vault_unlock_failed":
		if !s.notify.Wants(notify.GroupFailures) {
			return
		}
		if username != "" {
			if _, err := s.Auth.GetUserByName(context.Background(), username); err != nil {
				username = "" // not an account, possibly a password typed into the wrong field
			}
		}
		s.notify.Failure(username, ip, action == "login_blocked")
		return
	}
	g := auditGroups[action]
	if g == "" {
		return
	}
	if g == notify.GroupLinks || action == "admin_security" {
		target = ""
	}
	s.notify.Send(notify.Event{Group: g, Action: action, User: username, Target: target, IP: ip})
}

func (s *Server) notifyLogin(u *auth.User, ip, device string, fresh bool) {
	ev := notify.Event{Group: notify.GroupLogin, Action: "login", User: u.Username, IP: ip, Device: device}
	if fresh && s.notify.Wants(notify.GroupNewLogin) {
		ev.Group, ev.Action = notify.GroupNewLogin, notify.ActionNewLogin
	}
	s.notify.Send(ev)
}

// ipKnown reports whether the user signed in from (or was already noticed at) this address before.
func (s *Server) ipKnown(ctx context.Context, userID int64, ip string) bool {
	rows, err := s.DB.R.QueryContext(ctx, `SELECT DISTINCT ip FROM audit WHERE user_id=? AND action IN ('login','session_new_ip')`, userID)
	if err != nil {
		return true
	}
	defer rows.Close()
	want := ipKey(ip)
	for rows.Next() {
		var v string
		if rows.Scan(&v) == nil && ipKey(v) == want {
			return true
		}
	}
	return false
}

// noteSessionIP records when a web session is used from an address its user was never seen at,
// which may be a stolen cookie. Phones change their address all day and are not looked at.
func (s *Server) noteSessionIP(ctx context.Context, u *auth.User, sess *auth.Session, ip string) {
	if sess.Client == "mobile" || ipKey(ip) == ipKey(sess.IP) {
		return
	}
	if !s.firstSight(sess.ID+"|"+ipKey(ip)) || s.ipKnown(ctx, u.ID, ip) {
		return
	}
	s.Audit.Log(u.ID, u.Username, ip, "session_new_ip", "", sess.DeviceName)
	s.notify.Send(notify.Event{Group: notify.GroupSessionIP, Action: "session_new_ip", User: u.Username, IP: ip, Device: notify.Device(sess.DeviceName, sess.UserAgent)})
}

// ---- admin API ----

type lockJSON struct {
	ID       string `json:"id"`
	IP       string `json:"ip,omitempty"`
	Username string `json:"username,omitempty"`
	Until    string `json:"until"`
}

func (s *Server) activeLocks() []lockJSON {
	out := []lockJSON{}
	for _, l := range s.pairLock.Active() {
		ip, name, _ := strings.Cut(strings.TrimPrefix(l.Key, "p:"), "|u:")
		out = append(out, lockJSON{l.Key, ip, name, rfc3339(l.Until)})
	}
	for _, l := range s.ipLock.Active() {
		out = append(out, lockJSON{ID: l.Key, IP: l.Key, Until: rfc3339(l.Until)})
	}
	for _, l := range s.userLock.Active() {
		out = append(out, lockJSON{ID: l.Key, Username: strings.TrimPrefix(l.Key, "u:"), Until: rfc3339(l.Until)})
	}
	sort.Slice(out, func(i, j int) bool {
		return out[i].Until > out[j].Until || (out[i].Until == out[j].Until && out[i].ID < out[j].ID)
	})
	if len(out) > 200 {
		out = out[:200]
	}
	return out
}

// channelJSON hides the secrets of a channel and only says which of them are stored.
type channelJSON struct {
	notify.Channel
	Secrets     []string `json:"secrets"`
	LastSentAt  *string  `json:"lastSentAt"`
	LastError   string   `json:"lastError,omitempty"`
	LastErrorAt *string  `json:"lastErrorAt"`
}

func (s *Server) notifyOut() map[string]any {
	c := s.notify.Config()
	list := []channelJSON{}
	for _, ch := range c.Channels {
		j := channelJSON{Channel: ch, Secrets: []string{}}
		for _, f := range []struct {
			name string
			v    *string
		}{{"token", &j.Token}, {"password", &j.Password}, {"header", &j.Header}} {
			if *f.v != "" {
				j.Secrets = append(j.Secrets, f.name)
				*f.v = ""
			}
		}
		st := s.notify.ChannelStatus(ch.ID)
		if !st.LastSentAt.IsZero() {
			v := rfc3339(st.LastSentAt)
			j.LastSentAt = &v
		}
		if st.LastError != "" {
			v := rfc3339(st.ErrorAt)
			j.LastError, j.LastErrorAt = st.LastError, &v
		}
		list = append(list, j)
	}
	ev := notify.DefaultEvents()
	for k := range ev {
		if v, ok := c.Events[k]; ok {
			ev[k] = v
		}
	}
	return map[string]any{"enabled": c.Enabled, "lang": c.Lang, "events": ev, "channels": list}
}

func (s *Server) adminSecurityGet(w http.ResponseWriter, r *http.Request) error {
	st := s.sec.Load()
	writeJSON(w, 200, map[string]any{"maxFailures": st.MaxFailures, "lockMinutes": st.LockMinutes, "captcha": st.Captcha, "blockedIps": st.BlockedIPs,
		"locks": s.activeLocks(), "yourIp": s.clientIP(r), "notifications": s.notifyOut()})
	return nil
}

func (s *Server) adminSecurityPatch(w http.ResponseWriter, r *http.Request) error {
	m, err := decodeRaw(w, r)
	if err != nil {
		return err
	}
	rq := getReq(r)
	s.secMu.Lock()
	defer s.secMu.Unlock()
	n := s.sec.Load().securitySettings
	var changed []string
	num := func(key string, dst *int, lo, hi int) error {
		v, ok := m[key]
		if !ok {
			return nil
		}
		var x int
		if jsonUnmarshal(v, &x) != nil || x < lo || x > hi {
			return errBad(key + " must be a number from " + strconv.Itoa(lo) + " to " + strconv.Itoa(hi))
		}
		if x != *dst {
			*dst = x
			changed = append(changed, key+"="+strconv.Itoa(x))
		}
		return nil
	}
	if err := num("maxFailures", &n.MaxFailures, 3, 20); err != nil {
		return err
	}
	if err := num("lockMinutes", &n.LockMinutes, 1, 1440); err != nil {
		return err
	}
	if v, ok := m["captcha"]; ok {
		var c string
		if jsonUnmarshal(v, &c) != nil || (c != captchaOff && c != captchaAuto && c != captchaAlways) {
			return errBad("captcha must be off, auto or always")
		}
		if c != n.Captcha {
			n.Captcha = c
			changed = append(changed, "captcha="+c)
		}
	}
	ipsChanged := false
	if v, ok := m["blockedIps"]; ok {
		var in []string
		if jsonUnmarshal(v, &in) != nil || len(in) > maxBlockedIPs {
			return errBad("blockedIps must be a list of at most " + strconv.Itoa(maxBlockedIPs) + " addresses")
		}
		for _, e := range in {
			if auth.NetsContain([]string{e}, rq.IP) {
				return &apiError{Status: 409, Code: "own_ip", Msg: "this would block your own address", Extra: map[string]any{"value": e}}
			}
		}
		out, err := normalizeNets(in)
		if err != nil {
			return err
		}
		if strings.Join(out, ",") != strings.Join(n.BlockedIPs, ",") {
			n.BlockedIPs, ipsChanged = out, true
			changed = append(changed, "blockedIps="+strconv.Itoa(len(out)))
		}
	}
	if len(changed) > 0 {
		b, _ := json.Marshal(n)
		if err := s.kvPut(r.Context(), KVSecurity, string(b)); err != nil {
			return err
		}
		s.Audit.Log(rq.User.ID, rq.actor(), rq.IP, "admin_security", "", strings.Join(changed, ", "))
		s.reloadSecurityLocked(r.Context())
		if ipsChanged {
			s.Hub.CloseIPs(s.sec.Load().blocked)
		}
	}
	return s.adminSecurityGet(w, r)
}

// adminSecurityUnlock ends one lock of the list right away.
func (s *Server) adminSecurityUnlock(w http.ResponseWriter, r *http.Request) error {
	var in struct {
		ID string `json:"id"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	if in.ID == "" {
		return errBad("id is required")
	}
	s.pairLock.Reset(in.ID)
	s.ipLock.Reset(in.ID)
	s.userLock.Reset(in.ID)
	rq := getReq(r)
	s.Audit.Log(rq.User.ID, rq.actor(), rq.IP, "admin_unlock", strings.TrimPrefix(strings.TrimPrefix(in.ID, "p:"), "u:"), "")
	return s.adminSecurityGet(w, r)
}

// adminNotifyPut replaces the notification settings. Secrets are write-only: a missing one keeps
// the stored value as long as it would still go to the same server, "" removes it.
func (s *Server) adminNotifyPut(w http.ResponseWriter, r *http.Request) error {
	var in struct {
		Enabled  bool            `json:"enabled"`
		Lang     string          `json:"lang"`
		Events   map[string]bool `json:"events"`
		Channels []struct {
			notify.Channel
			Token    *string `json:"token"`
			Password *string `json:"password"`
			Header   *string `json:"header"`
		} `json:"channels"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	if len(in.Channels) > notify.MaxChannels {
		return errBad("at most " + strconv.Itoa(notify.MaxChannels) + " channels")
	}
	rq := getReq(r)
	s.secMu.Lock()
	defer s.secMu.Unlock()
	old := map[string]notify.Channel{}
	for _, c := range s.notify.Config().Channels {
		old[c.ID] = c
	}
	c := notify.Config{Enabled: in.Enabled, Lang: "bg", Events: notify.DefaultEvents()}
	if in.Lang == "en" {
		c.Lang = "en"
	}
	for k := range c.Events {
		if v, ok := in.Events[k]; ok {
			c.Events[k] = v
		}
	}
	used := map[string]bool{}
	for i, x := range in.Channels {
		ch := x.Channel
		prev, had := old[ch.ID]
		had = had && !used[ch.ID]
		if !had {
			ch.ID, prev = auth.RandomHex(6), notify.Channel{}
		}
		used[ch.ID] = true
		same := had && prev.Destination() == ch.Destination()
		for _, f := range []struct {
			name string
			in   *string
			prev string
			dst  *string
		}{{"token", x.Token, prev.Token, &ch.Token}, {"password", x.Password, prev.Password, &ch.Password}, {"header", x.Header, prev.Header, &ch.Header}} {
			switch {
			case f.in != nil:
				*f.dst = *f.in
			case f.prev == "":
			case same:
				*f.dst = f.prev
			default:
				return &apiError{Status: 400, Code: "secret_required", Msg: "the server changed, enter the " + f.name + " again", Extra: map[string]any{"channel": i, "field": f.name}}
			}
		}
		n, err := notify.Normalize(ch)
		if err != nil {
			return &apiError{Status: 400, Code: "bad_channel", Msg: err.Error(), Extra: map[string]any{"channel": i}}
		}
		c.Channels = append(c.Channels, n)
	}
	b, _ := json.Marshal(c)
	enc, err := auth.Encrypt(s.Cfg.SecretKey, b)
	if err != nil {
		return err
	}
	if err := s.kvPut(r.Context(), kvNotify, base64.StdEncoding.EncodeToString(enc)); err != nil {
		return err
	}
	// Logged before the new settings apply, so that switching notifications off is still announced
	// through the channels that were in use.
	kinds := make([]string, len(c.Channels))
	for i, ch := range c.Channels {
		kinds[i] = ch.Kind
	}
	s.Audit.Log(rq.User.ID, rq.actor(), rq.IP, "admin_security", "", "notifications="+strconv.FormatBool(c.Enabled)+" "+strings.Join(kinds, ","))
	s.reloadSecurityLocked(r.Context())
	return s.adminSecurityGet(w, r)
}

func (s *Server) adminNotifyTest(w http.ResponseWriter, r *http.Request) error {
	c := s.notify.Config()
	for _, ch := range c.Channels {
		if ch.ID == chi.URLParam(r, "id") {
			res := map[string]any{"ok": true}
			if err := s.notify.Test(r.Context(), c.Lang, ch); err != nil {
				res = map[string]any{"ok": false, "error": err.Error()}
			}
			writeJSON(w, 200, res)
			return nil
		}
	}
	return errNotFound()
}
