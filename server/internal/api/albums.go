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
	"photorack/internal/library"
	"photorack/internal/vfs"
	"photorack/internal/zipstream"
)

type albumRow struct {
	ID, OwnerID      int64
	Name, Desc       string
	CoverID          *int64
	Created, Updated int64
}

const albumCols = `id, owner_id, name, description, cover_id, created_at, updated_at`

func scanAlbum(sc interface{ Scan(...any) error }) (*albumRow, error) {
	var a albumRow
	err := sc.Scan(&a.ID, &a.OwnerID, &a.Name, &a.Desc, &a.CoverID, &a.Created, &a.Updated)
	return &a, err
}

func (s *Server) loadAlbum(ctx context.Context, id int64) (*albumRow, error) {
	return scanAlbum(s.DB.R.QueryRowContext(ctx, `SELECT `+albumCols+` FROM albums WHERE id=?`, id))
}

func groupArgs(a *vfs.Access) (string, []any) {
	ids := make([]any, 0, len(a.Groups))
	for g := range a.Groups {
		ids = append(ids, g)
	}
	return db.Placeholders(len(ids)), ids
}

// albumPerm returns "owner", "write", "read" or "" for the caller on an album.
func (s *Server) albumPerm(ctx context.Context, a *vfs.Access, alb *albumRow) string {
	if alb.OwnerID == a.UserID {
		return "owner"
	}
	ph, ids := groupArgs(a)
	args := append([]any{alb.ID, a.UserID}, ids...)
	rows, err := s.DB.R.QueryContext(ctx, `SELECT permission FROM album_shares WHERE album_id=? AND (grantee_user_id=? OR grantee_group_id IN (`+ph+`))`, args...)
	if err != nil {
		return ""
	}
	defer rows.Close()
	best := ""
	for rows.Next() {
		var p string
		if rows.Scan(&p) == nil && (best == "" || p == "write") {
			best = p
		}
	}
	return best
}

// albumScope is the scope an album view is built from. For anyone but the owner (album
// shares, public links) it is further limited to folders where the owner holds the share
// right, so an album can never publish content its owner may only read.
func (s *Server) albumScope(ctx context.Context, ownerID int64, forOthers bool) vfs.Scope {
	if oa := s.ownerAccess(ctx, ownerID); oa != nil {
		if forOthers {
			return oa.ShareScope()
		}
		if oa.FullAccess {
			// A full-access owner may collect any media; the album stops showing foreign
			// files as soon as the owner loses (effective) full access.
			return oa.Scope("library")
		}
		return oa.Scope("all")
	}
	return vfs.Scope{}
}

// maxAlbumFolders bounds the linked folder sources of one album.
const maxAlbumFolders = 200

type albumSrc struct {
	ID        int64
	Path      string // real root-relative path
	Recursive bool
}

// albumSources lists the linked folder sources of an album.
func (s *Server) albumSources(ctx context.Context, albumID int64) []albumSrc {
	rows, err := s.DB.R.QueryContext(ctx, `SELECT id, path, recursive FROM album_folders WHERE album_id=? ORDER BY id`, albumID)
	if err != nil {
		return nil
	}
	defer rows.Close()
	var out []albumSrc
	for rows.Next() {
		var x albumSrc
		var rec int
		if rows.Scan(&x.ID, &x.Path, &rec) == nil {
			x.Recursive = rec != 0
			out = append(out, x)
		}
	}
	return out
}

// albumContentWhere is the SQL condition (alias m, always parenthesised) selecting the media of
// an album: explicit items UNION media currently in the linked folders. It does NOT apply any
// read scope; callers always combine it with albumScope (owner or share scope) and the filter.
// Media inside vaults are never indexed, and sources at or inside a vault are skipped anyway.
func (s *Server) albumContentWhere(ctx context.Context, alb *albumRow) (string, []any) {
	parts := []string{"m.id IN (SELECT media_id FROM album_items WHERE album_id=?)"}
	args := []any{alb.ID}
	for _, src := range s.albumSources(ctx, alb.ID) {
		if s.vaults.byPath(src.Path) != nil || s.vaults.containing(src.Path) != nil {
			continue
		}
		if src.Recursive {
			parts = append(parts, "(m.path >= ? AND m.path < ?)")
			args = append(args, src.Path+"/", src.Path+"0")
		} else {
			parts = append(parts, "m.dir = ?")
			args = append(args, src.Path)
		}
	}
	return "(" + strings.Join(parts, " OR ") + ")", args
}

