package api

import (
	"database/sql"
	"net/http"
	"os"
	"strconv"
	"strings"
	"time"

	"github.com/go-chi/chi/v5"

	"photorack/internal/auth"
	"photorack/internal/vfs"
)

type userRefJSON struct {
	ID          int64  `json:"id"`
	Username    string `json:"username"`
	DisplayName string `json:"displayName"`
}

func (s *Server) usersLookup(w http.ResponseWriter, r *http.Request) error {
	q := strings.TrimSpace(r.URL.Query().Get("q"))
	if len([]rune(q)) < 2 {
		return errBad("q must have at least 2 characters")
	}
	list, err := s.Auth.LookupUsers(r.Context(), q, getReq(r).User.ID)
	if err != nil {
		return err
	}
	out := []userRefJSON{}
	for _, u := range list {
		out = append(out, userRefJSON{u.ID, u.Username, u.DisplayName})
	}
	writeJSON(w, 200, out)
	return nil
}

type shareOutJSON struct {
	ID           int64        `json:"id"`
	Path         string       `json:"path"`
	Rights       []string     `json:"rights"`
	CreatedAt    string       `json:"createdAt"`
	GranteeType  string       `json:"granteeType"`
	Grantee      *userRefJSON `json:"grantee"`
	GranteeGroup *groupRef    `json:"granteeGroup"`
}

const shareSelect = `SELECT sh.id, sh.path, sh.rights, sh.created_at, COALESCE(u.id,0), COALESCE(u.username,''), COALESCE(u.display_name,''), COALESCE(g.id,0), COALESCE(g.name,'')
	FROM shares sh LEFT JOIN users u ON u.id=sh.grantee_user_id LEFT JOIN user_groups g ON g.id=sh.grantee_group_id`

func (s *Server) scanShare(a *vfs.Access, sc interface{ Scan(...any) error }) (*shareOutJSON, error) {
	var o shareOutJSON
	var rel string
	var rt int
	var created int64
	var u userRefJSON
	var g groupRef
	if err := sc.Scan(&o.ID, &rel, &rt, &created, &u.ID, &u.Username, &u.DisplayName, &g.ID, &g.Name); err != nil {
		return nil, err
	}
	vp, ok := a.VirtualFor(rel)
	if !ok {
		vp = "/" + rel
	}
	o.Path, o.Rights, o.CreatedAt = vp, vfs.Rights(rt).Names(), rfc3339(time.Unix(created, 0))
	if g.ID != 0 {
		o.GranteeType, o.GranteeGroup = "group", &g
	} else {
		o.GranteeType, o.Grantee = "user", &u
	}
	return &o, nil
}

func (s *Server) sharesList(w http.ResponseWriter, r *http.Request) error {
	a, err := s.access(r)
	if err != nil {
		return err
	}
	rows, err := s.DB.R.QueryContext(r.Context(), shareSelect+` WHERE sh.owner_id=? ORDER BY sh.id`, getReq(r).User.ID)
	if err != nil {
		return err
	}
	defer rows.Close()
	out := []*shareOutJSON{}
	for rows.Next() {
		o, err := s.scanShare(a, rows)
		if err != nil {
			return err
		}
		out = append(out, o)
	}
	writeJSON(w, 200, out)
	return rows.Err()
}

// parseShareRights validates a rights array for a received share: must include read,
// and share is never grantable.
func parseShareRights(names []string) (vfs.Rights, error) {
	r, err := vfs.ParseRights(names)
	if err != nil {
		return 0, errBad("unknown right")
	}
	if r&vfs.RShare != 0 {
		return 0, errBad("the share right cannot be granted")
	}
	if !r.Has(vfs.RRead) {
		return 0, errBad("rights must include read")
	}
	return r, nil
}

