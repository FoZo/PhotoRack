package api

import (
	"context"
	"database/sql"
	"net/http"
	"strconv"
	"strings"
	"time"
	"unicode/utf8"

	"github.com/go-chi/chi/v5"

	"photorack/internal/db"
	"photorack/internal/vfs"
)

type groupRef struct {
	ID   int64  `json:"id"`
	Name string `json:"name"`
}

type groupJSON struct {
	ID          int64         `json:"id"`
	Name        string        `json:"name"`
	Builtin     bool          `json:"builtin"`
	MemberCount int           `json:"memberCount"`
	Members     []userRefJSON `json:"members"`
}

// explicitGroups lists the non-builtin groups of a user.
func (s *Server) explicitGroups(ctx context.Context, uid int64) []groupRef {
	out := []groupRef{}
	rows, err := s.DB.R.QueryContext(ctx, `SELECT g.id, g.name FROM group_members m JOIN user_groups g ON g.id=m.group_id WHERE m.user_id=? AND g.builtin=0 ORDER BY g.name COLLATE NOCASE`, uid)
	if err != nil {
		return out
	}
	defer rows.Close()
	for rows.Next() {
		var g groupRef
		if rows.Scan(&g.ID, &g.Name) == nil {
			out = append(out, g)
		}
	}
	return out
}

func (s *Server) loadGroups(ctx context.Context, only int64) ([]groupJSON, error) {
	q := `SELECT id, name, builtin FROM user_groups`
	var args []any
	if only > 0 {
		q += ` WHERE id=?`
		args = append(args, only)
	}
	rows, err := s.DB.R.QueryContext(ctx, q+` ORDER BY builtin DESC, name COLLATE NOCASE`, args...)
	if err != nil {
		return nil, err
	}
	var out []groupJSON
	for rows.Next() {
		var g groupJSON
		var b int
		if err := rows.Scan(&g.ID, &g.Name, &b); err != nil {
			rows.Close()
			return nil, err
		}
		g.Builtin, g.Members = b != 0, []userRefJSON{}
		out = append(out, g)
	}
	rows.Close()
	for i := range out {
		g := &out[i]
		if g.Builtin {
			s.DB.R.QueryRowContext(ctx, `SELECT COUNT(*) FROM users`).Scan(&g.MemberCount)
			continue
		}
		mr, err := s.DB.R.QueryContext(ctx, `SELECT u.id, u.username, u.display_name FROM group_members m JOIN users u ON u.id=m.user_id WHERE m.group_id=? ORDER BY u.username`, g.ID)
		if err != nil {
			return nil, err
		}
		for mr.Next() {
			var p userRefJSON
			if mr.Scan(&p.ID, &p.Username, &p.DisplayName) == nil {
				g.Members = append(g.Members, p)
			}
		}
		mr.Close()
		g.MemberCount = len(g.Members)
	}
	return out, nil
}

func validGroupName(n string) (string, error) {
	n = strings.TrimSpace(n)
	if n == "" || utf8.RuneCountInString(n) > 64 || strings.ContainsAny(n, "\x00\r\n") {
		return "", errBad("group name must be 1 to 64 characters")
	}
	return n, nil
}

// checkUserIDs verifies that all ids are existing users and returns them de-duplicated.
func (s *Server) checkUserIDs(ctx context.Context, ids []int64) ([]int64, error) {
	seen := map[int64]bool{}
	var out []int64
	for _, id := range ids {
		if seen[id] {
			continue
		}
		seen[id] = true
		var x int64
		if s.DB.R.QueryRowContext(ctx, `SELECT id FROM users WHERE id=?`, id).Scan(&x) != nil {
			return nil, errBad("unknown user id")
		}
		out = append(out, id)
	}
	return out, nil
}

func setMembers(ctx context.Context, tx *sql.Tx, gid int64, ids []int64) error {
	if _, err := tx.ExecContext(ctx, `DELETE FROM group_members WHERE group_id=?`, gid); err != nil {
		return err
	}
	for _, id := range ids {
		if _, err := tx.ExecContext(ctx, `INSERT INTO group_members(group_id,user_id) VALUES(?,?)`, gid, id); err != nil {
			return err
		}
	}
	return nil
}

func (s *Server) adminGroupsList(w http.ResponseWriter, r *http.Request) error {
	gs, err := s.loadGroups(r.Context(), 0)
	if err != nil {
		return err
	}
	writeJSON(w, 200, gs)
	return nil
}

