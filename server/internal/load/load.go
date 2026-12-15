// Package load holds the limits an administrator sets on background processing (metadata,
// thumbnails, hashes, face detection, pre-transcoding): how many jobs run at once, whether the
// programs they start run at low CPU priority, and when processing may run at all. Work somebody
// is waiting for (a thumbnail being viewed, a video being played) is not limited by it.
package load

import (
	"context"
	"errors"
	"fmt"
	"runtime"
	"strconv"
	"strings"
	"sync"
	"sync/atomic"
	"time"
)

// Modes.
const (
	ModeAlways = "always" // process whenever there is work
	ModeWindow = "window" // only between From and To (server time)
	ModePaused = "paused" // not at all until changed
)

// Nice is the priority of background programs with LowPriority on (0 normal, 19 lowest).
const Nice = 15

// Settings is what an administrator stores.
type Settings struct {
	Workers     int    `json:"workers"`     // jobs at once, 1..MaxWorkers()
	LowPriority bool   `json:"lowPriority"` // background programs run with nice
	Mode        string `json:"mode"`
	From        string `json:"from"` // "HH:MM"
	To          string `json:"to"`   // "HH:MM"; earlier than From = over midnight
}

// MaxWorkers is the highest accepted Workers value: the number of CPUs, at least 1.
func MaxWorkers() int { return max(1, runtime.NumCPU()) }

// Defaults returns the settings used until an administrator changes them; workers is the value
// of PHOTORACK_WORKERS (or its default).
func Defaults(workers int) Settings {
	return Settings{Workers: min(max(1, workers), MaxWorkers()), LowPriority: true, Mode: ModeAlways, From: "01:00", To: "07:00"}
}

// Validate checks s and returns it normalised.
func Validate(s Settings) (Settings, error) {
	if s.Workers < 1 || s.Workers > MaxWorkers() {
		return s, fmt.Errorf("workers must be between 1 and %d", MaxWorkers())
	}
	switch s.Mode {
	case ModeAlways, ModeWindow, ModePaused:
	default:
		return s, errors.New("mode must be always, window or paused")
	}
	f, err1 := clock(s.From)
	t, err2 := clock(s.To)
	if err1 != nil || err2 != nil {
		return s, errors.New("from and to must be times such as 01:00")
	}
	if s.Mode == ModeWindow && f == t {
		return s, errors.New("from and to must differ")
	}
	s.From = fmt.Sprintf("%02d:%02d", f/60, f%60)
	s.To = fmt.Sprintf("%02d:%02d", t/60, t%60)
	return s, nil
}

// clock parses "H:MM" or "HH:MM" into minutes after midnight.
func clock(v string) (int, error) {
	h, m, ok := strings.Cut(strings.TrimSpace(v), ":")
	if !ok || len(m) != 2 {
		return 0, errors.New("bad time")
	}
	hh, err1 := strconv.Atoi(h)
	mm, err2 := strconv.Atoi(m)
	if err1 != nil || err2 != nil || hh < 0 || hh > 23 || mm < 0 || mm > 59 {
		return 0, errors.New("bad time")
	}
	return hh*60 + mm, nil
}

// AllowedAt reports whether s lets background work run at t (in t's location).
func (s Settings) AllowedAt(t time.Time) bool {
	switch s.Mode {
	case ModePaused:
		return false
	case ModeWindow:
		f, err1 := clock(s.From)
		to, err2 := clock(s.To)
		if err1 != nil || err2 != nil {
			return true
		}
		now := t.Hour()*60 + t.Minute()
		if f < to {
			return now >= f && now < to
		}
		return now >= f || now < to // over midnight
	}
	return true
}

// Governor is the settings in effect. The zero value allows everything with one worker.
type Governor struct {
	cur  atomic.Pointer[Settings]
	mu   sync.Mutex
	wake chan struct{} // closed and replaced on every change
	now  func() time.Time
}

// New returns a governor with s in effect.
func New(s Settings) *Governor {
	g := &Governor{wake: make(chan struct{}), now: time.Now}
	g.Set(s)
	return g
}

// Set puts s in effect and wakes everything waiting in Wait.
func (g *Governor) Set(s Settings) {
	g.cur.Store(&s)
	niceLevel.Store(map[bool]int32{true: Nice, false: 0}[s.LowPriority])
	g.mu.Lock()
	close(g.wake)
	g.wake = make(chan struct{})
	g.mu.Unlock()
}

// Get returns the settings in effect.
func (g *Governor) Get() Settings {
	if g == nil {
		return Settings{Workers: 1, Mode: ModeAlways}
	}
	if p := g.cur.Load(); p != nil {
		return *p
	}
	return Settings{Workers: 1, Mode: ModeAlways}
}

// Workers is the number of background jobs that may run at once.
func (g *Governor) Workers() int { return max(1, g.Get().Workers) }

// Allowed reports whether background work may run now.
func (g *Governor) Allowed() bool {
	if g == nil {
		return true
	}
	return g.Get().AllowedAt(g.now())
}

// Wait blocks until background work may run; false when ctx ends first.
func (g *Governor) Wait(ctx context.Context) bool {
	for {
		if ctx.Err() != nil {
			return false
		}
		if g.Allowed() {
			return true
		}
		g.mu.Lock()
		ch := g.wake
		g.mu.Unlock()
		t := time.NewTimer(30 * time.Second) // a window opens by the clock, not by a change
		select {
		case <-ctx.Done():
			t.Stop()
			return false
		case <-ch:
		case <-t.C:
		}
		t.Stop()
	}
}

// ---- priority of programs started for background work ----

var niceLevel atomic.Int32

type bgKey struct{}

// Background marks ctx as background work: programs started with it run at low priority when
// that is switched on.
func Background(ctx context.Context) context.Context { return context.WithValue(ctx, bgKey{}, true) }

// NiceFor returns the nice level for a program started with ctx (0 = normal).
func NiceFor(ctx context.Context) int {
	if ctx == nil {
		return 0
	}
	if bg, _ := ctx.Value(bgKey{}).(bool); bg {
		return int(niceLevel.Load())
	}
	return 0
}
