package api

import (
	"net/http"
	"strings"
	"time"

	"photorack/internal/vfs"
)

// Full access (superuser): see docs/ARCHITECTURE.md "Full access (superuser)".

// privateAuditWindow is the minimum time between two private_space_access audit entries
// for the same (session, target user) pair.
const privateAuditWindow = time.Hour

// otherUserOf returns the owner of a real path inside another user's personal space.
func otherUserOf(rel, self string) (string, bool) {
	if !strings.HasPrefix(rel, vfs.UsersRoot+"/") {
		return "", false
	}
	name, _, _ := strings.Cut(rel[len(vfs.UsersRoot)+1:], "/")
	if name == "" || name == self {
		return "", false
	}
	return name, true
}

func (s *Server) nowTime() time.Time {
	if s.now != nil {
		return s.now()
	}
	return time.Now()
}

// notePrivate records that a full-access caller entered or accessed owner's personal space,
// at most once per target user per session per hour.
func (s *Server) notePrivate(r *http.Request, owner string) {
	rq := getReq(r)
	if rq.User == nil || rq.Session == nil || owner == "" || owner == rq.User.Username {
		return
	}
	key := rq.Session.ID + "|" + owner
	now := s.nowTime()
	s.privMu.Lock()
	if s.privSeen == nil {
		s.privSeen = map[string]time.Time{}
	}
	if t, ok := s.privSeen[key]; ok && now.Sub(t) < privateAuditWindow {
		s.privMu.Unlock()
		return
	}
	if len(s.privSeen) > 4096 {
		for k, t := range s.privSeen {
			if now.Sub(t) >= privateAuditWindow {
				delete(s.privSeen, k)
			}
		}
	}
	s.privSeen[key] = now
	s.privMu.Unlock()
	s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "private_space_access", owner, "")
}

// scopeFor returns the listing scope requested by ?scope= ("all" by default). "library"
// is reserved for effective full-access users (403 otherwise).
func scopeFor(r *http.Request, a *vfs.Access) (string, error) {
	switch r.URL.Query().Get("scope") {
	case "personal":
		return "personal", nil
	case "shared":
		return "shared", nil
	case "library":
		if !a.FullAccess {
			return "", errForbidden("full access required")
		}
		return "library", nil
	}
	return "all", nil
}

// metaPrivacy lists the accounts that can see every user's personal space.
func (s *Server) metaPrivacy(w http.ResponseWriter, r *http.Request) error {
	list, err := s.Auth.FullAccessUsers(r.Context())
	if err != nil {
		return err
	}
	out := make([]map[string]any, 0, len(list))
	for _, u := range list {
		out = append(out, map[string]any{"id": u.ID, "username": u.Username, "displayName": u.DisplayName, "active": u.FullAccessActive()})
	}
	writeJSON(w, 200, map[string]any{"fullAccessUsers": out})
	return nil
}
