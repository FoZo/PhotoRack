package api

import (
	"net/http"
	"strings"

	"photorack/internal/auth"
)

// An administrator with full access can sign in as another user, to see the site as that user
// does and to work in their place. This makes a second session that belongs to the user and hangs
// on the administrator's own one: it ends with it, after 8 hours, or when either of them no longer
// qualifies (auth.CanActAs). The administrator's own cookie waits beside it for the way back.
// Everything done meanwhile is in the audit log under both names (Req.actor).

func (s *Server) ownCookieName() string { return s.Cfg.SessionCookieName() + "_own" }

func (s *Server) setOwnCookie(w http.ResponseWriter, token string, maxAge int) {
	http.SetCookie(w, &http.Cookie{Name: s.ownCookieName(), Value: token, Path: "/", HttpOnly: true,
		Secure: s.Cfg.SecureCookies(), SameSite: http.SameSiteStrictMode, MaxAge: maxAge})
}

// ownSession is the administrator's own session waiting beside the current one.
func (s *Server) ownSession(r *http.Request) (*auth.Session, *auth.User, error) {
	c, err := r.Cookie(s.ownCookieName())
	if err != nil {
		return nil, nil, err
	}
	return s.Auth.Lookup(r.Context(), c.Value)
}

// actingAllowed refuses what an administrator signed in as a user must not touch: the user's
// password, second factor, passkeys, sessions and addresses, and the locked folders.
func actingAllowed(r *http.Request) error {
	p := strings.TrimPrefix(r.URL.Path, "/api/v1")
	switch {
	case p == "/auth/me" || p == "/auth/logout":
		return nil
	case strings.HasPrefix(p, "/auth/"),
		(p == "/vaults" || strings.HasPrefix(p, "/vaults/")) && r.Method != http.MethodGet && r.Method != http.MethodHead:
		return &apiError{Status: 403, Code: "not_while_acting", Msg: "not available while signed in as another user"}
	}
	return nil
}

// needsPasskey protects a full-access account that is secured by a passkey only: somebody with
// just its password could otherwise add a second factor of their own and so get full access.
func needsPasskey(u *auth.User) error {
	if u.FullAccess && u.HasPasskey && !u.HasMFA() && !u.ByPasskey {
		return &apiError{Status: 403, Code: "passkey_needed", Msg: "sign in with a passkey first"}
	}
	return nil
}

// loginAs implements POST /admin/users/{id}/login-as.
func (s *Server) loginAs(w http.ResponseWriter, r *http.Request) error {
	rq := getReq(r)
	if !rq.User.FullAccessActive() {
		return errForbidden("full access required")
	}
	if rq.Bearer { // it works with cookies
		return errBad("only in a browser")
	}
	u, err := s.targetUser(r)
	if err != nil {
		return err
	}
	if !auth.CanActAs(rq.User, u) {
		return errForbidden("not possible for administrators, full-access and disabled accounts")
	}
	own, err := r.Cookie(s.Cfg.SessionCookieName())
	if err != nil {
		return errUnauthorized()
	}
	token, _, err := s.Auth.CreateSession(r.Context(), u.ID, "web", "admin: "+rq.User.Username, rq.IP, r.UserAgent(), auth.SessionOptions{Parent: rq.Session.ID})
	if err != nil {
		return err
	}
	s.Audit.Log(rq.User.ID, rq.actor(), rq.IP, "login_as", u.Username, "")
	const day = 24 * 60 * 60
	s.setOwnCookie(w, own.Value, 90*day)
	s.setSessionCookie(w, token, day)
	w.WriteHeader(204)
	return nil
}

// loginAsEnd implements POST /auth/login-as/end: back to the administrator's own session. It also
// works after the session as the user has ended by itself.
func (s *Server) loginAsEnd(w http.ResponseWriter, r *http.Request) error {
	if c, err := r.Cookie(s.Cfg.SessionCookieName()); err == nil {
		if sess, u, err := s.Auth.Lookup(r.Context(), c.Value); err == nil {
			if sess.By == nil {
				return errConflict("not signed in as another user")
			}
			s.Auth.RevokeSession(r.Context(), u.ID, sess.ID)
			s.Audit.Log(sess.By.ID, sess.By.Username, s.clientIP(r), "login_as_end", u.Username, "")
		}
	}
	own, err := r.Cookie(s.ownCookieName())
	if err != nil {
		return errUnauthorized()
	}
	s.setOwnCookie(w, "", -1)
	if _, _, err := s.Auth.Lookup(r.Context(), own.Value); err != nil {
		s.setSessionCookie(w, "", -1)
		return errUnauthorized()
	}
	s.setSessionCookie(w, own.Value, 90*24*60*60)
	w.WriteHeader(204)
	return nil
}