func (s *Server) sharesCreate(w http.ResponseWriter, r *http.Request) error {
	var in struct {
		Path     string   `json:"path"`
		Username *string  `json:"username"`
		GroupID  *int64   `json:"groupId"`
		Rights   []string `json:"rights"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	if (in.Username == nil) == (in.GroupID == nil) {
		return errBad("exactly one of username or groupId is required")
	}
	rights, err := parseShareRights(in.Rights)
	if err != nil {
		return err
	}
	rq := getReq(r)
	a, err := s.access(r)
	if err != nil {
		return err
	}
	t, abs, err := s.resolve(a, in.Path)
	if err != nil {
		return err
	}
	if t.Kind != vfs.KindPersonal || t.Rel == t.Root {
		return errBad("only sub-folders of /personal can be shared")
	}
	if st, err := os.Stat(abs); err != nil || !st.IsDir() {
		return errBad("path is not a folder")
	}
	if s.vaultTouches(t.Rel) {
		return errConflict("a vault, or a folder containing one, cannot be shared")
	}
	var granteeUser, granteeGroup any
	var notify func()
	var label string
	var to []int64 // who gets a notification in their inbox
	if in.Username != nil {
		g, err := s.Auth.GetUserByName(r.Context(), strings.ToLower(*in.Username))
		if err != nil || g.Disabled || g.ID == rq.User.ID {
			return errBad("unknown user")
		}
		granteeUser, label = g.ID, g.Username
		to = []int64{g.ID}
		notify = func() { s.Hub.NotifyUser(g.ID, []string{"/", "/with-me"}) }
	} else {
		var name string
		if s.DB.R.QueryRowContext(r.Context(), `SELECT name FROM user_groups WHERE id=?`, *in.GroupID).Scan(&name) != nil {
			return errBad("unknown group")
		}
		granteeGroup, label = *in.GroupID, "group:"+name
		to = s.groupUserIDs(r.Context(), *in.GroupID, rq.User.ID)
		notify = func() { s.Hub.NotifyAll([]string{"/", "/with-me"}) }
	}
	col := "grantee_user_id"
	val := granteeUser
	if granteeGroup != nil {
		col, val = "grantee_group_id", granteeGroup
	}
	var id int64
	status := 201
	err = s.DB.Tx(r.Context(), func(tx *sql.Tx) error {
		e := tx.QueryRowContext(r.Context(), `SELECT id FROM shares WHERE owner_id=? AND `+col+`=? AND path=?`, rq.User.ID, val, t.Rel).Scan(&id)
		if e == nil {
			status = 200
			_, e = tx.ExecContext(r.Context(), `UPDATE shares SET rights=? WHERE id=?`, int(rights), id)
			return e
		}
		if e != sql.ErrNoRows {
			return e
		}
		res, e := tx.ExecContext(r.Context(), `INSERT INTO shares(owner_id,`+col+`,path,rights,created_at) VALUES(?,?,?,?,?)`, rq.User.ID, val, t.Rel, int(rights), time.Now().Unix())
		if e != nil {
			return e
		}
		id, _ = res.LastInsertId()
		return nil
	})
	if err != nil {
		return err
	}
	s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "share_create", t.Rel, label+":"+strings.Join(rights.Names(), ","))
	notify()
	if status == 201 {
		s.inboxAdd(r.Context(), to, inboxShare, "", 1, map[string]any{"by": displayName(rq.User.Username, rq.User.DisplayName), "name": t.Rel[strings.LastIndex(t.Rel, "/")+1:]})
	}
	return s.writeShare(w, r, a, id, status)
}

func (s *Server) writeShare(w http.ResponseWriter, r *http.Request, a *vfs.Access, id int64, status int) error {
	o, err := s.scanShare(a, s.DB.R.QueryRowContext(r.Context(), shareSelect+` WHERE sh.id=?`, id))
	if err != nil {
		return errNotFound()
	}
	writeJSON(w, status, o)
	return nil
}

func (s *Server) ownShare(r *http.Request) (id int64, notify func(), err error) {
	id, err = strconv.ParseInt(chi.URLParam(r, "id"), 10, 64)
	if err != nil {
		return 0, nil, errNotFound()
	}
	var gu, gg sql.NullInt64
	err = s.DB.R.QueryRowContext(r.Context(), `SELECT grantee_user_id, grantee_group_id FROM shares WHERE id=? AND owner_id=?`, id, getReq(r).User.ID).Scan(&gu, &gg)
	if err != nil {
		return 0, nil, errNotFound()
	}
	notify = func() {
		if gu.Valid {
			s.Hub.NotifyUser(gu.Int64, []string{"/", "/with-me"})
		} else {
			s.Hub.NotifyAll([]string{"/", "/with-me"})
		}
	}
	return id, notify, nil
}

func (s *Server) sharesPatch(w http.ResponseWriter, r *http.Request) error {
	id, notify, err := s.ownShare(r)
	if err != nil {
		return err
	}
	var in struct {
		Rights []string `json:"rights"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	rights, err := parseShareRights(in.Rights)
	if err != nil {
		return err
	}
	if _, err := s.DB.W.ExecContext(r.Context(), `UPDATE shares SET rights=? WHERE id=?`, int(rights), id); err != nil {
		return err
	}
	rq := getReq(r)
	s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "share_update", strconv.FormatInt(id, 10), strings.Join(rights.Names(), ","))
	notify()
	a, err := s.access(r)
	if err != nil {
		return err
	}
	return s.writeShare(w, r, a, id, 200)
}