func (s *Server) albumQuery(ctx context.Context, alb *albumRow, sc vfs.Scope, order string, limit, offset int) library.Query {
	w, a := s.albumContentWhere(ctx, alb)
	return library.Query{Scope: &sc, Where: w, Args: a, Order: order, Limit: limit, Offset: offset}
}

// albumContainsSQL is a condition on one media item (args: id, dir, path, path) that holds when
// the album whose id is the SQL expression col has the item explicitly or through a linked
// folder. It ignores read rights: callers check the album owner's rights separately.
func albumContainsSQL(col string) string {
	return `(EXISTS(SELECT 1 FROM album_items ai WHERE ai.album_id=` + col + ` AND ai.media_id=?)
		OR EXISTS(SELECT 1 FROM album_folders af WHERE af.album_id=` + col + ` AND (af.path=? OR (af.recursive=1 AND ?>=af.path||'/' AND ?<af.path||'0'))))`
}

func albumContainsArgs(it *library.Item) []any { return []any{it.ID, it.Dir, it.Path, it.Path} }

// albumContains reports whether the album holds the item (explicitly or through a linked folder).
func (s *Server) albumContains(ctx context.Context, albumID int64, it *library.Item) bool {
	var x int
	args := append([]any{albumID}, albumContainsArgs(it)...)
	return s.DB.R.QueryRowContext(ctx, `SELECT 1 FROM albums al WHERE al.id=? AND `+albumContainsSQL("al.id"), args...).Scan(&x) == nil
}

// albumGrant reports whether the caller reaches the item through an album shared with
// them whose owner can still read it.
func (s *Server) albumGrant(ctx context.Context, a *vfs.Access, it *library.Item) bool {
	ph, ids := groupArgs(a)
	args := append(albumContainsArgs(it), a.UserID, a.UserID)
	args = append(args, ids...)
	rows, err := s.DB.R.QueryContext(ctx, `SELECT DISTINCT al.owner_id FROM albums al
		JOIN album_shares sh ON sh.album_id=al.id
		WHERE `+albumContainsSQL("al.id")+` AND al.owner_id<>? AND (sh.grantee_user_id=? OR sh.grantee_group_id IN (`+ph+`))`, args...)
	if err != nil {
		return false
	}
	var owners []int64
	for rows.Next() {
		var o int64
		if rows.Scan(&o) == nil {
			owners = append(owners, o)
		}
	}
	rows.Close()
	for _, o := range owners {
		if oa := s.ownerAccess(ctx, o); oa != nil && oa.RightsFor(it.Dir).Has(vfs.RShare) {
			return true
		}
	}
	return false
}

// albumRefsFor lists the albums containing the item that the caller can see.
func (s *Server) albumRefsFor(ctx context.Context, uid int64, a *vfs.Access, it *library.Item) []albumRef {
	out := []albumRef{}
	ph, ids := groupArgs(a)
	args := append(albumContainsArgs(it), uid, uid)
	args = append(args, ids...)
	rows, err := s.DB.R.QueryContext(ctx, `SELECT al.id, al.name, al.owner_id FROM albums al
		WHERE `+albumContainsSQL("al.id")+` AND (al.owner_id=? OR EXISTS(SELECT 1 FROM album_shares sh WHERE sh.album_id=al.id AND (sh.grantee_user_id=? OR sh.grantee_group_id IN (`+ph+`))))
		ORDER BY al.name COLLATE NOCASE`, args...)
	if err != nil {
		return out
	}
	type c struct {
		ref   albumRef
		owner int64
	}
	var cands []c
	for rows.Next() {
		var x c
		if rows.Scan(&x.ref.ID, &x.ref.Name, &x.owner) == nil {
			cands = append(cands, x)
		}
	}
	rows.Close()
	for _, x := range cands {
		if x.owner != uid {
			// Other viewers only see the item in the album where the owner may share it.
			if oa := s.ownerAccess(ctx, x.owner); oa == nil || !oa.RightsFor(it.Dir).Has(vfs.RShare) {
				continue
			}
		}
		out = append(out, x.ref)
	}
	return out
}

