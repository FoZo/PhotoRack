package api

import (
	"context"
	"errors"
	"fmt"
	"net/http"
	"time"

	"photorack/internal/auth"
	"photorack/internal/notify"
)

// Two-step verification by e-mail: at sign-in, after the password, a six-digit code goes to the
// account's address through the mail server of Administration > Notifications. An account uses
// either the authenticator app or e-mail; full access needs the app.

// mailCodeText is the subject and body of a code mail, in Bulgarian or English.
func mailCodeText(lang, purpose, code string) (subject, body string) {
	if lang == "bg" {
		if purpose == auth.PurposeSetup {
			return "PhotoRack: код за потвърждение " + code, fmt.Sprintf("Кодът за потвърждение на този адрес в PhotoRack е %s.\n\nВалиден е 10 минути. Ако не сте го поискали, не правете нищо.", code)
		}
		return "PhotoRack: код за вход " + code, fmt.Sprintf("Кодът ви за вход в PhotoRack е %s.\n\nВалиден е 10 минути. Ако не вие се опитвате да влезете, някой знае паролата ви: сменете я.", code)
	}
	if purpose == auth.PurposeSetup {
		return "PhotoRack: confirmation code " + code, fmt.Sprintf("Your code to confirm this address in PhotoRack is %s.\n\nIt is valid for 10 minutes. If you did not ask for it, do nothing.", code)
	}
	return "PhotoRack: sign-in code " + code, fmt.Sprintf("Your PhotoRack sign-in code is %s.\n\nIt is valid for 10 minutes. If it is not you signing in, someone knows your password: change it.", code)
}

// mailCodesAvailable reports whether a mail server is set up for the codes.
func (s *Server) mailCodesAvailable() bool {
	_, ok := s.notify.MailServer()
	return ok
}

// sendMailCode makes a code for u and mails it to addr.
func (s *Server) sendMailCode(u *auth.User, purpose, addr string) error {
	ch, ok := s.notify.MailServer()
	if !ok {
		return &apiError{Status: 409, Code: "mail_not_configured", Msg: "no mail server is set up (Administration, Notifications)"}
	}
	code, err := s.Auth.NewMailCode(u.ID, purpose, addr)
	if errors.Is(err, auth.ErrMailCodeWait) {
		return errTooMany(max(s.Auth.MailCodeWait(u.ID), time.Second))
	}
	if err != nil {
		return err
	}
	subject, body := mailCodeText(u.Settings.Language, purpose, code)
	ctx, cancel := context.WithTimeout(context.Background(), 20*time.Second)
	defer cancel()
	if err := notify.SendMailTo(ctx, ch, addr, subject, body); err != nil {
		s.Auth.DropMailCode(u.ID)
		s.Log.Warn("sign-in code mail failed", "user", u.Username, "err", err)
		return &apiError{Status: 502, Code: "mail_failed", Msg: "the code could not be sent by e-mail"}
	}
	return nil
}

// emailMFASetup checks the password and mails a code to the new address.
func (s *Server) emailMFASetup(w http.ResponseWriter, r *http.Request) error {
	var in struct{ Password, Email string }
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	rq := getReq(r)
	if err := s.checkPassword(r, rq.User, in.Password); err != nil {
		return err
	}
	if rq.User.HasMFA() {
		return errConflict("two-factor authentication is already enabled")
	}
	if err := needsPasskey(rq.User); err != nil {
		return err
	}
	addr := auth.NormalizeEmail(in.Email)
	if addr == "" {
		return errBad("invalid e-mail address")
	}
	if err := s.sendMailCode(rq.User, auth.PurposeSetup, addr); err != nil {
		return err
	}
	writeJSON(w, 200, map[string]any{"sentTo": addr})
	return nil
}

// emailMFAEnable turns e-mail verification on with the code that was mailed to the address.
func (s *Server) emailMFAEnable(w http.ResponseWriter, r *http.Request) error {
	var in struct{ Code string }
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	rq := getReq(r)
	ukey := "u:" + rq.User.Username
	if err := s.lockCheck(rq.IP, ukey); err != nil {
		return err
	}
	addr, ok := s.Auth.CheckMailCode(rq.User.ID, auth.PurposeSetup, in.Code)
	if !ok {
		s.authFail(rq.IP, ukey)
		return errBad("invalid code")
	}
	codes, err := s.Auth.EnableEmailMFA(r.Context(), rq.User.ID, addr)
	if errors.Is(err, auth.ErrMFAState) {
		return errConflict("two-factor authentication is already enabled")
	}
	if err != nil {
		return err
	}
	// Like the app: the other sessions were made without the second factor.
	s.Auth.RevokeOthers(r.Context(), rq.User.ID, rq.Session.ID)
	s.Audit.Log(rq.User.ID, rq.actor(), rq.IP, "email_mfa_enabled", "", "")
	writeJSON(w, 200, map[string]any{"recoveryCodes": codes})
	return nil
}

// emailMFASend mails a code to a signed-in user with e-mail verification, to confirm turning it
// off or new recovery codes.
func (s *Server) emailMFASend(w http.ResponseWriter, r *http.Request) error {
	rq := getReq(r)
	if rq.User.MFAEmail == "" {
		return errConflict("two-factor authentication by e-mail is not enabled")
	}
	if err := s.sendMailCode(rq.User, auth.PurposeSignIn, rq.User.MFAEmail); err != nil {
		return err
	}
	writeJSON(w, 200, map[string]any{"sentTo": auth.MaskEmail(rq.User.MFAEmail)})
	return nil
}

// loginEmailResend mails a new sign-in code during the second step.
func (s *Server) loginEmailResend(w http.ResponseWriter, r *http.Request) error {
	var in struct {
		MFAToken string `json:"mfaToken"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	ip := s.clientIP(r)
	if ok, d := s.loginRL.Allow(ipKey(ip)); !ok {
		return errTooMany(d)
	}
	res, ok := s.Auth.PeekMFA(in.MFAToken)
	if !ok {
		return &apiError{Status: 401, Code: "unauthorized", Msg: "the sign-in has expired"}
	}
	u, err := s.Auth.GetUser(r.Context(), res.UserID)
	if err != nil || u.Disabled || u.MFAEmail == "" {
		return &apiError{Status: 401, Code: "unauthorized", Msg: "the sign-in has expired"}
	}
	if err := s.sendMailCode(u, auth.PurposeSignIn, u.MFAEmail); err != nil {
		return err
	}
	writeJSON(w, 200, map[string]any{"sentTo": auth.MaskEmail(u.MFAEmail)})
	return nil
}

// mfaChallenge is the answer to a right password of an account with two-step verification.
// With e-mail the code is mailed now; mailError says why it was not.
func (s *Server) mfaChallenge(u *auth.User, tok string) map[string]any {
	out := map[string]any{"mfaRequired": true, "mfaToken": tok, "mfaMethod": "totp"}
	if u.MFAEmail == "" {
		return out
	}
	out["mfaMethod"] = "email"
	out["sentTo"] = auth.MaskEmail(u.MFAEmail)
	if err := s.sendMailCode(u, auth.PurposeSignIn, u.MFAEmail); err != nil {
		var ae *apiError
		if errors.As(err, &ae) {
			out["mailError"] = ae.Code
		} else {
			out["mailError"] = "mail_failed"
		}
	}
	return out
}
