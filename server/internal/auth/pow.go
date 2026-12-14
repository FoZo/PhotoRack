package auth

import (
	"crypto/sha256"
	"encoding/binary"
	"math/bits"
	"strconv"
	"sync"
	"time"
)

// The sign-in captcha is a proof of work: the browser or the app has to find numbers whose hash
// starts with a given number of zero bits. It needs no third-party service and nothing to read or
// click, costs a person about a second once, and makes every further guess expensive for a script.
// Several small puzzles instead of one big one keep the waiting time even.
const (
	PowBits  = 15
	PowCount = 8
	powTTL   = 3 * time.Minute
)

// PowChallenge is sent to the client; Sig binds it to this server, the caller and the account.
type PowChallenge struct {
	Salt    string `json:"salt"`
	Expires int64  `json:"expires"`
	Bits    int    `json:"bits"`
	Count   int    `json:"count"`
	Sig     string `json:"sig"`
}

// PowAnswer is the challenge together with one number per puzzle.
type PowAnswer struct {
	PowChallenge
	Nonces []int64 `json:"nonces"`
}

// Pow issues and checks challenges.
type Pow struct {
	Key  []byte
	Bits int

	mu   sync.Mutex
	used map[string]int64
}

// NewPow creates a Pow with the default difficulty.
func NewPow(key []byte) *Pow { return &Pow{Key: key, Bits: PowBits, used: map[string]int64{}} }

func (p *Pow) sign(c PowChallenge, subject string) string {
	return MAC(p.Key, "pow|"+c.Salt+"|"+strconv.FormatInt(c.Expires, 10)+"|"+strconv.Itoa(c.Bits)+"|"+strconv.Itoa(c.Count)+"|"+subject)
}

// Issue creates a challenge for subject (who wants to do what).
func (p *Pow) Issue(subject string) PowChallenge {
	c := PowChallenge{Salt: RandomToken(16), Expires: time.Now().Add(powTTL).Unix(), Bits: p.Bits, Count: PowCount}
	c.Sig = p.sign(c, subject)
	return c
}

// Verify accepts a correct, unexpired answer for subject exactly once.
func (p *Pow) Verify(a *PowAnswer, subject string) bool {
	if a == nil || len(a.Salt) > 64 || len(a.Nonces) != a.Count || a.Count != PowCount {
		return false
	}
	now := time.Now().Unix()
	if now > a.Expires || !EqualStrings(a.Sig, p.sign(a.PowChallenge, subject)) {
		return false
	}
	for i, n := range a.Nonces {
		if n < 0 || !PowValid(a.Salt, i, n, a.Bits) {
			return false
		}
	}
	p.mu.Lock()
	defer p.mu.Unlock()
	if _, ok := p.used[a.Salt]; ok {
		return false
	}
	for k, exp := range p.used {
		if exp < now {
			delete(p.used, k)
		}
	}
	p.used[a.Salt] = a.Expires
	return true
}

// PowValid checks one puzzle: SHA-256("salt:index:nonce") starts with the given zero bits.
func PowValid(salt string, index int, nonce int64, zero int) bool {
	h := sha256.Sum256([]byte(salt + ":" + strconv.Itoa(index) + ":" + strconv.FormatInt(nonce, 10)))
	return bits.LeadingZeros32(binary.BigEndian.Uint32(h[:4])) >= min(zero, 32)
}
