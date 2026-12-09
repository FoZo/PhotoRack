package auth

import (
	"context"
	"path/filepath"
	"strings"
	"testing"
	"time"

	"github.com/pquerna/otp"
	"github.com/pquerna/otp/hotp"

	"photorack/internal/db"
)

func newSvc(t *testing.T) *Service {
	t.Helper()
	d, err := db.Open(filepath.Join(t.TempDir(), "t.db"))
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { d.Close() })
	return NewService(d, make([]byte, 32), "test", false)
}

func TestPassword(t *testing.T) {
	h, err := HashPassword("correct horse battery")
	if err != nil || !strings.HasPrefix(h, "$argon2id$v=19$m=65536,t=3,p=2$") {
		t.Fatalf("hash %q %v", h, err)
	}
	if !VerifyPassword("correct horse battery", h) || VerifyPassword("wrong", h) || VerifyPassword("", h) {
		t.Fatal("verify mismatch")
	}
	for _, bad := range []string{"", "x", "$argon2id$v=19$m=1,t=1,p=1$a$b", "$argon2id$v=19$m=99999999,t=3,p=2$AA$AA", "garbage"} {
		if VerifyPassword("x", bad) {
			t.Errorf("accepted malformed hash %q", bad)
		}
	}
	if ValidatePassword("short") == nil || ValidatePassword("long enough pw") != nil {
		t.Fatal("password policy")
	}
}

func TestUsersAndSessions(t *testing.T) {
	s := newSvc(t)
	ctx := context.Background()
	if _, err := s.CreateUser(ctx, "Bad Name", "long enough pw", "", false, nil); err != ErrBadUsername {
		t.Fatalf("bad username: %v", err)
	}
	u, err := s.CreateUser(ctx, "alice", "long enough pw", "", true, nil)
	if err != nil {
		t.Fatal(err)
	}
	if _, err := s.CreateUser(ctx, "alice", "long enough pw", "", false, nil); err != ErrUsernameTaken {
		t.Fatalf("dup: %v", err)
	}
	if _, err := s.Authenticate(ctx, "alice", "nope nope nope"); err != ErrInvalidCreds {
		t.Fatal("wrong pw accepted")
	}
	if _, err := s.Authenticate(ctx, "ghost", "long enough pw"); err != ErrInvalidCreds {
		t.Fatal("unknown user must fail generically")
	}
	if _, err := s.Authenticate(ctx, "alice", "long enough pw"); err != nil {
		t.Fatal(err)
	}
	tok, sess, err := s.CreateSession(ctx, u.ID, "web", "", "1.2.3.4", "ua")
	if err != nil {
		t.Fatal(err)
	}
	// The raw token must not be stored.
	var n int
	s.DB.R.QueryRow(`SELECT COUNT(*) FROM sessions WHERE token_hash=?`, tok).Scan(&n)
	if n != 0 {
		t.Fatal("raw token stored")
	}
	if _, got, err := s.Lookup(ctx, tok); err != nil || got.ID != u.ID {
		t.Fatalf("lookup: %v", err)
	}
	if _, _, err := s.Lookup(ctx, tok+"x"); err == nil {
		t.Fatal("bad token accepted")
	}
	// Idle timeout.
	s.DB.W.Exec(`UPDATE sessions SET last_seen_at=? WHERE id=?`, time.Now().Add(-15*24*time.Hour).Unix(), sess.ID)
	if _, _, err := s.Lookup(ctx, tok); err == nil {
		t.Fatal("idle web session accepted")
	}
	tok2, sess2, _ := s.CreateSession(ctx, u.ID, "mobile", "pixel", "", "")
	s.DB.W.Exec(`UPDATE sessions SET last_seen_at=? WHERE id=?`, time.Now().Add(-100*24*time.Hour).Unix(), sess2.ID)
	if _, _, err := s.Lookup(ctx, tok2); err != nil {
		t.Fatal("mobile session should survive 100 days idle")
	}
	// Revocation and disable.
	tok3, sess3, _ := s.CreateSession(ctx, u.ID, "web", "", "", "")
	if err := s.RevokeOthers(ctx, u.ID, sess3.ID); err != nil {
		t.Fatal(err)
	}
	if _, _, err := s.Lookup(ctx, tok2); err == nil {
		t.Fatal("revoked session accepted")
	}
	dis := true
	if err := s.PatchUser(ctx, u.ID, UserPatch{Disabled: &dis}); err != ErrLastAdmin {
		t.Fatalf("disabling the last admin: %v", err)
	}
	if _, err := s.CreateUser(ctx, "second", "long enough pw", "", true, nil); err != nil {
		t.Fatal(err)
	}
	s.PatchUser(ctx, u.ID, UserPatch{Disabled: &dis})
	if _, _, err := s.Lookup(ctx, tok3); err == nil {
		t.Fatal("disabled user session accepted")
	}
	if _, err := s.Authenticate(ctx, "alice", "long enough pw"); err == nil {
		t.Fatal("disabled user authenticated")
	}
}

func code(t *testing.T, secret string, step int64) string {
	c, err := hotp.GenerateCodeCustom(secret, uint64(step), hotp.ValidateOpts{Digits: otp.DigitsSix, Algorithm: otp.AlgorithmSHA1})
	if err != nil {
		t.Fatal(err)
	}
	return c
}

