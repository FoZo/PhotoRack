package api

import (
	"encoding/json"
	"errors"
	"net"
	"net/http"
	"net/url"
	"strconv"
	"sync"
	"time"

	"github.com/go-chi/chi/v5"
	"github.com/go-webauthn/webauthn/protocol"
	"github.com/go-webauthn/webauthn/webauthn"

	"photorack/internal/auth"
	"photorack/internal/notify"
)

// Passkeys: a sign-in with the device's screen lock (fingerprint, face, PIN) that replaces the
// password and the second step. Browsers offer them only on a secure page, so they are on when
// PHOTORACK_BASE_URL is https (or localhost); the passkey belongs to that address's host name.

// passkeyCeremonyTTL is how long a started registration or sign-in may take.
const passkeyCeremonyTTL = 5 * time.Minute

type passkeyCeremony struct {
	session webauthn.SessionData
	userID  int64 // registration only
	expires time.Time
}

// passkeyState holds the WebAuthn settings and the ceremonies in progress.
type passkeyState struct {
	once sync.Once
	wa   *webauthn.WebAuthn // nil = passkeys off
	mu   sync.Mutex
	open map[string]*passkeyCeremony // by token (sign-in) or "reg:<user id>"
}

// webAuthn returns the WebAuthn settings, or nil when passkeys cannot work on this server.
func (s *Server) webAuthn() *webauthn.WebAuthn {
	s.passkeys.once.Do(func() {
		s.passkeys.open = map[string]*passkeyCeremony{}
		u, err := url.Parse(s.Cfg.BaseURL)
		if err != nil {
			return
		}
		host := u.Hostname()
		local := host == "localhost"
		if u.Scheme != "https" && !local {
			return
		}
		if net.ParseIP(host) != nil { // passkeys need a host name
			return
		}
		wa, err := webauthn.New(&webauthn.Config{
			RPID:          host,
			RPDisplayName: "PhotoRack",
			RPOrigins:     []string{s.Cfg.BaseOrigin},
			Timeouts: webauthn.TimeoutsConfig{
				Login:        webauthn.TimeoutConfig{Enforce: true, Timeout: passkeyCeremonyTTL},
				Registration: webauthn.TimeoutConfig{Enforce: true, Timeout: passkeyCeremonyTTL},
			},
		})
		if err != nil {
			s.Log.Warn("passkeys are off", "err", err)
			return
		}
		s.passkeys.wa = wa
	})
	return s.passkeys.wa
}

// passkeyHost is the host name passkeys belong to, "" when they are off (features.passkeys).
func (s *Server) passkeyHost() string {
	if wa := s.webAuthn(); wa != nil {
		return wa.Config.RPID
	}
	return ""
}

// passkeyInfo is what the clients need to know: whether passkeys work and for which host name.
func (s *Server) passkeyInfo() map[string]any {
	wa := s.webAuthn()
	if wa == nil {
		return map[string]any{"available": false}
	}
	return map[string]any{"available": true, "rpId": wa.Config.RPID, "origin": s.Cfg.BaseOrigin}
}

func (s *Server) putCeremony(key string, c *passkeyCeremony) bool {
	s.passkeys.mu.Lock()
	defer s.passkeys.mu.Unlock()
	now := time.Now()
	for k, v := range s.passkeys.open {
		if now.After(v.expires) {
			delete(s.passkeys.open, k)
		}
	}
	if len(s.passkeys.open) > 10000 {
		return false
	}
	s.passkeys.open[key] = c
	return true
}

func (s *Server) takeCeremony(key string) (*passkeyCeremony, bool) {
	s.passkeys.mu.Lock()
	defer s.passkeys.mu.Unlock()
	c, ok := s.passkeys.open[key]
	delete(s.passkeys.open, key)
	if !ok || time.Now().After(c.expires) {
		return nil, false
	}
	return c, true
}

func errNoPasskeys() error {
	return &apiError{Status: 409, Code: "passkeys_unavailable", Msg: "passkeys need the server's address in PHOTORACK_BASE_URL to be https"}
}

type passkeyJSON struct {
	ID         int64   `json:"id"`
	Name       string  `json:"name"`
	CreatedAt  string  `json:"createdAt"`
	LastUsedAt *string `json:"lastUsedAt"`
	Synced     bool    `json:"synced"` // kept in a password manager or the phone's account
}

func passkeyOut(p *auth.Passkey) passkeyJSON {
	out := passkeyJSON{ID: p.ID, Name: p.Name, CreatedAt: rfc3339(p.CreatedAt), Synced: p.Cred.Flags.BackupEligible}
	if p.LastUsedAt != nil {
		t := rfc3339(*p.LastUsedAt)
		out.LastUsedAt = &t
	}
	return out
}

