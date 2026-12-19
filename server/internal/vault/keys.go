// Package vault implements the cryptography and the on-disk format of locked & encrypted
// folders (docs/ARCHITECTURE.md, "Locked & encrypted folders (vaults)").
//
// Key hierarchy:
//
//	password --Argon2id--> password key  \
//	recovery key (random)  --HKDF-->  wrap key  } AES-256-GCM key wrap --> DEK (random 256 bit)
//	device key (random)    --HKDF-->  wrap key  /
//	device key + PIN       --HKDF-->  wrap key  (a PIN or pattern device: needs both)
//	DEK --HKDF(file id)--> per-file content key and per-file metadata key
//	DEK --HKDF--> directory-name key, index key
//
// Only the standard library and golang.org/x/crypto are used.
package vault

import (
	"crypto/aes"
	"crypto/cipher"
	"crypto/rand"
	"crypto/sha256"
	"crypto/subtle"
	"encoding/base32"
	"encoding/base64"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"strings"
	"sync"
	"time"

	"golang.org/x/crypto/argon2"
	"golang.org/x/crypto/hkdf"
)

// Errors. None of them carries secrets or names.
var (
	ErrBadSecret = errors.New("vault: wrong password or key")
	ErrCorrupt   = errors.New("vault: corrupt or tampered data")
	ErrLocked    = errors.New("vault: key material is wiped (vault locked)")
	ErrNotFound  = errors.New("vault: not found")
	ErrExists    = errors.New("vault: already exists")
	ErrBadKDF    = errors.New("vault: unacceptable KDF parameters")
)

// MarkerName is the descriptor file whose presence marks a directory as a vault root.
const MarkerName = ".photorack-vault"

// DescriptorVersion is the current descriptor format version.
const DescriptorVersion = 1

// KeySize is the size of every symmetric key in bytes.
const KeySize = 32

// ---- key container ----

// Key holds 256-bit secret material that can be wiped. All uses go through Derive so a
// wiped key can never be used again (it yields ErrLocked).
type Key struct {
	mu sync.RWMutex
	b  []byte
}

// NewKey copies b into a new locked-memory key (best effort) and zeroes nothing of the caller.
func NewKey(b []byte) *Key {
	k := &Key{b: make([]byte, len(b))}
	copy(k.b, b)
	mlock(k.b)
	return k
}

// Zero wipes the key material.
func (k *Key) Zero() {
	if k == nil {
		return
	}
	k.mu.Lock()
	defer k.mu.Unlock()
	for i := range k.b {
		k.b[i] = 0
	}
	munlock(k.b)
	k.b = nil
}

// Live reports whether the key has not been wiped.
func (k *Key) Live() bool {
	k.mu.RLock()
	defer k.mu.RUnlock()
	return k.b != nil
}

// Clone returns an independent copy (nil if wiped).
func (k *Key) Clone() *Key {
	k.mu.RLock()
	defer k.mu.RUnlock()
	if k.b == nil {
		return nil
	}
	return NewKey(k.b)
}

// Derive computes HKDF-SHA256(key, salt, info) with n output bytes.
func (k *Key) Derive(salt []byte, info string, n int) ([]byte, error) {
	k.mu.RLock()
	defer k.mu.RUnlock()
	if k.b == nil {
		return nil, ErrLocked
	}
	out := make([]byte, n)
	if _, err := io.ReadFull(hkdf.New(sha256.New, k.b, salt, []byte(info)), out); err != nil {
		return nil, err
	}
	return out, nil
}

// raw returns a copy of the key bytes; callers must wipe it.
func (k *Key) raw() ([]byte, error) {
	k.mu.RLock()
	defer k.mu.RUnlock()
	if k.b == nil {
		return nil, ErrLocked
	}
	return append([]byte(nil), k.b...), nil
}

// Equal compares two keys in constant time.
func (k *Key) Equal(o *Key) bool {
	a, err1 := k.raw()
	b, err2 := o.raw()
	if err1 != nil || err2 != nil {
		return false
	}
	defer wipe(a)
	defer wipe(b)
	return subtle.ConstantTimeCompare(a, b) == 1
}

func wipe(b []byte) {
	for i := range b {
		b[i] = 0
	}
}

func randBytes(n int) []byte {
	b := make([]byte, n)
	if _, err := io.ReadFull(rand.Reader, b); err != nil {
		panic("vault: system randomness unavailable") // no secret in the message
	}
	return b
}

// RandomID returns 16 random bytes as 32 lower-case hex characters.
func RandomID() string { return hex.EncodeToString(randBytes(16)) }

// ---- KDF ----