func (s *Server) sharesDelete(w http.ResponseWriter, r *http.Request) error {
	id, notify, err := s.ownShare(r)
	if err != nil {
		return err
	}
	if _, err := s.DB.W.ExecContext(r.Context(), `DELETE FROM shares WHERE id=?`, id); err != nil {
		return err
	}
	rq := getReq(r)
	s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "share_delete", strconv.FormatInt(id, 10), "")
	notify()
	w.WriteHeader(204)
	return nil
}

func (s *Server) sharesReceived(w http.ResponseWriter, r *http.Request) error {
	a, err := s.access(r)
	if err != nil {
		return err
	}
	out := []map[string]any{}
	for _, rc := range a.Received {
		var o userRefJSON
		if s.DB.R.QueryRowContext(r.Context(), `SELECT o.id, o.username, o.display_name FROM users o WHERE o.username=?`, rc.OwnerName).Scan(&o.ID, &o.Username, &o.DisplayName) != nil {
			continue
		}
		var via any
		if rc.ViaGroupID != 0 {
			via = groupRef{ID: rc.ViaGroupID, Name: rc.ViaGroup}
		}
		out = append(out, map[string]any{"id": rc.ID, "name": rc.Rel[strings.LastIndexByte(rc.Rel, '/')+1:], "owner": o,
			"rights": rc.Rights.Object(), "permission": rc.Rights.Summary(), "path": "/with-me/" + strconv.FormatInt(rc.ID, 10), "viaGroup": via})
	}
	writeJSON(w, 200, out)
	return nil
}

// ---- public links (management) ----

type linkRow struct {
	ID       int64
	OwnerID  int64
	Token    string
	Path     string // real path; empty for album links
	AlbumID  int64  // 0 for path links
	Expires  *int64
	PwHash   *string
	Download bool
	Created  int64
	Views    int64
}

func (s *Server) linkOut(a *vfs.Access, l *linkRow) map[string]any {
	var vp any
	var album any
	if l.AlbumID != 0 {
		album = l.AlbumID
	} else if v, ok := a.VirtualFor(l.Path); ok {
		vp = v
	} else {
		vp = "/" + l.Path
	}
	var exp any
	if l.Expires != nil {
		exp = rfc3339(time.Unix(*l.Expires, 0))
	}
	return map[string]any{"id": l.ID, "path": vp, "albumId": album, "token": l.Token, "url": s.Cfg.BaseURL + "/s/" + l.Token, "expiresAt": exp,
		"hasPassword": l.PwHash != nil, "allowDownload": l.Download, "createdAt": rfc3339(time.Unix(l.Created, 0)), "views": l.Views}
}

const linkCols = `id,owner_id,token,COALESCE(path,''),COALESCE(album_id,0),expires_at,password_hash,allow_download,created_at,views`