// passkeysList lists the caller's passkeys.
func (s *Server) passkeysList(w http.ResponseWriter, r *http.Request) error {
	rq := getReq(r)
	keys, err := s.Auth.ListPasskeys(r.Context(), rq.User.ID)
	if err != nil {
		return err
	}
	out := make([]passkeyJSON, 0, len(keys))
	for _, k := range keys {
		out = append(out, passkeyOut(k))
	}
	writeJSON(w, 200, map[string]any{"passkeys": out, "info": s.passkeyInfo()})
	return nil
}

// passkeyRegisterBegin starts adding a passkey. A passkey signs in without the password and the
// second step, so adding one needs both (a stolen session alone must not be enough).
func (s *Server) passkeyRegisterBegin(w http.ResponseWriter, r *http.Request) error {
	wa := s.webAuthn()
	if wa == nil {
		return errNoPasskeys()
	}
	var in struct{ Password, Code string }
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	rq := getReq(r)
	if err := s.checkPassword(r, rq.User, in.Password); err != nil {
		return err
	}
	if rq.User.HasMFA() && !s.Auth.VerifySecondFactor(r.Context(), rq.User, in.Code) {
		s.authFail(rq.IP, "u:"+rq.User.Username)
		return &apiError{Status: 403, Code: "forbidden", Msg: "invalid code"}
	}
	if err := needsPasskey(rq.User); err != nil {
		return err
	}
	pu, err := s.Auth.PasskeyUserOf(r.Context(), rq.User)
	if err != nil {
		return err
	}
	if len(pu.Keys) >= auth.MaxPasskeys {
		return errConflict("too many passkeys")
	}
	exclude := make([]protocol.CredentialDescriptor, len(pu.Keys))
	for i, k := range pu.Keys {
		exclude[i] = k.Cred.Descriptor()
	}
	creation, session, err := wa.BeginRegistration(pu,
		webauthn.WithAuthenticatorSelection(protocol.AuthenticatorSelection{
			ResidentKey:      protocol.ResidentKeyRequirementRequired,
			UserVerification: protocol.VerificationRequired,
		}),
		webauthn.WithExclusions(exclude),
		webauthn.WithConveyancePreference(protocol.PreferNoAttestation))
	if err != nil {
		return err
	}
	if !s.putCeremony("reg:"+strconv.FormatInt(rq.User.ID, 10), &passkeyCeremony{session: *session, userID: rq.User.ID, expires: time.Now().Add(passkeyCeremonyTTL)}) {
		return errTooMany(time.Minute)
	}
	writeJSON(w, 200, creation)
	return nil
}