type albumJSON struct {
	ID                int64             `json:"id"`
	Name              string            `json:"name"`
	Description       string            `json:"description"`
	Owner             userRefJSON       `json:"owner"`
	CoverID           *int64            `json:"coverId"`
	CoverThumbVersion *string           `json:"coverThumbVersion"`
	ItemCount         int               `json:"itemCount"`
	StartDate         *string           `json:"startDate"`
	EndDate           *string           `json:"endDate"`
	CreatedAt         string            `json:"createdAt"`
	UpdatedAt         string            `json:"updatedAt"`
	Permission        string            `json:"permission"`
	Shared            bool              `json:"shared"`
	Folders           []albumFolderJSON `json:"folders"`
}

// albumOut describes an album as seen by access a. cards additionally fills the Folder object
// of every linked folder source (GET /albums/{id} only).
func (s *Server) albumOut(ctx context.Context, a *vfs.Access, f library.Filter, perm string, alb *albumRow, cards bool) (albumJSON, error) {
	out := albumJSON{ID: alb.ID, Name: alb.Name, Description: alb.Desc, CreatedAt: rfc3339(time.Unix(alb.Created, 0)),
		UpdatedAt: rfc3339(time.Unix(alb.Updated, 0)), Permission: perm}
	s.DB.R.QueryRowContext(ctx, `SELECT id, username, display_name FROM users WHERE id=?`, alb.OwnerID).Scan(&out.Owner.ID, &out.Owner.Username, &out.Owner.DisplayName)
	sc := s.albumScope(ctx, alb.OwnerID, perm != "owner")
	sclause, sargs := library.ScopeClause(sc)
	fclause, fargs := f.Clause()
	cwhere, cargs := s.albumContentWhere(ctx, alb)
	where := sclause + " AND " + fclause + " AND " + cwhere
	args := append(append(append([]any{}, sargs...), fargs...), cargs...)
	var n int
	var mn, mx sql.NullInt64
	if err := s.DB.R.QueryRowContext(ctx, `SELECT COUNT(*), MIN(m.taken_at), MAX(m.taken_at) FROM media m WHERE `+where, args...).Scan(&n, &mn, &mx); err != nil {
		return out, err
	}
	out.ItemCount = n
	if mn.Valid {
		a, b := rfc3339(time.Unix(mn.Int64, 0)), rfc3339(time.Unix(mx.Int64, 0))
		out.StartDate, out.EndDate = &a, &b
	}
	if n > 0 {
		var id int64
		var fp string
		err := sql.ErrNoRows
		if alb.CoverID != nil {
			err = s.DB.R.QueryRowContext(ctx, `SELECT m.id, m.fp FROM media m WHERE `+where+` AND m.id=?`, append(append([]any{}, args...), *alb.CoverID)...).Scan(&id, &fp)
		}
		if err != nil {
			err = s.DB.R.QueryRowContext(ctx, `SELECT m.id, m.fp FROM media m WHERE `+where+` ORDER BY m.taken_at, m.id LIMIT 1`, args...).Scan(&id, &fp)
		}
		if err == nil {
			v := thumbVersion(fp)
			out.CoverID, out.CoverThumbVersion = &id, &v
		}
	}
	var x int
	s.DB.R.QueryRowContext(ctx, `SELECT EXISTS(SELECT 1 FROM album_shares WHERE album_id=?) OR EXISTS(SELECT 1 FROM links WHERE album_id=?)`, alb.ID, alb.ID).Scan(&x)
	out.Shared = x != 0
	out.Folders = s.albumFoldersOut(ctx, a, f, alb, perm, cards)
	return out, nil
}

func validAlbumName(n string) (string, error) {
	n = strings.TrimSpace(n)
	if n == "" || utf8.RuneCountInString(n) > 200 || strings.ContainsAny(n, "\x00\r\n") {
		return "", errBad("album name must be 1 to 200 characters")
	}
	return n, nil
}