func scanLink(sc interface{ Scan(...any) error }) (*linkRow, error) {
	var l linkRow
	var d int
	if err := sc.Scan(&l.ID, &l.OwnerID, &l.Token, &l.Path, &l.AlbumID, &l.Expires, &l.PwHash, &d, &l.Created, &l.Views); err != nil {
		return nil, err
	}
	l.Download = d != 0
	return &l, nil
}

func (s *Server) linksList(w http.ResponseWriter, r *http.Request) error {
	a, err := s.access(r)
	if err != nil {
		return err
	}
	rows, err := s.DB.R.QueryContext(r.Context(), `SELECT `+linkCols+` FROM links WHERE owner_id=? ORDER BY id`, getReq(r).User.ID)
	if err != nil {
		return err
	}
	defer rows.Close()
	out := []map[string]any{}
	for rows.Next() {
		l, err := scanLink(rows)
		if err != nil {
			return err
		}
		out = append(out, s.linkOut(a, l))
	}
	writeJSON(w, 200, out)
	return rows.Err()
}

func parseExpiry(raw []byte) (*int64, error) {
	if string(raw) == "null" {
		return nil, nil
	}
	var s string
	if err := jsonUnmarshal(raw, &s); err != nil {
		return nil, errBad("expiresAt must be an RFC 3339 string or null")
	}
	if s == "" {
		return nil, nil
	}
	t, err := time.Parse(time.RFC3339, s)
	if err != nil {
		return nil, errBad("expiresAt must be an RFC 3339 string")
	}
	if t.Before(time.Now()) {
		return nil, errBad("expiresAt is in the past")
	}
	v := t.Unix()
	return &v, nil
}

func (s *Server) linksCreate(w http.ResponseWriter, r *http.Request) error {
	m, err := decodeRaw(w, r)
	if err != nil {
		return err
	}
	var p string
	hasPath := len(m["path"]) > 0 && string(m["path"]) != "null"
	hasAlbum := len(m["albumId"]) > 0 && string(m["albumId"]) != "null"
	if hasPath == hasAlbum {
		return errBad("exactly one of path or albumId is required")
	}
	rq := getReq(r)
	a, err := s.access(r)
	if err != nil {
		return err
	}
	var linkPath, linkAlbum any
	logTarget := ""
	if hasAlbum {
		var aid int64
		if jsonUnmarshal(m["albumId"], &aid) != nil || aid <= 0 {
			return errBad("albumId must be a number")
		}
		var owner int64
		if s.DB.R.QueryRowContext(r.Context(), `SELECT owner_id FROM albums WHERE id=?`, aid).Scan(&owner) != nil || owner != rq.User.ID {
			return errNotFound()
		}
		linkAlbum, logTarget = aid, "album:"+strconv.FormatInt(aid, 10)
	} else {
		if jsonUnmarshal(m["path"], &p) != nil {
			return errBad("path required")
		}
		t, abs, err := s.resolve(a, p)
		if err != nil {
			return err
		}
		if t.IsVirtualNode() || t.Kind == vfs.KindReceived || !a.RightsFor(t.Rel).Has(vfs.RShare) {
			return errForbidden("this location cannot be shared by link")
		}
		if _, err := os.Stat(abs); err != nil {
			return errNotFound()
		}
		if a.ContainsDenied(t.Rel) {
			return errForbidden("folder contains items you cannot access")
		}
		if s.vaultTouches(t.Rel) {
			return errConflict("a vault, or a folder containing one, cannot be shared by link")
		}
		linkPath, logTarget = t.Rel, t.Rel
	}
	var exp *int64
	if v, ok := m["expiresAt"]; ok {
		if exp, err = parseExpiry(v); err != nil {
			return err
		}
	}
	var pwHash any
	if v, ok := m["password"]; ok {
		var pw string
		if jsonUnmarshal(v, &pw) != nil {
			return errBad("password must be a string")
		}
		if pw != "" {
			if len(pw) < 4 || len(pw) > auth.MaxPasswordLength {
				return errBad("link password must be 4 to 256 characters")
			}
			h, err := auth.HashPassword(pw)
			if err != nil {
				return err
			}
			pwHash = h
		}
	}
	allow := true
	if v, ok := m["allowDownload"]; ok {
		if jsonUnmarshal(v, &allow) != nil {
			return errBad("allowDownload must be boolean")
		}
	}
	token := auth.RandomToken(32)
	res, err := s.DB.W.ExecContext(r.Context(), `INSERT INTO links(owner_id,token,path,album_id,expires_at,password_hash,allow_download,created_at) VALUES(?,?,?,?,?,?,?,?)`,
		rq.User.ID, token, linkPath, linkAlbum, exp, pwHash, b2i(allow), time.Now().Unix())
	if err != nil {
		return err
	}
	id, _ := res.LastInsertId()
	s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "link_create", logTarget, "")
	return s.writeLink(w, r, a, id, 201)
}