func (s *Server) adminGroupsCreate(w http.ResponseWriter, r *http.Request) error {
	var in struct {
		Name      string  `json:"name"`
		MemberIDs []int64 `json:"memberIds"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	name, err := validGroupName(in.Name)
	if err != nil {
		return err
	}
	ids, err := s.checkUserIDs(r.Context(), in.MemberIDs)
	if err != nil {
		return err
	}
	var gid int64
	err = s.DB.Tx(r.Context(), func(tx *sql.Tx) error {
		res, e := tx.ExecContext(r.Context(), `INSERT INTO user_groups(name,builtin,created_at) VALUES(?,0,?)`, name, time.Now().Unix())
		if e != nil {
			return e
		}
		gid, _ = res.LastInsertId()
		return setMembers(r.Context(), tx, gid, ids)
	})
	if err != nil {
		if strings.Contains(err.Error(), "UNIQUE") {
			return errConflict("a group with this name already exists")
		}
		return err
	}
	s.invalidateACL()
	rq := getReq(r)
	s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "admin_group_create", name, "")
	gs, err := s.loadGroups(r.Context(), gid)
	if err != nil || len(gs) == 0 {
		return err
	}
	writeJSON(w, 201, gs[0])
	return nil
}

func groupParam(r *http.Request) (int64, error) {
	id, err := strconv.ParseInt(chi.URLParam(r, "id"), 10, 64)
	if err != nil {
		return 0, errNotFound()
	}
	return id, nil
}

func (s *Server) adminGroupsPatch(w http.ResponseWriter, r *http.Request) error {
	id, err := groupParam(r)
	if err != nil {
		return err
	}
	var builtin int
	if s.DB.R.QueryRowContext(r.Context(), `SELECT builtin FROM user_groups WHERE id=?`, id).Scan(&builtin) != nil {
		return errNotFound()
	}
	if builtin != 0 {
		return errBad("the builtin group cannot be modified")
	}
	m, err := decodeRaw(w, r)
	if err != nil {
		return err
	}
	var name string
	hasName := false
	if v, ok := m["name"]; ok {
		var n string
		if jsonUnmarshal(v, &n) != nil {
			return errBad("invalid name")
		}
		if name, err = validGroupName(n); err != nil {
			return err
		}
		hasName = true
	}
	var ids []int64
	hasMembers := false
	if v, ok := m["memberIds"]; ok {
		var raw []int64
		if jsonUnmarshal(v, &raw) != nil {
			return errBad("memberIds must be an array of ids")
		}
		if ids, err = s.checkUserIDs(r.Context(), raw); err != nil {
			return err
		}
		hasMembers = true
	}
	err = s.DB.Tx(r.Context(), func(tx *sql.Tx) error {
		if hasName {
			if _, e := tx.ExecContext(r.Context(), `UPDATE user_groups SET name=? WHERE id=?`, name, id); e != nil {
				return e
			}
		}
		if hasMembers {
			return setMembers(r.Context(), tx, id, ids)
		}
		return nil
	})
	if err != nil {
		if strings.Contains(err.Error(), "UNIQUE") {
			return errConflict("a group with this name already exists")
		}
		return err
	}
	s.invalidateACL()
	s.Hub.NotifyAll([]string{"/", "/with-me", "/shared"})
	rq := getReq(r)
	s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "admin_group_update", strconv.FormatInt(id, 10), "")
	gs, err := s.loadGroups(r.Context(), id)
	if err != nil || len(gs) == 0 {
		return err
	}
	writeJSON(w, 200, gs[0])
	return nil
}

func (s *Server) adminGroupsDelete(w http.ResponseWriter, r *http.Request) error {
	id, err := groupParam(r)
	if err != nil {
		return err
	}
	var builtin int
	if s.DB.R.QueryRowContext(r.Context(), `SELECT builtin FROM user_groups WHERE id=?`, id).Scan(&builtin) != nil {
		return errNotFound()
	}
	if builtin != 0 {
		return errBad("the builtin group cannot be deleted")
	}
	// Rules, shares and album shares of the group go away through the trigger / ON DELETE CASCADE.
	if _, err := s.DB.W.ExecContext(r.Context(), `DELETE FROM user_groups WHERE id=?`, id); err != nil {
		return err
	}
	s.invalidateACL()
	s.Hub.NotifyAll([]string{"/", "/with-me", "/shared"})
	rq := getReq(r)
	s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "admin_group_delete", strconv.FormatInt(id, 10), "")
	w.WriteHeader(204)
	return nil
}

func (s *Server) groupsLookup(w http.ResponseWriter, r *http.Request) error {
	q := strings.ToLower(strings.TrimSpace(r.URL.Query().Get("q")))
	rows, err := s.DB.R.QueryContext(r.Context(), `SELECT id, name FROM user_groups ORDER BY builtin DESC, name COLLATE NOCASE`)
	if err != nil {
		return err
	}
	defer rows.Close()
	out := []groupRef{}
	for rows.Next() {
		var g groupRef
		if err := rows.Scan(&g.ID, &g.Name); err != nil {
			return err
		}
		if q == "" || strings.Contains(strings.ToLower(g.Name), q) {
			out = append(out, g)
		}
	}
	writeJSON(w, 200, out)
	return rows.Err()
}

// setUserGroups replaces the explicit groups of a user (Everyone is implicit and ignored).
func (s *Server) setUserGroups(ctx context.Context, uid int64, gids []int64) error {
	var valid []int64
	seen := map[int64]bool{}
	for _, g := range gids {
		if g == vfs.EveryoneGroupID || seen[g] {
			continue
		}
		seen[g] = true
		var x int64
		if s.DB.R.QueryRowContext(ctx, `SELECT id FROM user_groups WHERE id=?`, g).Scan(&x) != nil {
			return errBad("unknown group id")
		}
		valid = append(valid, g)
	}
	err := s.DB.Tx(ctx, func(tx *sql.Tx) error {
		if _, e := tx.ExecContext(ctx, `DELETE FROM group_members WHERE user_id=?`, uid); e != nil {
			return e
		}
		for _, g := range valid {
			if _, e := tx.ExecContext(ctx, `INSERT INTO group_members(group_id,user_id) VALUES(?,?)`, g, uid); e != nil {
				return e
			}
		}
		return nil
	})
	if err == nil {
		s.invalidateACL()
		s.Hub.NotifyUser(uid, []string{"/", "/with-me", "/shared"})
	}
	return err
}

var _ = db.Placeholders