// KDFParams are the Argon2id parameters stored with the vault (and as a copy in the DB).
type KDFParams struct {
	Alg       string `json:"alg"`
	Salt      []byte `json:"salt"`
	MemoryKiB uint32 `json:"m"`
	Time      uint32 `json:"t"`
	Threads   uint8  `json:"p"`
}

// Limits for parameters read from disk (denial-of-service and downgrade sanity bounds).
const (
	MinMemoryKiB = 1 << 10 // 1 MiB; production defaults are far higher
	MaxMemoryKiB = 4 << 20 // 4 GiB
	MaxTime      = 16
	MaxThreads   = 16
)

// DefaultKDF returns the default parameters for a memory size in MiB (fresh salt).
func DefaultKDF(memoryMiB int) KDFParams {
	if memoryMiB <= 0 {
		memoryMiB = 256
	}
	return KDFParams{Alg: "argon2id", Salt: randBytes(16), MemoryKiB: uint32(memoryMiB) << 10, Time: 3, Threads: 2}
}

// Validate checks the parameters against the sanity bounds.
func (p KDFParams) Validate() error {
	if p.Alg != "argon2id" || len(p.Salt) < 16 || len(p.Salt) > 64 || p.MemoryKiB < MinMemoryKiB || p.MemoryKiB > MaxMemoryKiB ||
		p.Time < 1 || p.Time > MaxTime || p.Threads < 1 || p.Threads > MaxThreads {
		return ErrBadKDF
	}
	return nil
}

// Same reports whether two parameter sets are identical (constant time on the salt).
func (p KDFParams) Same(o KDFParams) bool {
	return p.Alg == o.Alg && p.MemoryKiB == o.MemoryKiB && p.Time == o.Time && p.Threads == o.Threads &&
		subtle.ConstantTimeCompare(p.Salt, o.Salt) == 1
}

// DeriveKey runs Argon2id over the password.
func (p KDFParams) DeriveKey(password string) ([]byte, error) {
	if err := p.Validate(); err != nil {
		return nil, err
	}
	return argon2.IDKey([]byte(password), p.Salt, p.Time, p.MemoryKiB, p.Threads, KeySize), nil
}

// ---- descriptor ----

// Wrap is an AES-256-GCM sealed copy of the DEK.
type Wrap struct {
	Nonce []byte `json:"nonce"`
	CT    []byte `json:"ct"`
}

// DeviceWrap is a device key wrap.
type DeviceWrap struct {
	ID      string `json:"id"`
	Name    string `json:"name"`
	Created int64  `json:"created"`
	PIN     bool   `json:"pin,omitempty"` // the wrap key also needs the device's PIN or pattern
	Wrap
}

// deviceWrapKey derives the wrap key of a device. A PIN device mixes the PIN into the random
// device key: the PIN alone (short) is useless without the key kept on the device, and the key
// alone is useless without the PIN, whose tries the server counts.
func deviceWrapKey(raw []byte, pin string, withPIN bool) []byte {
	if !withPIN {
		return hk(raw, "PFV1/device-wrap")
	}
	h := sha256.Sum256([]byte(pin))
	secret := append(append(make([]byte, 0, len(raw)+len(h)), raw...), h[:]...)
	defer wipe(secret)
	return hk(secret, "PFV1/device-pin-wrap")
}

// Descriptor is the content of the .photorack-vault file.
type Descriptor struct {
	Version  int          `json:"version"`
	ID       string       `json:"id"`
	Created  int64        `json:"created"`
	KDF      KDFParams    `json:"kdf"`
	Password Wrap         `json:"password"`
	Recovery *Wrap        `json:"recovery,omitempty"`
	Devices  []DeviceWrap `json:"devices"`
}

func newGCM(key []byte) (cipher.AEAD, error) {
	blk, err := aes.NewCipher(key)
	if err != nil {
		return nil, err
	}
	return cipher.NewGCM(blk)
}

func wrapAAD(uid, kind, id string) []byte { return []byte("PFV1/wrap/" + kind + "/" + uid + "/" + id) }

func (d *Descriptor) seal(wrapKey []byte, dek *Key, kind, id string) (Wrap, error) {
	g, err := newGCM(wrapKey)
	if err != nil {
		return Wrap{}, err
	}
	raw, err := dek.raw()
	if err != nil {
		return Wrap{}, err
	}
	defer wipe(raw)
	n := randBytes(g.NonceSize())
	return Wrap{Nonce: n, CT: g.Seal(nil, n, raw, wrapAAD(d.ID, kind, id))}, nil
}

