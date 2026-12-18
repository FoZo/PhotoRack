package auth

import (
	"context"
	"crypto/rand"
	"database/sql"
	"errors"
	"fmt"
	"math/big"
	"net/mail"
	"strings"
	"time"
)

// Codes sent by e-mail: for signing in (and confirming a sensitive change) with e-mail
// verification, and for confirming the address when it is set up. One code per account at a time;
// a new one replaces it.

// Purposes of an e-mail code.
const (
	PurposeSignIn = "signin" // signing in, or confirming a change of the two-step settings
	PurposeSetup  = "setup"  // confirming the address being set up
)

const (
	mailCodeTTL      = 10 * time.Minute
	mailCodeAttempts = 5
	mailCodeGap      = 45 * time.Second // between two codes for one account
	mailCodesPerHour = 10
)

// ErrMailCodeWait is returned when a code was sent a moment ago or too many were sent this hour.
var ErrMailCodeWait = errors.New("a code was sent a moment ago")

// ErrMFAState is returned when e-mail verification cannot be set up: two-step verification is
// already on.
var ErrMFAState = errors.New("two-step verification is already enabled")

type mailCode struct {
	purpose  string
	addr     string // where it was sent
	hash     string
	expires  time.Time
	attempts int
	sent     []time.Time // the last hour's sends
}

// NormalizeEmail checks an e-mail address and returns it bare and lower-case, or "".
func NormalizeEmail(s string) string {
	s = strings.TrimSpace(s)
	if len(s) > 254 {
		return ""
	}
	a, err := mail.ParseAddress(s)
	if err != nil || a.Name != "" || a.Address != s || strings.ContainsAny(s, " \r\n") || !strings.Contains(s[strings.LastIndexByte(s, '@')+1:], ".") {
		return ""
	}
	return strings.ToLower(a.Address)
}

// MaskEmail hides most of the local part: "georgi@example.com" -> "g•••i@example.com".
func MaskEmail(addr string) string {
	at := strings.LastIndexByte(addr, '@')
	if at <= 0 {
		return ""
	}
	local := []rune(addr[:at])
	if len(local) <= 2 {
		return string(local[:1]) + "•••" + addr[at:]
	}
	return string(local[:1]) + "•••" + string(local[len(local)-1:]) + addr[at:]
}

func (s *Service) mailCodeHash(userID int64, purpose, code string) string {
	return MAC(s.Key, fmt.Sprintf("mailcode:%d:%s:%s", userID, purpose, strings.TrimSpace(code)))
}

// NewMailCode makes a six-digit code for userID to be sent to addr; the previous one stops
// working. ErrMailCodeWait when ten were made this hour, or when an unused code for the same
// purpose was made less than 45 seconds ago (it is still on its way).
func (s *Service) NewMailCode(userID int64, purpose, addr string) (string, error) {
	n, err := rand.Int(rand.Reader, big.NewInt(1_000_000))
	if err != nil {
		return "", err
	}
	code := fmt.Sprintf("%06d", n.Int64())
	now := time.Now()
	s.mu.Lock()
	defer s.mu.Unlock()
	var sent []time.Time
	pending := false
	if old := s.mailCodes[userID]; old != nil {
		for _, t := range old.sent {
			if now.Sub(t) < time.Hour {
				sent = append(sent, t)
			}
		}
		pending = old.hash != "" && old.purpose == purpose && now.Before(old.expires)
	}
	if len(sent) >= mailCodesPerHour || (pending && len(sent) > 0 && now.Sub(sent[len(sent)-1]) < mailCodeGap) {
		return "", ErrMailCodeWait
	}
	s.mailCodes[userID] = &mailCode{purpose: purpose, addr: addr, hash: s.mailCodeHash(userID, purpose, code),
		expires: now.Add(mailCodeTTL), sent: append(sent, now)}
	return code, nil
}

// MailCodeWait is how long until NewMailCode may make another code for userID.
func (s *Service) MailCodeWait(userID int64) time.Duration {
	s.mu.Lock()
	defer s.mu.Unlock()
	c := s.mailCodes[userID]
	if c == nil || len(c.sent) == 0 {
		return 0
	}
	if len(c.sent) >= mailCodesPerHour {
		return max(0, time.Hour-time.Since(c.sent[0]))
	}
	return max(0, mailCodeGap-time.Since(c.sent[len(c.sent)-1]))
}

// DropMailCode makes the current code unusable (it could not be sent).
func (s *Service) DropMailCode(userID int64) {
	s.mu.Lock()
	defer s.mu.Unlock()
	if c := s.mailCodes[userID]; c != nil {
		c.hash = ""
		if len(c.sent) > 0 { // a failed send does not count against the limits
			c.sent = c.sent[:len(c.sent)-1]
		}
	}
}

// CheckMailCode checks code against the current code of the purpose; a right one is used up and
// the address it was sent to is returned. After five wrong tries the code stops working.
func (s *Service) CheckMailCode(userID int64, purpose, code string) (string, bool) {
	code = strings.TrimSpace(code)
	if len(code) != 6 {
		return "", false
	}
	h := s.mailCodeHash(userID, purpose, code)
	s.mu.Lock()
	defer s.mu.Unlock()
	c := s.mailCodes[userID]
	if c == nil || c.hash == "" || c.purpose != purpose || time.Now().After(c.expires) {
		return "", false
	}
	c.attempts++
	if c.attempts > mailCodeAttempts {
		c.hash = ""
		return "", false
	}
	if !EqualStrings(c.hash, h) {
		return "", false
	}
	c.hash = ""
	return c.addr, true
}

// ForgetMailSends forgets when codes were sent, so that the next one goes at once (for tests).
func (s *Service) ForgetMailSends() {
	s.mu.Lock()
	defer s.mu.Unlock()
	for _, c := range s.mailCodes {
		c.sent = nil
	}
}

func (s *Service) forgetMailCodes(userID int64) {
	s.mu.Lock()
	defer s.mu.Unlock()
	if c := s.mailCodes[userID]; c != nil {
		c.hash = "" // the send times stay: the limits hold across changes
	}
}

// EnableEmailMFA turns on e-mail verification to addr and returns new recovery codes.
func (s *Service) EnableEmailMFA(ctx context.Context, userID int64, addr string) ([]string, error) {
	var codes []string
	err := s.DB.Tx(ctx, func(tx *sql.Tx) error {
		res, err := tx.ExecContext(ctx, `UPDATE users SET mfa_email=?, totp_pending_enc=NULL WHERE id=? AND totp_enabled=0 AND mfa_email=''`, addr, userID)
		if err != nil {
			return err
		}
		if n, _ := res.RowsAffected(); n != 1 {
			return ErrMFAState
		}
		codes, err = s.regenRecovery(ctx, tx, userID)
		return err
	})
	return codes, err
}
