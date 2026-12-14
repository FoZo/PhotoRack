package auth

import (
	"sync"
	"time"
)

// Limiter is a keyed token bucket.
type Limiter struct {
	mu    sync.Mutex
	rate  float64 // tokens per second
	burst float64
	m     map[string]*bucket
	last  time.Time
}

type bucket struct {
	tokens float64
	at     time.Time
}

// NewLimiter creates a limiter allowing `burst` immediate requests and `rate` per second afterwards.
func NewLimiter(rate, burst float64) *Limiter {
	return &Limiter{rate: rate, burst: burst, m: map[string]*bucket{}}
}

// Allow consumes one token for key. It returns false and a retry delay when exhausted.
func (l *Limiter) Allow(key string) (bool, time.Duration) {
	l.mu.Lock()
	defer l.mu.Unlock()
	now := time.Now()
	if now.Sub(l.last) > 5*time.Minute {
		for k, b := range l.m {
			if now.Sub(b.at) > 10*time.Minute {
				delete(l.m, k)
			}
		}
		l.last = now
	}
	b, ok := l.m[key]
	if !ok {
		if len(l.m) > 200000 {
			return false, time.Minute
		}
		b = &bucket{tokens: l.burst, at: now}
		l.m[key] = b
	}
	b.tokens += now.Sub(b.at).Seconds() * l.rate
	if b.tokens > l.burst {
		b.tokens = l.burst
	}
	b.at = now
	if b.tokens < 1 {
		wait := time.Duration((1 - b.tokens) / l.rate * float64(time.Second))
		return false, wait
	}
	b.tokens--
	return true, 0
}

// Lockout implements progressive lockout: after MaxFailures failures the key is
// locked for BaseLock, doubling for every further lock round (capped at 24h).
type Lockout struct {
	mu          sync.Mutex
	MaxFailures int
	BaseLock    time.Duration
	MaxKeys     int // hard cap on tracked keys (default 100000)
	m           map[string]*lockEntry
}

type lockEntry struct {
	failures int
	rounds   int
	until    time.Time
	seen     time.Time
}

// NewLockout creates a lockout tracker (5 failures, 15 minutes by default).
func NewLockout() *Lockout {
	return &Lockout{MaxFailures: 5, BaseLock: 15 * time.Minute, MaxKeys: 100000, m: map[string]*lockEntry{}}
}

// Locked reports whether key is currently locked and for how long.
func (l *Lockout) Locked(key string) (bool, time.Duration) {
	l.mu.Lock()
	defer l.mu.Unlock()
	e, ok := l.m[key]
	if !ok {
		return false, 0
	}
	if d := time.Until(e.until); d > 0 {
		return true, d
	}
	return false, 0
}

// Fail records a failure; it returns true when the key just became locked.
func (l *Lockout) Fail(key string) bool {
	l.mu.Lock()
	defer l.mu.Unlock()
	now := time.Now()
	return l.failLocked(key, now)
}

// evictLocked keeps the map below MaxKeys: expired/idle entries go first, then any entry
// that is not currently locked. Active locks are never evicted.
func (l *Lockout) evictLocked(now time.Time) {
	max := l.MaxKeys
	if max <= 0 || len(l.m) < max {
		return
	}
	for k, e := range l.m {
		if now.After(e.until) && now.Sub(e.seen) > time.Hour {
			delete(l.m, k)
		}
	}
	for k, e := range l.m {
		if len(l.m) < max-max/10 {
			break
		}
		if now.After(e.until) {
			delete(l.m, k)
		}
	}
}

func (l *Lockout) failLocked(key string, now time.Time) bool {
	l.evictLocked(now)
	e, ok := l.m[key]
	if !ok {
		e = &lockEntry{}
		l.m[key] = e
	}
	if now.Sub(e.seen) > 24*time.Hour {
		e.failures, e.rounds = 0, 0
	}
	e.seen = now
	e.failures++
	if e.failures >= l.MaxFailures {
		d := l.BaseLock << min(e.rounds, 6)
		if d > 24*time.Hour {
			d = 24 * time.Hour
		}
		e.until = now.Add(d)
		e.failures = 0
		e.rounds++
		return true
	}
	return false
}

// Reserve atomically checks the lock and, when the key is not locked, counts one attempt
// as a failure up front. Concurrent requests therefore cannot all slip past the check
// before the first failure is recorded. Call Reset on success (or Refund to give the
// attempt back without touching other failures).
func (l *Lockout) Reserve(key string) (bool, time.Duration) {
	l.mu.Lock()
	defer l.mu.Unlock()
	now := time.Now()
	if e, ok := l.m[key]; ok {
		if d := e.until.Sub(now); d > 0 {
			return false, d
		}
	}
	l.failLocked(key, now)
	return true, 0
}

// Refund undoes one Reserve for a key that is neither locked by it nor reset.
func (l *Lockout) Refund(key string) {
	l.mu.Lock()
	defer l.mu.Unlock()
	if e, ok := l.m[key]; ok {
		if e.failures > 0 {
			e.failures--
		}
		if e.failures == 0 && e.rounds == 0 && time.Now().After(e.until) {
			delete(l.m, key)
		}
	}
}

// Len returns the number of tracked keys.
func (l *Lockout) Len() int {
	l.mu.Lock()
	defer l.mu.Unlock()
	return len(l.m)
}

// Reset clears the failure state for key.
func (l *Lockout) Reset(key string) {
	l.mu.Lock()
	defer l.mu.Unlock()
	delete(l.m, key)
}

// ResetMatching clears every key for which match returns true.
func (l *Lockout) ResetMatching(match func(key string) bool) {
	l.mu.Lock()
	defer l.mu.Unlock()
	for k := range l.m {
		if match(k) {
			delete(l.m, k)
		}
	}
}

// SetLimits changes the number of allowed failures and the length of the first lock. Locks that
// are already running keep their end.
func (l *Lockout) SetLimits(maxFailures int, base time.Duration) {
	l.mu.Lock()
	defer l.mu.Unlock()
	l.MaxFailures, l.BaseLock = maxFailures, base
}

// Failures returns how many attempts failed for key within the last day, earlier lock rounds
// included.
func (l *Lockout) Failures(key string) int {
	l.mu.Lock()
	defer l.mu.Unlock()
	e, ok := l.m[key]
	if !ok || time.Since(e.seen) > 24*time.Hour {
		return 0
	}
	return e.failures + e.rounds*l.MaxFailures
}

// Lock is a key that is locked right now.
type Lock struct {
	Key   string
	Until time.Time
}

// Active lists the current locks.
func (l *Lockout) Active() []Lock {
	l.mu.Lock()
	defer l.mu.Unlock()
	now := time.Now()
	var out []Lock
	for k, e := range l.m {
		if e.until.After(now) {
			out = append(out, Lock{k, e.until})
		}
	}
	return out
}
