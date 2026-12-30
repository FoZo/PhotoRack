package api

import (
	"context"
	"encoding/json"
	"fmt"
	"net/http"
	"sort"
	"strings"
	"sync"
	"time"

	"photorack/internal/vfs"
)

// Hub fans out index changes to SSE subscribers.
type Hub struct {
	s    *Server
	mu   sync.Mutex
	subs map[*subscriber]struct{}
}

type subscriber struct {
	userID  int64
	session string
	ip      string
	done    chan struct{} // closed by the hub to terminate the stream
	once    sync.Once
	ch      chan []string // real dirs
	direct  chan []string // already-virtual paths
}

// NewHub creates a hub.
func NewHub(s *Server) *Hub { return &Hub{s: s, subs: map[*subscriber]struct{}{}} }

// Publish announces changes in real directories (ancestors are included).
func (h *Hub) Publish(dirs []string) {
	set := map[string]bool{}
	for _, d := range dirs {
		for i := 0; d != "" && i < 16; i++ {
			set[d] = true
			j := strings.LastIndexByte(d, '/')
			if j < 0 {
				break
			}
			d = d[:j]
		}
	}
	list := make([]string, 0, len(set))
	for d := range set {
		list = append(list, d)
	}
	h.mu.Lock()
	defer h.mu.Unlock()
	for sub := range h.subs {
		select {
		case sub.ch <- list:
		default:
		}
	}
}

func (sub *subscriber) close() { sub.once.Do(func() { close(sub.done) }) }

// CloseSessions terminates the streams that belong to the given (revoked) sessions.
func (h *Hub) CloseSessions(ids ...string) {
	set := map[string]bool{}
	for _, id := range ids {
		set[id] = true
	}
	h.mu.Lock()
	defer h.mu.Unlock()
	for sub := range h.subs {
		if set[sub.session] {
			sub.close()
		}
	}
}

// CloseUser terminates every stream of a user (account disabled or deleted).
func (h *Hub) CloseUser(userID int64) {
	h.mu.Lock()
	defer h.mu.Unlock()
	for sub := range h.subs {
		if sub.userID == userID {
			sub.close()
		}
	}
}

// CloseIPs terminates the streams of the addresses for which match returns true.
func (h *Hub) CloseIPs(match func(ip string) bool) {
	h.mu.Lock()
	defer h.mu.Unlock()
	for sub := range h.subs {
		if match(sub.ip) {
			sub.close()
		}
	}
}

// Stream limits.
const (
	maxStreamsPerUser = 8
	maxStreamsPerIP   = 16
	maxStreamsTotal   = 2000
	maxStreamAge      = time.Hour
)

// NotifyUser sends virtual paths to one user.
func (h *Hub) NotifyUser(userID int64, paths []string) {
	h.mu.Lock()
	defer h.mu.Unlock()
	for sub := range h.subs {
		if sub.userID == userID {
			select {
			case sub.direct <- paths:
			default:
			}
		}
	}
}

func (s *Server) events(w http.ResponseWriter, r *http.Request) error {
	rc := http.NewResponseController(w)
	rq := getReq(r)
	sub := &subscriber{userID: rq.User.ID, ch: make(chan []string, 64), direct: make(chan []string, 16), done: make(chan struct{})}
	if rq.Session != nil {
		sub.session = rq.Session.ID
	}
	sub.ip = ipKey(rq.IP)
	s.Hub.mu.Lock()
	nUser, nIP := 0, 0
	for o := range s.Hub.subs {
		if o.userID == sub.userID {
			nUser++
		}
		if o.ip == sub.ip {
			nIP++
		}
	}
	if len(s.Hub.subs) >= maxStreamsTotal || nUser >= maxStreamsPerUser || nIP >= maxStreamsPerIP {
		s.Hub.mu.Unlock()
		return errTooMany(30 * time.Second)
	}
	s.Hub.subs[sub] = struct{}{}
	s.Hub.mu.Unlock()
	defer func() {
		s.Hub.mu.Lock()
		delete(s.Hub.subs, sub)
		s.Hub.mu.Unlock()
	}()
	rc.SetWriteDeadline(time.Time{})
	h := w.Header()
	h.Set("Content-Type", "text/event-stream")
	h.Set("Cache-Control", "no-cache")
	h.Set("X-Accel-Buffering", "no")
	w.WriteHeader(200)
	fmt.Fprint(w, ": connected\n\n")
	rc.Flush()
	ping := time.NewTicker(25 * time.Second)
	defer ping.Stop()
	maxAge := time.NewTimer(maxStreamAge)
	defer maxAge.Stop()
	var acc *vfs.Access
	accAt := time.Time{}
	pending := map[string]bool{}
	var flush <-chan time.Time
	send := func() {
		if len(pending) == 0 {
			return
		}
		paths := make([]string, 0, len(pending))
		for p := range pending {
			paths = append(paths, p)
		}
		sort.Strings(paths)
		pending = map[string]bool{}
		b, _ := json.Marshal(map[string]any{"paths": paths})
		fmt.Fprintf(w, "event: change\ndata: %s\n\n", b)
		rc.Flush()
	}
	for {
		select {
		case <-r.Context().Done():
			return nil
		case <-s.Quit:
			return nil
		case <-sub.done:
			return nil
		case <-maxAge.C:
			return nil // the client reconnects (and is re-authenticated)
		case <-ping.C:
			if !s.sessionAlive(r.Context(), sub.session, sub.userID) {
				return nil
			}
			fmt.Fprint(w, ": ping\n\n")
			if err := rc.Flush(); err != nil {
				return nil
			}
		case ps := <-sub.direct:
			for _, p := range ps {
				pending[p] = true
			}
			flush = time.After(200 * time.Millisecond)
		case dirs := <-sub.ch:
			if acc == nil || time.Since(accAt) > 20*time.Second {
				u, err := s.Auth.GetUser(r.Context(), rq.User.ID)
				if err != nil {
					return nil
				}
				u.ByPasskey = rq.User.ByPasskey // the access of this session
				if a, err := s.accessFor(r.Context(), u); err == nil {
					acc, accAt = a, time.Now()
				}
			}
			if acc == nil {
				continue
			}
			for _, d := range dirs {
				if !acc.Reach(d) {
					continue
				}
				if vp, ok := acc.VirtualFor(d); ok {
					pending[vp] = true
				}
			}
			flush = time.After(200 * time.Millisecond)
		case <-flush:
			flush = nil
			send()
		}
	}
}

// sessionAlive re-checks that the session of a long-lived stream still exists and its user
// is still enabled.
func (s *Server) sessionAlive(ctx context.Context, session string, userID int64) bool {
	if session != "" {
		var one int
		if s.DB.R.QueryRowContext(ctx, `SELECT 1 FROM sessions WHERE id=?`, session).Scan(&one) != nil {
			return false
		}
	}
	u, err := s.Auth.GetUser(ctx, userID)
	return err == nil && !u.Disabled
}
