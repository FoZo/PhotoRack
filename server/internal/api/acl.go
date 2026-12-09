package api

import (
	"context"
	"database/sql"
	"net/http"
	"strconv"
	"strings"

	"photorack/internal/vfs"
)

type aclSubject struct {
	Type string `json:"type"`
	ID   int64  `json:"id"`
	Name string `json:"name,omitempty"`
}

type aclEntry struct {
	ID      int64      `json:"id"`
	Path    string     `json:"path"`
	Subject aclSubject `json:"subject"`
	Rights  []string   `json:"rights"`
	Missing bool       `json:"missing"`
}

// NotifyAll sends already-virtual paths to every connected client.
func (h *Hub) NotifyAll(paths []string) {
	h.mu.Lock()
	defer h.mu.Unlock()
	for sub := range h.subs {
		select {
		case sub.direct <- paths:
		default:
		}
	}
}

// loadACL returns the rules sorted by path; onlyRel restricts to one folder.
func (s *Server) loadACL(ctx context.Context, onlyRel string) ([]aclEntry, error) {
	q := `SELECT r.id, r.path, r.subject_type, r.subject_id, r.rights,
		CASE r.subject_type WHEN 'user' THEN COALESCE((SELECT username FROM users WHERE id=r.subject_id),'') ELSE COALESCE((SELECT name FROM user_groups WHERE id=r.subject_id),'') END
		FROM shared_rules r`
	var args []any
	if onlyRel != "" {
		q += ` WHERE r.path=?`
		args = append(args, onlyRel)
	}
	rows, err := s.DB.R.QueryContext(ctx, q+` ORDER BY r.path, r.subject_type, 6, r.subject_id`, args...)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	_, missing, err := s.ruleSet(ctx)
	if err != nil {
		return nil, err
	}
	out := []aclEntry{}
	for rows.Next() {
		var e aclEntry
		var rel string
		var rt int
		if err := rows.Scan(&e.ID, &rel, &e.Subject.Type, &e.Subject.ID, &rt, &e.Subject.Name); err != nil {
			return nil, err
		}
		e.Path, e.Rights, e.Missing = "/"+rel, vfs.Rights(rt).Names(), missing[rel]
		out = append(out, e)
	}
	return out, rows.Err()
}

type aclIn struct {
	Path    string     `json:"path"`
	Subject aclSubject `json:"subject"`
	Rights  []string   `json:"rights"`
}

type aclRow struct {
	rel     string
	typ     string
	subject int64
	rights  vfs.Rights
}

func sharedRel(vpath string) (string, error) {
	cp, err := vfs.CleanVirtual(vpath)
	if err != nil || (cp != "/shared" && !strings.HasPrefix(cp, "/shared/")) {
		return "", errBad("path must be /shared or a folder below it")
	}
	return cp[1:], nil
}

func (s *Server) parseACL(ctx context.Context, in []aclIn, forceRel string) ([]aclRow, error) {
	var out []aclRow
	seen := map[string]bool{}
	for _, x := range in {
		rel := forceRel
		if rel == "" {
			var err error
			if rel, err = sharedRel(x.Path); err != nil {
				return nil, err
			}
		}
		rights, err := vfs.ParseRights(x.Rights)
		if err != nil {
			return nil, errBad("unknown right")
		}
		switch x.Subject.Type {
		case "user":
			var id int64
			if s.DB.R.QueryRowContext(ctx, `SELECT id FROM users WHERE id=?`, x.Subject.ID).Scan(&id) != nil {
				return nil, errBad("unknown user subject")
			}
		case "group":
			var id int64
			if s.DB.R.QueryRowContext(ctx, `SELECT id FROM user_groups WHERE id=?`, x.Subject.ID).Scan(&id) != nil {
				return nil, errBad("unknown group subject")
			}
		default:
			return nil, errBad("subject type must be user or group")
		}
		k := rel + "|" + x.Subject.Type + "|" + itoa64(x.Subject.ID)
		if seen[k] {
			return nil, errBad("duplicate entry")
		}
		seen[k] = true
		out = append(out, aclRow{rel, x.Subject.Type, x.Subject.ID, rights})
	}
	return out, nil
}

func itoa64(n int64) string { return strconv.FormatInt(n, 10) }

