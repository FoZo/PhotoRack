package notify

import (
	"sort"
	"sync"
	"time"
)

// Failed sign-ins are summarised: a guessing attack must not turn into hundreds of messages.
const (
	failWindow   = 10 * time.Minute
	failPerIP    = 3
	failTotal    = 10
	failDelay    = 30 * time.Second // collects what follows the first alarm
	failCooldown = 15 * time.Minute
	failMaxIPs   = 1000
	failMaxUsers = 5
)

type failures struct {
	mu       sync.Mutex
	started  time.Time
	count    int
	ips      map[string]int
	users    map[string]bool
	unknown  bool
	blocked  bool
	pending  bool
	lastSent time.Time
	delay    time.Duration
	cooldown time.Duration
}

func (f *failures) init() {
	f.delay, f.cooldown = failDelay, failCooldown
	f.reset(time.Time{})
}

func (f *failures) reset(now time.Time) {
	f.started, f.count, f.unknown, f.blocked = now, 0, false, false
	f.ips, f.users = map[string]int{}, map[string]bool{}
}

// Failure counts one failed or refused attempt. user is only passed for an existing account:
// people type passwords into the name field, and those must not leave the server.
func (s *Service) Failure(user, ip string, blocked bool) {
	if !s.Wants(GroupFailures) {
		return
	}
	f := &s.fail
	f.mu.Lock()
	defer f.mu.Unlock()
	now := time.Now()
	if !f.pending && now.Sub(f.started) > failWindow {
		f.reset(now)
	}
	f.count++
	if _, ok := f.ips[ip]; ok || len(f.ips) < failMaxIPs {
		f.ips[ip]++
	}
	if user == "" {
		f.unknown = true
	} else if len(f.users) < 100 {
		f.users[user] = true
	}
	f.blocked = f.blocked || blocked
	if f.pending || (!blocked && f.ips[ip] < failPerIP && f.count < failTotal) {
		return
	}
	f.pending = true
	time.AfterFunc(max(f.delay, f.cooldown-now.Sub(f.lastSent)), s.flushFailures)
}

func (s *Service) flushFailures() {
	f := &s.fail
	f.mu.Lock()
	ev := Event{Group: GroupFailures, Action: ActionFailures, Count: f.count, IPs: len(f.ips), Unknown: f.unknown, Blocked: f.blocked, Time: time.Now()}
	for u := range f.users {
		ev.Users = append(ev.Users, u)
	}
	sort.Strings(ev.Users)
	best := 0
	for ip, n := range f.ips {
		if n > best || (n == best && ip < ev.IP) {
			best, ev.IP = n, ip
		}
	}
	f.pending, f.lastSent = false, ev.Time
	f.reset(ev.Time)
	f.mu.Unlock()
	s.Send(ev)
}