func (s *Server) writeLink(w http.ResponseWriter, r *http.Request, a *vfs.Access, id int64, status int) error {
	l, err := scanLink(s.DB.R.QueryRowContext(r.Context(), `SELECT `+linkCols+` FROM links WHERE id=?`, id))
	if err != nil {
		return errNotFound()
	}
	writeJSON(w, status, s.linkOut(a, l))
	return nil
}

func (s *Server) ownLink(r *http.Request) (int64, error) {
	id, err := strconv.ParseInt(chi.URLParam(r, "id"), 10, 64)
	if err != nil {
		return 0, errNotFound()
	}
	var x int64
	if err := s.DB.R.QueryRowContext(r.Context(), `SELECT id FROM links WHERE id=? AND owner_id=?`, id, getReq(r).User.ID).Scan(&x); err != nil {
		return 0, errNotFound()
	}
	return id, nil
}

func (s *Server) linksPatch(w http.ResponseWriter, r *http.Request) error {
	id, err := s.ownLink(r)
	if err != nil {
		return err
	}
	m, err := decodeRaw(w, r)
	if err != nil {
		return err
	}
	if v, ok := m["expiresAt"]; ok {
		exp, err := parseExpiry(v)
		if err != nil {
			return err
		}
		s.DB.W.ExecContext(r.Context(), `UPDATE links SET expires_at=? WHERE id=?`, exp, id)
	}
	if v, ok := m["password"]; ok {
		var pw string
		if jsonUnmarshal(v, &pw) != nil {
			return errBad("password must be a string")
		}
		if pw == "" {
			s.DB.W.ExecContext(r.Context(), `UPDATE links SET password_hash=NULL WHERE id=?`, id)
		} else {
			if len(pw) < 4 || len(pw) > auth.MaxPasswordLength {
				return errBad("link password must be 4 to 256 characters")
			}
			h, err := auth.HashPassword(pw)
			if err != nil {
				return err
			}
			s.DB.W.ExecContext(r.Context(), `UPDATE links SET password_hash=? WHERE id=?`, h, id)
		}
	}
	if v, ok := m["allowDownload"]; ok {
		var b bool
		if jsonUnmarshal(v, &b) != nil {
			return errBad("allowDownload must be boolean")
		}
		s.DB.W.ExecContext(r.Context(), `UPDATE links SET allow_download=? WHERE id=?`, b2i(b), id)
	}
	rq := getReq(r)
	s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "link_update", strconv.FormatInt(id, 10), "")
	a, err := s.access(r)
	if err != nil {
		return err
	}
	return s.writeLink(w, r, a, id, 200)
}

func (s *Server) linksDelete(w http.ResponseWriter, r *http.Request) error {
	id, err := s.ownLink(r)
	if err != nil {
		return err
	}
	s.DB.W.ExecContext(r.Context(), `DELETE FROM links WHERE id=?`, id)
	rq := getReq(r)
	s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "link_delete", strconv.FormatInt(id, 10), "")
	w.WriteHeader(204)
	return nil
}