func insertRules(ctx context.Context, tx *sql.Tx, rows []aclRow) error {
	for _, x := range rows {
		if _, err := tx.ExecContext(ctx, `INSERT INTO shared_rules(path,subject_type,subject_id,rights) VALUES(?,?,?,?)`, x.rel, x.typ, x.subject, int(x.rights)); err != nil {
			return err
		}
	}
	return nil
}

func (s *Server) adminACLGet(w http.ResponseWriter, r *http.Request) error {
	rel := ""
	if p := r.URL.Query().Get("path"); p != "" {
		var err error
		if rel, err = sharedRel(p); err != nil {
			return err
		}
	}
	list, err := s.loadACL(r.Context(), rel)
	if err != nil {
		return err
	}
	writeJSON(w, 200, map[string]any{"entries": list})
	return nil
}

func (s *Server) aclChanged(r *http.Request, action, target string) {
	s.invalidateACL()
	rq := getReq(r)
	s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, action, target, "")
	s.Hub.NotifyAll([]string{"/", "/shared"})
	s.Hub.Publish([]string{vfs.SharedRoot})
}

func (s *Server) adminACLPut(w http.ResponseWriter, r *http.Request) error {
	var in struct {
		Entries []aclIn `json:"entries"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	rows, err := s.parseACL(r.Context(), in.Entries, "")
	if err != nil {
		return err
	}
	err = s.DB.Tx(r.Context(), func(tx *sql.Tx) error {
		if _, err := tx.ExecContext(r.Context(), `DELETE FROM shared_rules`); err != nil {
			return err
		}
		return insertRules(r.Context(), tx, rows)
	})
	if err != nil {
		return err
	}
	s.aclChanged(r, "admin_acl_update", "")
	list, err := s.loadACL(r.Context(), "")
	if err != nil {
		return err
	}
	writeJSON(w, 200, map[string]any{"entries": list})
	return nil
}

func (s *Server) adminACLFolderPut(w http.ResponseWriter, r *http.Request) error {
	var in struct {
		Path    string  `json:"path"`
		Entries []aclIn `json:"entries"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	rel, err := sharedRel(in.Path)
	if err != nil {
		return err
	}
	rows, err := s.parseACL(r.Context(), in.Entries, rel)
	if err != nil {
		return err
	}
	err = s.DB.Tx(r.Context(), func(tx *sql.Tx) error {
		if _, err := tx.ExecContext(r.Context(), `DELETE FROM shared_rules WHERE path=?`, rel); err != nil {
			return err
		}
		return insertRules(r.Context(), tx, rows)
	})
	if err != nil {
		return err
	}
	s.aclChanged(r, "admin_acl_folder_update", rel)
	list, err := s.loadACL(r.Context(), rel)
	if err != nil {
		return err
	}
	writeJSON(w, 200, map[string]any{"entries": list})
	return nil
}

func (s *Server) adminACLEffective(w http.ResponseWriter, r *http.Request) error {
	rel, err := sharedRel(r.URL.Query().Get("path"))
	if err != nil {
		return err
	}
	ctx := r.Context()
	users, err := s.Auth.ListUsers(ctx)
	if err != nil {
		return err
	}
	groupNames := map[int64]string{}
	if gs, err := s.loadGroups(ctx, 0); err == nil {
		for _, g := range gs {
			groupNames[g.ID] = g.Name
		}
	}
	userNames := map[int64]string{}
	for _, u := range users {
		userNames[u.ID] = u.Username
	}
	out := []map[string]any{}
	for _, u := range users {
		if u.Disabled {
			continue
		}
		a, err := s.accessFor(ctx, u)
		if err != nil {
			return err
		}
		var rights vfs.Rights
		var source any
		if u.IsAdmin {
			rights = vfs.RAll
		} else {
			rt, rule, ok := a.Rules.Resolve(u.ID, a.Groups, rel)
			rights = rt
			if ok {
				name := groupNames[rule.Subject]
				if rule.Type == vfs.SubjectUser {
					name = userNames[rule.Subject]
				}
				source = map[string]any{"path": "/" + rule.Path, "subject": aclSubject{Type: rule.Type.String(), ID: rule.Subject, Name: name}}
			}
		}
		out = append(out, map[string]any{"id": u.ID, "username": u.Username, "displayName": u.DisplayName, "rights": rights.Names(),
			"traverseOnly": rights == 0 && a.Traverse(rel), "source": source})
	}
	writeJSON(w, 200, map[string]any{"path": "/" + rel, "users": out})
	return nil
}