// albumFromRequest loads the album of the {id} URL parameter and the caller's permission.
func (s *Server) albumFromRequest(r *http.Request) (*albumRow, string, *vfs.Access, error) {
	id, err := strconv.ParseInt(chi.URLParam(r, "id"), 10, 64)
	if err != nil {
		return nil, "", nil, errNotFound()
	}
	a, err := s.access(r)
	if err != nil {
		return nil, "", nil, err
	}
	alb, err := s.loadAlbum(r.Context(), id)
	if err != nil {
		return nil, "", nil, errNotFound()
	}
	perm := s.albumPerm(r.Context(), a, alb)
	if perm == "" {
		return nil, "", nil, errNotFound()
	}
	return alb, perm, a, nil
}

func (s *Server) touchAlbum(ctx context.Context, id int64) {
	s.DB.W.ExecContext(ctx, `UPDATE albums SET updated_at=? WHERE id=?`, time.Now().Unix(), id)
}

func (s *Server) albumsList(w http.ResponseWriter, r *http.Request) error {
	a, err := s.access(r)
	if err != nil {
		return err
	}
	rq := getReq(r)
	scope := r.URL.Query().Get("scope")
	ph, ids := groupArgs(a)
	sharedCond := `a.owner_id<>? AND EXISTS(SELECT 1 FROM album_shares sh WHERE sh.album_id=a.id AND (sh.grantee_user_id=? OR sh.grantee_group_id IN (` + ph + `)))`
	var cond string
	var args []any
	switch scope {
	case "mine":
		cond, args = `a.owner_id=?`, []any{a.UserID}
	case "shared":
		cond, args = sharedCond, append([]any{a.UserID, a.UserID}, ids...)
	case "", "all":
		cond, args = `(a.owner_id=? OR (`+sharedCond+`))`, append([]any{a.UserID, a.UserID, a.UserID}, ids...)
	default:
		return errBad("scope must be mine, shared or all")
	}
	rows, err := s.DB.R.QueryContext(r.Context(), `SELECT a.id, a.owner_id, a.name, a.description, a.cover_id, a.created_at, a.updated_at FROM albums a WHERE `+cond+` ORDER BY a.updated_at DESC, a.id DESC`, args...)
	if err != nil {
		return err
	}
	var albs []*albumRow
	for rows.Next() {
		alb, err := scanAlbum(rows)
		if err != nil {
			rows.Close()
			return err
		}
		albs = append(albs, alb)
	}
	rows.Close()
	f := folderFilterFor(rq.User)
	out := []albumJSON{}
	for _, alb := range albs {
		perm := s.albumPerm(r.Context(), a, alb)
		if perm == "" {
			continue
		}
		if alb.OwnerID != a.UserID && s.ownerAccess(r.Context(), alb.OwnerID) == nil {
			continue
		}
		o, err := s.albumOut(r.Context(), a, f, perm, alb, false)
		if err != nil {
			return err
		}
		out = append(out, o)
	}
	writeJSON(w, 200, out)
	return nil
}

// addAlbumItems inserts media the actor can read (and the album owner can read).
func (s *Server) addAlbumItems(ctx context.Context, tx *sql.Tx, a *vfs.Access, alb *albumRow, ids []int64) (int, error) {
	var oa *vfs.Access
	if alb.OwnerID != a.UserID {
		oa = s.ownerAccess(ctx, alb.OwnerID)
		if oa == nil {
			return 0, errNotFound()
		}
	}
	added := 0
	for _, id := range ids {
		var dir string
		if s.DB.R.QueryRowContext(ctx, `SELECT dir FROM media WHERE id=?`, id).Scan(&dir) != nil {
			continue
		}
		if !a.RightsFor(dir).Has(vfs.RRead) || (oa != nil && !oa.RightsFor(dir).Has(vfs.RRead)) {
			continue
		}
		res, err := tx.ExecContext(ctx, `INSERT OR IGNORE INTO album_items(album_id,media_id,added_at) VALUES(?,?,?)`, alb.ID, id, time.Now().Unix())
		if err != nil {
			return added, err
		}
		if n, _ := res.RowsAffected(); n > 0 {
			added++
		}
	}
	return added, nil
}