// passkeyRegisterFinish stores the passkey the device made.
func (s *Server) passkeyRegisterFinish(w http.ResponseWriter, r *http.Request) error {
	wa := s.webAuthn()
	if wa == nil {
		return errNoPasskeys()
	}
	var in struct {
		Name       string          `json:"name"`
		Credential json.RawMessage `json:"credential"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	rq := getReq(r)
	c, ok := s.takeCeremony("reg:" + strconv.FormatInt(rq.User.ID, 10))
	if !ok {
		return errBad("the passkey setup has expired: start again")
	}
	parsed, err := protocol.ParseCredentialCreationResponseBytes(in.Credential)
	if err != nil {
		return errBad("invalid passkey response")
	}
	pu, err := s.Auth.PasskeyUserOf(r.Context(), rq.User)
	if err != nil {
		return err
	}
	cred, err := wa.CreateCredential(pu, c.session, parsed)
	if err != nil {
		s.Log.Info("passkey registration refused", "user", rq.User.Username, "err", err)
		return errBad("the passkey could not be verified")
	}
	name := in.Name
	if auth.CleanPasskeyName(name) == "" {
		name = notify.Device("", r.UserAgent())
	}
	p, err := s.Auth.AddPasskey(r.Context(), rq.User.ID, name, cred)
	if errors.Is(err, auth.ErrTooManyPasskeys) {
		return errConflict("too many passkeys")
	}
	if err != nil {
		return errConflict("this passkey is already registered")
	}
	s.Audit.Log(rq.User.ID, rq.actor(), rq.IP, "passkey_added", p.Name, "")
	writeJSON(w, 200, passkeyOut(p))
	return nil
}

// passkeyRename changes the name of one of the caller's passkeys.
func (s *Server) passkeyRename(w http.ResponseWriter, r *http.Request) error {
	var in struct{ Name string }
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	if auth.CleanPasskeyName(in.Name) == "" {
		return errBad("the name is empty")
	}
	id, _ := strconv.ParseInt(chi.URLParam(r, "id"), 10, 64)
	ok, err := s.Auth.RenamePasskey(r.Context(), getReq(r).User.ID, id, in.Name)
	if err != nil {
		return err
	}
	if !ok {
		return errNotFound()
	}
	w.WriteHeader(204)
	return nil
}

// passkeyDelete removes one of the caller's passkeys.
func (s *Server) passkeyDelete(w http.ResponseWriter, r *http.Request) error {
	rq := getReq(r)
	if err := needsPasskey(rq.User); err != nil {
		return err
	}
	id, _ := strconv.ParseInt(chi.URLParam(r, "id"), 10, 64)
	ok, err := s.Auth.DeletePasskey(r.Context(), rq.User.ID, id)
	if err != nil {
		return err
	}
	if !ok {
		return errNotFound()
	}
	s.Audit.Log(rq.User.ID, rq.actor(), rq.IP, "passkey_removed", "", "")
	w.WriteHeader(204)
	return nil
}

// passkeyLoginBegin starts a sign-in with a passkey: no user name, the device offers its passkeys
// for this server.
func (s *Server) passkeyLoginBegin(w http.ResponseWriter, r *http.Request) error {
	wa := s.webAuthn()
	if wa == nil {
		return errNoPasskeys()
	}
	ip := s.clientIP(r)
	if ok, d := s.loginRL.Allow(ipKey(ip)); !ok {
		return errTooMany(d)
	}
	assertion, session, err := wa.BeginDiscoverableLogin(webauthn.WithUserVerification(protocol.VerificationRequired))
	if err != nil {
		return err
	}
	tok := auth.RandomToken(24)
	if !s.putCeremony("login:"+auth.HashToken(tok), &passkeyCeremony{session: *session, expires: time.Now().Add(passkeyCeremonyTTL)}) {
		return errTooMany(time.Minute)
	}
	writeJSON(w, 200, map[string]any{"token": tok, "options": assertion})
	return nil
}

// passkeyLoginFinish checks the device's answer and signs in.
func (s *Server) passkeyLoginFinish(w http.ResponseWriter, r *http.Request) error {
	wa := s.webAuthn()
	if wa == nil {
		return errNoPasskeys()
	}
	var in struct {
		Token       string          `json:"token"`
		Credential  json.RawMessage `json:"credential"`
		Client      string          `json:"client"`
		DeviceName  string          `json:"deviceName"`
		KnownDevice string          `json:"knownDevice"`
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
	refused := &apiError{Status: 401, Code: "unauthorized", Msg: "the passkey was not accepted"}
	c, ok := s.takeCeremony("login:" + auth.HashToken(in.Token))
	if !ok {
		return &apiError{Status: 401, Code: "unauthorized", Msg: "the sign-in has expired: start again"}
	}
	parsed, err := protocol.ParseCredentialRequestResponseBytes(in.Credential)
	if err != nil {
		s.ipLock.Fail(ipKey(ip))
		return refused
	}
	var key *auth.Passkey
	var user *auth.PasskeyUser
	handler := func(rawID, userHandle []byte) (webauthn.User, error) {
		k, err := s.Auth.PasskeyByCredential(r.Context(), rawID)
		if err != nil {
			return nil, err
		}
		u, err := s.Auth.GetUser(r.Context(), k.UserID)
		if err != nil {
			return nil, err
		}
		pu, err := s.Auth.PasskeyUserOf(r.Context(), u)
		if err != nil {
			return nil, err
		}
		if !auth.EqualStrings(string(pu.Handle), string(userHandle)) {
			return nil, errors.New("user handle mismatch")
		}
		key, user = k, pu
		return pu, nil
	}
	_, cred, err := wa.ValidatePasskeyLogin(handler, c.session, parsed)
	if err != nil || key == nil || user == nil {
		s.Log.Info("passkey sign-in refused", "ip", ip, "err", err)
		s.ipLock.Fail(ipKey(ip))
		s.Audit.Log(0, "", ip, "login_failed", "passkey", "")
		return refused
	}
	u := user.U
	if u.Disabled || s.loginIPDenied(u, ip, notify.Device(in.DeviceName, r.UserAgent())) {
		return refused
	}
	if err := s.Auth.UsedPasskey(r.Context(), key.ID, cred); err != nil {
		return err
	}
	known := s.isKnownDevice(r, u.Username, in.KnownDevice)
	return s.finishLogin(w, r, u, normClient(in.Client), in.DeviceName, known, true)
}
