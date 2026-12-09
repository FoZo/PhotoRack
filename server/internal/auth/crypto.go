// Package auth implements users, passwords, TOTP, sessions and rate limiting.
package auth

import (
	"crypto/aes"
	"crypto/cipher"
	"crypto/hmac"
	"crypto/rand"
	"crypto/sha256"
	"crypto/subtle"
	"encoding/base64"
	"encoding/hex"
	"errors"
	"fmt"
	"strconv"
	"strings"

	"golang.org/x/crypto/argon2"
)

// Argon2id parameters (ARCHITECTURE.md: m=64MiB, t=3, p=2).
const (
	argonMemory  = 64 * 1024
	argonTime    = 3
	argonThreads = 2
	argonKeyLen  = 32
	argonSaltLen = 16
)

// MinPasswordLength is the minimum accepted password length.
const MinPasswordLength = 10

// MaxPasswordLength bounds hashing cost for oversized inputs.
const MaxPasswordLength = 256

var argonSem = make(chan struct{}, 4)

// HashPassword returns an argon2id PHC string.
func HashPassword(pw string) (string, error) {
	salt := make([]byte, argonSaltLen)
	if _, err := rand.Read(salt); err != nil {
		return "", err
	}
	argonSem <- struct{}{}
	key := argon2.IDKey([]byte(pw), salt, argonTime, argonMemory, argonThreads, argonKeyLen)
	<-argonSem
	return fmt.Sprintf("$argon2id$v=19$m=%d,t=%d,p=%d$%s$%s", argonMemory, argonTime, argonThreads,
		base64.RawStdEncoding.EncodeToString(salt), base64.RawStdEncoding.EncodeToString(key)), nil
}

// VerifyPassword checks pw against a PHC string in constant time.
func VerifyPassword(pw, encoded string) bool {
	parts := strings.Split(encoded, "$")
	if len(parts) != 6 || parts[1] != "argon2id" {
		return false
	}
	var m, t, p uint64
	for _, kv := range strings.Split(parts[3], ",") {
		k, v, ok := strings.Cut(kv, "=")
		if !ok {
			return false
		}
		n, err := strconv.ParseUint(v, 10, 32)
		if err != nil {
			return false
		}
		switch k {
		case "m":
			m = n
		case "t":
			t = n
		case "p":
			p = n
		}
	}
	if m == 0 || m > 1<<20 || t == 0 || t > 20 || p == 0 || p > 16 {
		return false
	}
	salt, err := base64.RawStdEncoding.DecodeString(parts[4])
	if err != nil {
		return false
	}
	want, err := base64.RawStdEncoding.DecodeString(parts[5])
	if err != nil || len(want) == 0 {
		return false
	}
	if len(pw) > MaxPasswordLength {
		return false
	}
	argonSem <- struct{}{}
	got := argon2.IDKey([]byte(pw), salt, uint32(t), uint32(m), uint8(p), uint32(len(want)))
	<-argonSem
	return subtle.ConstantTimeCompare(got, want) == 1
}

var dummyHash string

func init() {
	dummyHash, _ = HashPassword("dummy-password-for-timing")
}

// DummyVerify burns the same time as a real verification (unknown user path).
func DummyVerify(pw string) { VerifyPassword(pw, dummyHash) }

// ValidatePassword enforces the password policy.
func ValidatePassword(pw string) error {
	if len(pw) < MinPasswordLength {
		return fmt.Errorf("password must be at least %d characters", MinPasswordLength)
	}
	if len(pw) > MaxPasswordLength {
		return fmt.Errorf("password must be at most %d characters", MaxPasswordLength)
	}
	return nil
}

// RandomToken returns n random bytes encoded as base64url without padding.
func RandomToken(n int) string {
	b := make([]byte, n)
	if _, err := rand.Read(b); err != nil {
		panic(err)
	}
	return base64.RawURLEncoding.EncodeToString(b)
}