func (d *Descriptor) open(wrapKey []byte, w Wrap, kind, id string) (*Key, error) {
	g, err := newGCM(wrapKey)
	if err != nil || len(w.Nonce) != g.NonceSize() {
		return nil, ErrBadSecret
	}
	pt, err := g.Open(nil, w.Nonce, w.CT, wrapAAD(d.ID, kind, id))
	if err != nil || len(pt) != KeySize {
		return nil, ErrBadSecret
	}
	k := NewKey(pt)
	wipe(pt)
	return k, nil
}

func hk(secret []byte, info string) []byte {
	out := make([]byte, KeySize)
	io.ReadFull(hkdf.New(sha256.New, secret, nil, []byte(info)), out)
	return out
}

// Create builds a new vault descriptor with a random DEK, protected by password and a
// freshly generated recovery key (returned in its printable form).
func Create(password string, kdf KDFParams) (*Descriptor, *Key, string, error) {
	if err := kdf.Validate(); err != nil {
		return nil, nil, "", err
	}
	d := &Descriptor{Version: DescriptorVersion, ID: RandomID(), Created: time.Now().Unix(), KDF: kdf, Devices: []DeviceWrap{}}
	dekRaw := randBytes(KeySize)
	dek := NewKey(dekRaw)
	wipe(dekRaw)
	pk, err := kdf.DeriveKey(password)
	if err != nil {
		dek.Zero()
		return nil, nil, "", err
	}
	defer wipe(pk)
	if d.Password, err = d.seal(pk, dek, "password", ""); err != nil {
		dek.Zero()
		return nil, nil, "", err
	}
	rk, err := d.RotateRecovery(dek)
	if err != nil {
		dek.Zero()
		return nil, nil, "", err
	}
	return d, dek, rk, nil
}

// UnlockPassword unwraps the DEK with the password.
func (d *Descriptor) UnlockPassword(password string) (*Key, error) {
	pk, err := d.KDF.DeriveKey(password)
	if err != nil {
		return nil, err
	}
	defer wipe(pk)
	return d.open(pk, d.Password, "password", "")
}

// UnlockRecovery unwraps the DEK with a recovery key in its printable form.
func (d *Descriptor) UnlockRecovery(recovery string) (*Key, error) {
	raw, err := ParseRecoveryKey(recovery)
	if err != nil || d.Recovery == nil {
		return nil, ErrBadSecret
	}
	defer wipe(raw)
	wk := hk(raw, "PFV1/recovery-wrap")
	defer wipe(wk)
	return d.open(wk, *d.Recovery, "recovery", "")
}

// UnlockDevice unwraps the DEK with a device key (base64), the device id and, for a PIN device,
// its PIN.
func (d *Descriptor) UnlockDevice(deviceID, deviceKey, pin string) (*Key, error) {
	raw, err := base64.StdEncoding.DecodeString(deviceKey)
	if err != nil || len(raw) != KeySize {
		return nil, ErrBadSecret
	}
	defer wipe(raw)
	for _, dw := range d.Devices {
		if subtle.ConstantTimeCompare([]byte(dw.ID), []byte(deviceID)) == 1 {
			if dw.PIN && pin == "" {
				return nil, ErrBadSecret
			}
			wk := deviceWrapKey(raw, pin, dw.PIN)
			defer wipe(wk)
			return d.open(wk, dw.Wrap, "device", dw.ID)
		}
	}
	return nil, ErrBadSecret
}

// DevicePIN reports whether the device exists and whether it needs a PIN.
func (d *Descriptor) DevicePIN(deviceID string) (exists, pin bool) {
	for _, dw := range d.Devices {
		if dw.ID == deviceID {
			return true, dw.PIN
		}
	}
	return false, false
}

// SetPassword re-wraps the DEK under a new password with a fresh salt; the parameters of kdf
// are used (so a password change can also upgrade the cost). No content is re-encrypted.
func (d *Descriptor) SetPassword(dek *Key, newPassword string, kdf KDFParams) error {
	if err := kdf.Validate(); err != nil {
		return err
	}
	pk, err := kdf.DeriveKey(newPassword)
	if err != nil {
		return err
	}
	defer wipe(pk)
	w, err := d.seal(pk, dek, "password", "")
	if err != nil {
		return err
	}
	d.KDF, d.Password = kdf, w
	return nil
}

// RotateRecovery replaces the recovery wrap and returns the new printable recovery key.
func (d *Descriptor) RotateRecovery(dek *Key) (string, error) {
	raw := randBytes(KeySize)
	defer wipe(raw)
	wk := hk(raw, "PFV1/recovery-wrap")
	defer wipe(wk)
	w, err := d.seal(wk, dek, "recovery", "")
	if err != nil {
		return "", err
	}
	d.Recovery = &w
	return FormatRecoveryKey(raw), nil
}