func (s *Server) albumsCreate(w http.ResponseWriter, r *http.Request) error {
	var in struct {
		Name        string  `json:"name"`
		Description string  `json:"description"`
		MediaIDs    []int64 `json:"mediaIds"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	name, err := validAlbumName(in.Name)
	if err != nil {
		return err
	}
	if len(in.Description) > 2000 {
		return errBad("description too long")
	}
	if len(in.MediaIDs) > 20000 {
		return errBad("too many mediaIds")
	}
	a, err := s.access(r)
	if err != nil {
		return err
	}
	now := time.Now().Unix()
	var id int64
	err = s.DB.Tx(r.Context(), func(tx *sql.Tx) error {
		res, e := tx.ExecContext(r.Context(), `INSERT INTO albums(owner_id,name,description,created_at,updated_at) VALUES(?,?,?,?,?)`, a.UserID, name, in.Description, now, now)
		if e != nil {
			return e
		}
		id, _ = res.LastInsertId()
		alb := &albumRow{ID: id, OwnerID: a.UserID}
		_, e = s.addAlbumItems(r.Context(), tx, a, alb, in.MediaIDs)
		return e
	})
	if err != nil {
		return err
	}
	rq := getReq(r)
	s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "album_create", strconv.FormatInt(id, 10), name)
	alb, err := s.loadAlbum(r.Context(), id)
	if err != nil {
		return err
	}
	o, err := s.albumOut(r.Context(), a, folderFilterFor(rq.User), "owner", alb, false)
	if err != nil {
		return err
	}
	writeJSON(w, 201, o)
	return nil
}

func (s *Server) albumGet(w http.ResponseWriter, r *http.Request) error {
	alb, perm, a, err := s.albumFromRequest(r)
	if err != nil {
		return err
	}
	rq := getReq(r)
	f := folderFilterFor(rq.User)
	off, lim := pageParams(r)
	dir := "ASC"
	if r.URL.Query().Get("order") == "desc" {
		dir = "DESC"
	}
	sc := s.albumScope(r.Context(), alb.OwnerID, perm != "owner")
	q := s.albumQuery(r.Context(), alb, sc, "m.taken_at "+dir+", m.id "+dir, lim, off)
	items, err := s.Lib.List(r.Context(), f, q)
	if err != nil {
		return err
	}
	total, err := s.Lib.Count(r.Context(), f, q)
	if err != nil {
		return err
	}
	media := make([]mediaJSON, 0, len(items))
	for i := range items {
		media = append(media, toMediaAlbum(a, &items[i]))
	}
	o, err := s.albumOut(r.Context(), a, f, perm, alb, true)
	if err != nil {
		return err
	}
	writeJSON(w, 200, map[string]any{"album": o, "media": media, "total": total})
	return nil
}

func (s *Server) albumPatch(w http.ResponseWriter, r *http.Request) error {
	alb, perm, a, err := s.albumFromRequest(r)
	if err != nil {
		return err
	}
	if perm == "read" {
		return errForbidden("read-only album")
	}
	m, err := decodeRaw(w, r)
	if err != nil {
		return err
	}
	name, desc, cover := alb.Name, alb.Desc, alb.CoverID
	if v, ok := m["name"]; ok {
		var n string
		if jsonUnmarshal(v, &n) != nil {
			return errBad("invalid name")
		}
		if name, err = validAlbumName(n); err != nil {
			return err
		}
	}
	if v, ok := m["description"]; ok {
		if jsonUnmarshal(v, &desc) != nil || len(desc) > 2000 {
			return errBad("invalid description")
		}
	}
	if v, ok := m["coverId"]; ok {
		if string(v) == "null" {
			cover = nil
		} else {
			var c int64
			if jsonUnmarshal(v, &c) != nil {
				return errBad("invalid coverId")
			}
			it, gerr := s.Lib.Get(r.Context(), folderFilterFor(getReq(r).User), c)
			if gerr != nil || !s.albumContains(r.Context(), alb.ID, it) {
				return errBad("coverId must be an item of the album")
			}
			cover = &c
		}
	}
	if _, err := s.DB.W.ExecContext(r.Context(), `UPDATE albums SET name=?, description=?, cover_id=?, updated_at=? WHERE id=?`, name, desc, cover, time.Now().Unix(), alb.ID); err != nil {
		return err
	}
	alb, err = s.loadAlbum(r.Context(), alb.ID)
	if err != nil {
		return err
	}
	o, err := s.albumOut(r.Context(), a, folderFilterFor(getReq(r).User), perm, alb, true)
	if err != nil {
		return err
	}
	writeJSON(w, 200, o)
	return nil
}

func (s *Server) albumDelete(w http.ResponseWriter, r *http.Request) error {
	alb, perm, _, err := s.albumFromRequest(r)
	if err != nil {
		return err
	}
	if perm != "owner" {
		return errForbidden("only the owner can delete an album")
	}
	if _, err := s.DB.W.ExecContext(r.Context(), `DELETE FROM albums WHERE id=?`, alb.ID); err != nil {
		return err
	}
	rq := getReq(r)
	s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "album_delete", strconv.FormatInt(alb.ID, 10), "")
	w.WriteHeader(204)
	return nil
}

func (s *Server) albumItems(add bool) handlerFn {
	return func(w http.ResponseWriter, r *http.Request) error {
		alb, perm, a, err := s.albumFromRequest(r)
		if err != nil {
			return err
		}
		if perm == "read" {
			return errForbidden("read-only album")
		}
		var in struct {
			MediaIDs []int64 `json:"mediaIds"`
		}
		if err := decodeJSON(w, r, &in); err != nil {
			return err
		}
		if len(in.MediaIDs) == 0 || len(in.MediaIDs) > 20000 {
			return errBad("mediaIds required (max 20000)")
		}
		n := 0
		err = s.DB.Tx(r.Context(), func(tx *sql.Tx) error {
			if add {
				var e error
				n, e = s.addAlbumItems(r.Context(), tx, a, alb, in.MediaIDs)
				return e
			}
			for _, id := range in.MediaIDs {
				res, e := tx.ExecContext(r.Context(), `DELETE FROM album_items WHERE album_id=? AND media_id=?`, alb.ID, id)
				if e != nil {
					return e
				}
				if c, _ := res.RowsAffected(); c > 0 {
					n++
					if alb.CoverID != nil && *alb.CoverID == id {
						if _, e := tx.ExecContext(r.Context(), `UPDATE albums SET cover_id=NULL WHERE id=?`, alb.ID); e != nil {
							return e
						}
					}
				}
			}
			return nil
		})
		if err != nil {
			return err
		}
		if n > 0 {
			s.touchAlbum(r.Context(), alb.ID)
		}
		key := "removed"
		if add {
			key = "added"
		}
		writeJSON(w, 200, map[string]int{key: n})
		return nil
	}
}

// ---- album shares ----

type albumShareJSON struct {
	ID           int64        `json:"id"`
	Permission   string       `json:"permission"`
	GranteeType  string       `json:"granteeType"`
	Grantee      *userRefJSON `json:"grantee"`
	GranteeGroup *groupRef    `json:"granteeGroup"`
	CreatedAt    string       `json:"createdAt"`
}

const albumShareSelect = `SELECT sh.id, sh.permission, sh.created_at, COALESCE(u.id,0), COALESCE(u.username,''), COALESCE(u.display_name,''), COALESCE(g.id,0), COALESCE(g.name,'')
	FROM album_shares sh LEFT JOIN users u ON u.id=sh.grantee_user_id LEFT JOIN user_groups g ON g.id=sh.grantee_group_id`

func scanAlbumShare(sc interface{ Scan(...any) error }) (*albumShareJSON, error) {
	var o albumShareJSON
	var created int64
	var u userRefJSON
	var g groupRef
	if err := sc.Scan(&o.ID, &o.Permission, &created, &u.ID, &u.Username, &u.DisplayName, &g.ID, &g.Name); err != nil {
		return nil, err
	}
	o.CreatedAt = rfc3339(time.Unix(created, 0))
	if g.ID != 0 {
		o.GranteeType, o.GranteeGroup = "group", &g
	} else {
		o.GranteeType, o.Grantee = "user", &u
	}
	return &o, nil
}

func (s *Server) ownedAlbum(r *http.Request) (*albumRow, error) {
	alb, perm, _, err := s.albumFromRequest(r)
	if err != nil {
		return nil, err
	}
	if perm != "owner" {
		return nil, errForbidden("only the owner can manage album shares")
	}
	return alb, nil
}

func (s *Server) albumSharesList(w http.ResponseWriter, r *http.Request) error {
	alb, err := s.ownedAlbum(r)
	if err != nil {
		return err
	}
	rows, err := s.DB.R.QueryContext(r.Context(), albumShareSelect+` WHERE sh.album_id=? ORDER BY sh.id`, alb.ID)
	if err != nil {
		return err
	}
	defer rows.Close()
	out := []*albumShareJSON{}
	for rows.Next() {
		o, err := scanAlbumShare(rows)
		if err != nil {
			return err
		}
		out = append(out, o)
	}
	writeJSON(w, 200, out)
	return rows.Err()
}

func validAlbumPerm(p string) error {
	if p != "read" && p != "write" {
		return errBad("permission must be read or write")
	}
	return nil
}

func (s *Server) albumSharesCreate(w http.ResponseWriter, r *http.Request) error {
	alb, err := s.ownedAlbum(r)
	if err != nil {
		return err
	}
	var in struct {
		Username   *string `json:"username"`
		GroupID    *int64  `json:"groupId"`
		Permission string  `json:"permission"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	if (in.Username == nil) == (in.GroupID == nil) {
		return errBad("exactly one of username or groupId is required")
	}
	if err := validAlbumPerm(in.Permission); err != nil {
		return err
	}
	col, val := "grantee_user_id", any(nil)
	if in.Username != nil {
		g, err := s.Auth.GetUserByName(r.Context(), strings.ToLower(*in.Username))
		if err != nil || g.Disabled || g.ID == alb.OwnerID {
			return errBad("unknown user")
		}
		val = g.ID
	} else {
		var x int64
		if s.DB.R.QueryRowContext(r.Context(), `SELECT id FROM user_groups WHERE id=?`, *in.GroupID).Scan(&x) != nil {
			return errBad("unknown group")
		}
		col, val = "grantee_group_id", *in.GroupID
	}
	var id int64
	status := 201
	err = s.DB.Tx(r.Context(), func(tx *sql.Tx) error {
		e := tx.QueryRowContext(r.Context(), `SELECT id FROM album_shares WHERE album_id=? AND `+col+`=?`, alb.ID, val).Scan(&id)
		if e == nil {
			status = 200
			_, e = tx.ExecContext(r.Context(), `UPDATE album_shares SET permission=? WHERE id=?`, in.Permission, id)
			return e
		}
		if e != sql.ErrNoRows {
			return e
		}
		res, e := tx.ExecContext(r.Context(), `INSERT INTO album_shares(album_id,`+col+`,permission,created_at) VALUES(?,?,?,?)`, alb.ID, val, in.Permission, time.Now().Unix())
		if e != nil {
			return e
		}
		id, _ = res.LastInsertId()
		return nil
	})
	if err != nil {
		return err
	}
	s.touchAlbum(r.Context(), alb.ID)
	rq := getReq(r)
	s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "album_share", strconv.FormatInt(alb.ID, 10), in.Permission)
	if status == 201 {
		var to []int64
		if in.Username != nil {
			to = []int64{val.(int64)}
		} else {
			to = s.groupUserIDs(r.Context(), *in.GroupID, alb.OwnerID)
		}
		s.inboxAdd(r.Context(), to, inboxAlbumShare, "", 1, map[string]any{"by": displayName(rq.User.Username, rq.User.DisplayName), "name": alb.Name, "albumId": alb.ID})
	}
	return s.writeAlbumShare(w, r, id, status)
}