// RandomHex returns n random bytes as hex.
func RandomHex(n int) string {
	b := make([]byte, n)
	if _, err := rand.Read(b); err != nil {
		panic(err)
	}
	return hex.EncodeToString(b)
}

// HashToken returns the hex sha256 of a high-entropy token.
func HashToken(tok string) string {
	h := sha256.Sum256([]byte(tok))
	return hex.EncodeToString(h[:])
}

// Encrypt seals plaintext with AES-256-GCM; output is nonce||ciphertext.
func Encrypt(key, plain []byte) ([]byte, error) {
	blk, err := aes.NewCipher(key)
	if err != nil {
		return nil, err
	}
	gcm, err := cipher.NewGCM(blk)
	if err != nil {
		return nil, err
	}
	nonce := make([]byte, gcm.NonceSize())
	if _, err := rand.Read(nonce); err != nil {
		return nil, err
	}
	return gcm.Seal(nonce, nonce, plain, nil), nil
}

// Decrypt opens data produced by Encrypt.
func Decrypt(key, data []byte) ([]byte, error) {
	blk, err := aes.NewCipher(key)
	if err != nil {
		return nil, err
	}
	gcm, err := cipher.NewGCM(blk)
	if err != nil {
		return nil, err
	}
	if len(data) < gcm.NonceSize() {
		return nil, errors.New("ciphertext too short")
	}
	return gcm.Open(nil, data[:gcm.NonceSize()], data[gcm.NonceSize():], nil)
}

// MAC returns hex HMAC-SHA256(key, msg).
func MAC(key []byte, msg string) string {
	m := hmac.New(sha256.New, key)
	m.Write([]byte(msg))
	return hex.EncodeToString(m.Sum(nil))
}

// EqualStrings compares two strings in constant time.
func EqualStrings(a, b string) bool { return subtle.ConstantTimeCompare([]byte(a), []byte(b)) == 1 }

// weakBootstrap lists placeholders and very common passwords that must never protect the
// bootstrap administrator of an internet-facing instance.
var weakBootstrap = []string{
	"change-me-to-a-long-passphrase", "changeme", "change-me", "change-this", "changethis", "password", "passw0rd",
	"admin", "administrator", "adminadmin", "admin123", "admin1234", "admin12345", "root", "letmein", "welcome",
	"qwerty", "qwertyuiop", "123456", "1234567", "12345678", "123456789", "1234567890", "111111", "iloveyou",
	"photorack", "photos", "secret", "example", "default", "test", "testtest",
}

// CheckBootstrapPassword rejects placeholder and very weak passwords for the account created
// from PHOTORACK_ADMIN_PASSWORD: it needs at least 12 characters, at least 5 distinct characters and
// must not be a known placeholder or common password (case and separators ignored).
func CheckBootstrapPassword(pw string) error {
	if err := ValidatePassword(pw); err != nil {
		return err
	}
	if len([]rune(pw)) < 12 {
		return fmt.Errorf("bootstrap password must be at least 12 characters")
	}
	distinct := map[rune]bool{}
	for _, r := range pw {
		distinct[r] = true
	}
	if len(distinct) < 5 {
		return fmt.Errorf("bootstrap password is too repetitive")
	}
	norm := strings.ToLower(strings.NewReplacer("-", "", "_", "", " ", "", ".", "").Replace(pw))
	if strings.Trim(norm, "0123456789") == "" {
		return fmt.Errorf("bootstrap password must not consist of digits only")
	}
	stem := strings.TrimRight(norm, "0123456789!")
	for _, w := range weakBootstrap {
		wn := strings.NewReplacer("-", "", "_", "").Replace(w)
		if norm == wn || stem == wn || strings.HasPrefix(norm, "changeme") || strings.HasPrefix(norm, "yourpassword") {
			return fmt.Errorf("bootstrap password is a placeholder or a very common password; set a long random PHOTORACK_ADMIN_PASSWORD")
		}
	}
	return nil
}