func TestTOTPFlow(t *testing.T) {
	s := newSvc(t)
	ctx := context.Background()
	u, _ := s.CreateUser(ctx, "alice", "long enough pw", "", false, nil)
	secret, url, qr, err := s.BeginTOTPSetup(ctx, u)
	if err != nil || !strings.HasPrefix(url, "otpauth://totp/") || !strings.HasPrefix(qr, "data:image/png;base64,") {
		t.Fatalf("setup: %v", err)
	}
	// The secret is encrypted at rest.
	var enc []byte
	s.DB.R.QueryRow(`SELECT totp_pending_enc FROM users WHERE id=?`, u.ID).Scan(&enc)
	if strings.Contains(string(enc), secret) || len(enc) == 0 {
		t.Fatal("secret stored in clear")
	}
	cur := time.Now().Unix() / 30
	if _, err := s.EnableTOTP(ctx, u, "123456"); err == nil && code(t, secret, cur) != "123456" {
		t.Fatal("wrong code enabled TOTP")
	}
	codes, err := s.EnableTOTP(ctx, u, code(t, secret, cur))
	if err != nil || len(codes) != 10 {
		t.Fatalf("enable: %v %d", err, len(codes))
	}
	u, _ = s.GetUser(ctx, u.ID)
	// The code used for enabling cannot be replayed, nor any older step.
	if s.VerifyTOTP(ctx, u, code(t, secret, cur)) {
		t.Fatal("replay accepted")
	}
	if s.VerifyTOTP(ctx, u, code(t, secret, cur-1)) {
		t.Fatal("older step accepted after newer one")
	}
	u, _ = s.GetUser(ctx, u.ID)
	if !s.VerifyTOTP(ctx, u, code(t, secret, cur+1)) {
		t.Fatal("next step (clock skew) rejected")
	}
	u, _ = s.GetUser(ctx, u.ID)
	if s.VerifyTOTP(ctx, u, code(t, secret, cur+1)) {
		t.Fatal("replay of skewed step accepted")
	}
	if s.VerifyTOTP(ctx, u, code(t, secret, cur+5)) {
		t.Fatal("far future code accepted")
	}
	// Recovery codes are single use and stored hashed.
	var raw int
	s.DB.R.QueryRow(`SELECT COUNT(*) FROM recovery_codes WHERE code_hash=?`, codes[0]).Scan(&raw)
	if raw != 0 {
		t.Fatal("recovery code stored in clear")
	}
	if !s.VerifySecondFactor(ctx, u, codes[0]) || s.VerifySecondFactor(ctx, u, codes[0]) {
		t.Fatal("recovery code single use broken")
	}
	if s.VerifySecondFactor(ctx, u, "aaaaa-bbbbb") {
		t.Fatal("bogus recovery code accepted")
	}
	if err := s.DisableTOTP(ctx, u.ID); err != nil {
		t.Fatal(err)
	}
	u, _ = s.GetUser(ctx, u.ID)
	if u.TOTPEnabled || s.VerifyTOTP(ctx, u, code(t, secret, cur+2)) {
		t.Fatal("totp still active")
	}
}

func TestMFAToken(t *testing.T) {
	s := newSvc(t)
	tok := s.NewMFAToken(1, "web", "")
	for i := 0; i < 5; i++ {
		if _, ok := s.UseMFAAttempt(tok); !ok {
			t.Fatalf("attempt %d rejected", i)
		}
	}
	if _, ok := s.UseMFAAttempt(tok); ok {
		t.Fatal("6th attempt accepted")
	}
	if _, ok := s.UseMFAAttempt("nonsense"); ok {
		t.Fatal("unknown token accepted")
	}
}

func TestLockoutAndLimiter(t *testing.T) {
	l := NewLockout()
	for i := 0; i < 4; i++ {
		if l.Fail("k") {
			t.Fatal("locked too early")
		}
	}
	if locked, _ := l.Locked("k"); locked {
		t.Fatal("locked before limit")
	}
	if !l.Fail("k") {
		t.Fatal("5th failure must lock")
	}
	locked, d := l.Locked("k")
	if !locked || d < 14*time.Minute {
		t.Fatalf("lock state %v %v", locked, d)
	}
	l.Reset("k")
	if locked, _ := l.Locked("k"); locked {
		t.Fatal("reset failed")
	}
	rl := NewLimiter(1, 3)
	ok := 0
	for i := 0; i < 10; i++ {
		if a, _ := rl.Allow("ip"); a {
			ok++
		}
	}
	if ok != 3 {
		t.Fatalf("burst allowed %d", ok)
	}
	if a, _ := rl.Allow("other"); !a {
		t.Fatal("limiter keys not independent")
	}
}

func TestEncrypt(t *testing.T) {
	key := make([]byte, 32)
	ct, err := Encrypt(key, []byte("secret"))
	if err != nil {
		t.Fatal(err)
	}
	pt, err := Decrypt(key, ct)
	if err != nil || string(pt) != "secret" {
		t.Fatal("roundtrip")
	}
	ct[len(ct)-1] ^= 1
	if _, err := Decrypt(key, ct); err == nil {
		t.Fatal("tampered ciphertext accepted")
	}
	if _, err := Decrypt(make([]byte, 32)[:16], ct); err == nil {
		t.Fatal("wrong key size accepted")
	}
}

func TestCheckBootstrapPassword(t *testing.T) {
	for _, bad := range []string{"change-me-to-a-long-passphrase", "changeme12345", "password1234", "aaaaaaaaaaaa", "Admin-Admin", "123456789012", "short"} {
		if CheckBootstrapPassword(bad) == nil {
			t.Errorf("%q accepted", bad)
		}
	}
	for _, ok := range []string{"admin-password-123", "k9X-v2Lq-7Rt-m4ZB", "correct horse battery staple"} {
		if err := CheckBootstrapPassword(ok); err != nil {
			t.Errorf("%q refused: %v", ok, err)
		}
	}
}