func (s *Server) writeAlbumShare(w http.ResponseWriter, r *http.Request, id int64, status int) error {
	o, err := scanAlbumShare(s.DB.R.QueryRowContext(r.Context(), albumShareSelect+` WHERE sh.id=?`, id))
	if err != nil {
		return errNotFound()
	}
	writeJSON(w, status, o)
	return nil
}

func (s *Server) albumShareID(r *http.Request, alb *albumRow) (int64, error) {
	id, err := strconv.ParseInt(chi.URLParam(r, "shareId"), 10, 64)
	if err != nil {
		return 0, errNotFound()
	}
	var x int64
	if s.DB.R.QueryRowContext(r.Context(), `SELECT id FROM album_shares WHERE id=? AND album_id=?`, id, alb.ID).Scan(&x) != nil {
		return 0, errNotFound()
	}
	return id, nil
}

func (s *Server) albumSharesPatch(w http.ResponseWriter, r *http.Request) error {
	alb, err := s.ownedAlbum(r)
	if err != nil {
		return err
	}
	id, err := s.albumShareID(r, alb)
	if err != nil {
		return err
	}
	var in struct {
		Permission string `json:"permission"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	if err := validAlbumPerm(in.Permission); err != nil {
		return err
	}
	if _, err := s.DB.W.ExecContext(r.Context(), `UPDATE album_shares SET permission=? WHERE id=?`, in.Permission, id); err != nil {
		return err
	}
	return s.writeAlbumShare(w, r, id, 200)
}

func (s *Server) albumSharesDelete(w http.ResponseWriter, r *http.Request) error {
	alb, err := s.ownedAlbum(r)
	if err != nil {
		return err
	}
	id, err := s.albumShareID(r, alb)
	if err != nil {
		return err
	}
	if _, err := s.DB.W.ExecContext(r.Context(), `DELETE FROM album_shares WHERE id=?`, id); err != nil {
		return err
	}
	w.WriteHeader(204)
	return nil
}

// ---- album download ----

// albumDownloadTargets lists the files of an album (flat zip) as the viewer may see them.
func (s *Server) albumFiles(ctx context.Context, alb *albumRow, f library.Filter, forOthers bool) ([]library.Item, error) {
	sc := s.albumScope(ctx, alb.OwnerID, forOthers)
	return s.Lib.List(ctx, f, s.albumQuery(ctx, alb, sc, "m.taken_at ASC, m.id ASC", 50000, 0))
}

func (s *Server) albumDownload(w http.ResponseWriter, r *http.Request, albumID int64) error {
	a, err := s.access(r)
	if err != nil {
		return err
	}
	alb, err := s.loadAlbum(r.Context(), albumID)
	if err != nil {
		return errNotFound()
	}
	perm := s.albumPerm(r.Context(), a, alb)
	if perm == "" {
		return errNotFound()
	}
	rq := getReq(r)
	items, err := s.albumFiles(r.Context(), alb, folderFilterFor(rq.User), perm != "owner")
	if err != nil {
		return err
	}
	tok, err := s.buildItemsDownload(items, alb.Name+".zip", rq.User.ID)
	if err != nil {
		return err
	}
	s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "download_zip", "album:"+strconv.FormatInt(albumID, 10), "")
	writeJSON(w, 200, map[string]string{"url": "/api/v1/fs/download/" + tok})
	return nil
}

// buildItemsDownload registers a flat zip of already authorised media items.
func (s *Server) buildItemsDownload(items []library.Item, zipName string, owner int64) (string, error) {
	if len(items) == 0 {
		return "", errBad("nothing to download")
	}
	used := map[string]bool{}
	e := &dlEntry{name: sanitizeZipName(zipName), owner: owner}
	for _, it := range items {
		root, ok := vfs.RootOfReal(it.Path)
		if !ok {
			continue
		}
		abs, err := s.Res.Abs(it.Path, root)
		if err != nil {
			continue
		}
		e.items = append(e.items, dlItem{Abs: abs, Name: zipstream.UniqueName(used, it.Name)})
	}
	if len(e.items) == 0 {
		return "", errNotFound()
	}
	tok := s.downloads.put(e)
	if tok == "" {
		return "", errTooMany(time.Minute)
	}
	return tok, nil
}

func sanitizeZipName(n string) string {
	n = strings.Map(func(r rune) rune {
		if r < 0x20 || r == '/' || r == '\\' {
			return '_'
		}
		return r
	}, n)
	if strings.TrimSuffix(n, ".zip") == "" {
		return "album.zip"
	}
	return n
}