// AddDevice enrolls a device and returns its id and base64 key (shown once). With a pin, the
// device also needs that PIN (or pattern) to unlock.
func (d *Descriptor) AddDevice(dek *Key, name, pin string) (id, key string, err error) {
	raw := randBytes(KeySize)
	defer wipe(raw)
	wk := deviceWrapKey(raw, pin, pin != "")
	defer wipe(wk)
	id = "d_" + hex.EncodeToString(randBytes(4))
	w, err := d.seal(wk, dek, "device", id)
	if err != nil {
		return "", "", err
	}
	d.Devices = append(d.Devices, DeviceWrap{ID: id, Name: name, Created: time.Now().Unix(), PIN: pin != "", Wrap: w})
	return id, base64.StdEncoding.EncodeToString(raw), nil
}

// RemoveDevice drops a device wrap; it reports whether it existed.
func (d *Descriptor) RemoveDevice(id string) bool {
	for i, dw := range d.Devices {
		if dw.ID == id {
			d.Devices = append(d.Devices[:i], d.Devices[i+1:]...)
			return true
		}
	}
	return false
}

// ---- recovery key format ----

var b32 = base32.StdEncoding.WithPadding(base32.NoPadding)

// FormatRecoveryKey renders 32 key bytes plus a 3 byte checksum as 8 groups of 7 base32
// characters ("XXXXXXX-XXXXXXX-..."), 280 bits in total.
func FormatRecoveryKey(raw []byte) string {
	sum := sha256.Sum256(append([]byte("PFV1/recovery-check"), raw...))
	s := b32.EncodeToString(append(append([]byte(nil), raw...), sum[:3]...))
	parts := make([]string, 0, 8)
	for i := 0; i < len(s); i += 7 {
		parts = append(parts, s[i:i+7])
	}
	return strings.Join(parts, "-")
}

// ParseRecoveryKey validates the printable form and returns the 32 key bytes.
func ParseRecoveryKey(s string) ([]byte, error) {
	s = strings.ToUpper(strings.NewReplacer("-", "", " ", "", "\t", "", "\n", "").Replace(s))
	if len(s) != 56 {
		return nil, ErrBadSecret
	}
	b, err := b32.DecodeString(s)
	if err != nil || len(b) != KeySize+3 {
		return nil, ErrBadSecret
	}
	sum := sha256.Sum256(append([]byte("PFV1/recovery-check"), b[:KeySize]...))
	if subtle.ConstantTimeCompare(sum[:3], b[KeySize:]) != 1 {
		wipe(b)
		return nil, ErrBadSecret
	}
	out := append([]byte(nil), b[:KeySize]...)
	wipe(b)
	return out, nil
}

// ---- descriptor persistence ----

// ParseDescriptor decodes and sanity-checks a descriptor.
func ParseDescriptor(b []byte) (*Descriptor, error) {
	var d Descriptor
	if err := json.Unmarshal(b, &d); err != nil {
		return nil, ErrCorrupt
	}
	if d.Version != DescriptorVersion || len(d.ID) != 32 {
		return nil, fmt.Errorf("%w: unsupported descriptor", ErrCorrupt)
	}
	if err := d.KDF.Validate(); err != nil {
		return nil, err
	}
	if d.Devices == nil {
		d.Devices = []DeviceWrap{}
	}
	return &d, nil
}

// ReadDescriptor reads <dir>/.photorack-vault.
func ReadDescriptor(dir string) (*Descriptor, error) {
	b, err := os.ReadFile(filepath.Join(dir, MarkerName))
	if err != nil {
		return nil, err
	}
	return ParseDescriptor(b)
}

// Write atomically (re)writes the descriptor file with mode 0600.
func (d *Descriptor) Write(dir string) error {
	b, err := json.MarshalIndent(d, "", " ")
	if err != nil {
		return err
	}
	return atomicWrite(filepath.Join(dir, MarkerName), b, 0o600)
}

// atomicWrite writes via a temp file in the same directory and renames it into place.
func atomicWrite(path string, data []byte, mode os.FileMode) error {
	tmp := path + ".tmp-" + hex.EncodeToString(randBytes(4))
	f, err := os.OpenFile(tmp, os.O_WRONLY|os.O_CREATE|os.O_EXCL, mode)
	if err != nil {
		return err
	}
	if _, err := f.Write(data); err != nil {
		f.Close()
		os.Remove(tmp)
		return err
	}
	if err := f.Sync(); err != nil {
		f.Close()
		os.Remove(tmp)
		return err
	}
	if err := f.Close(); err != nil {
		os.Remove(tmp)
		return err
	}
	if err := os.Rename(tmp, path); err != nil {
		os.Remove(tmp)
		return err
	}
	if d, err := os.Open(filepath.Dir(path)); err == nil {
		d.Sync()
		d.Close()
	}
	return nil
}
