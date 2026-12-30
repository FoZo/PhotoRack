package api

import (
	"context"
	"net/http"
	"os"
	"path"
	"sort"
	"strconv"
	"strings"
	"time"
	"unicode/utf8"

	"photorack/internal/auth"
	"photorack/internal/library"
	"photorack/internal/vfs"
)

type browseResult struct {
	Path        string           `json:"path"`
	Name        string           `json:"name"`
	Permission  string           `json:"permission"`
	Rights      vfs.RightsObject `json:"rights"`
	Breadcrumbs []breadcrumb     `json:"breadcrumbs"`
	Folders     []folderJSON     `json:"folders"`
	Media       []mediaJSON      `json:"media"`
	Total       int              `json:"total"`
}

type browseOpts struct {
	sort, order, typ string
	offset, limit    int
	noFilter         bool
	noVaults         bool // public links: vault folders do not exist
	// recursive lists the media of the whole folder tree (every subfolder the user may read)
	// instead of only the folder's own files. Not offered on public links.
	recursive bool
}

func likeEscape(s string) string {
	return strings.NewReplacer(`\`, `\\`, `%`, `\%`, `_`, `\_`).Replace(s)
}

func typeCond(typ string) (string, []any) {
	switch typ {
	case "image":
		return "m.category <> 'video'", nil
	case "video":
		return "m.category = 'video'", nil
	}
	return "", nil
}

func sortOrder(sortBy, order string) string {
	dir := "DESC"
	if sortBy == "name" {
		dir = "ASC"
	}
	if order == "asc" {
		dir = "ASC"
	} else if order == "desc" {
		dir = "DESC"
	}
	switch sortBy {
	case "name":
		return "m.name COLLATE NOCASE " + dir + ", m.id " + dir
	case "size":
		return "m.size " + dir + ", m.id " + dir
	}
	return "m.taken_at " + dir + ", m.id " + dir
}

func (s *Server) browse(w http.ResponseWriter, r *http.Request) error {
	rq := getReq(r)
	a, err := s.access(r)
	if err != nil {
		return err
	}
	q := r.URL.Query()
	p := q.Get("path")
	if p == "" {
		p = "/"
	}
	off, lim := pageParams(r)
	res, err := s.browseCore(r.Context(), a, folderFilterFor(rq.User), p, browseOpts{sort: q.Get("sort"), order: q.Get("order"), typ: q.Get("type"), offset: off, limit: lim, recursive: q.Get("recursive") == "true"})
	if err != nil {
		return err
	}
	lang := q.Get("lang")
	if lang == "" {
		lang = rq.User.Settings.Language
	}
	res.localizeRoots(lang)
	writeJSON(w, 200, res)
	return nil
}

// browseCore lists a virtual path for an access snapshot (also used by public links).
func (s *Server) browseCore(ctx context.Context, a *vfs.Access, f library.Filter, vpath string, o browseOpts) (*browseResult, error) {
	t, err := a.Resolve(vpath)
	if err != nil {
		return nil, err
	}
	res := &browseResult{Path: t.Virtual, Folders: []folderJSON{}, Media: []mediaJSON{}, Breadcrumbs: []breadcrumb{}}
	marks := s.sharedMarks(ctx, a.UserID)
	switch t.Kind {
	case vfs.KindRoot:
		res.Name, res.Permission, res.Rights = "Home", "read", vfs.RRead.Object()
		pr := a.PersonalRoot()
		if fj, err := s.folderFor(ctx, f, a, pr, "/personal", "Personal", marks, pr); err == nil {
			res.Folders = append(res.Folders, fj)
		}
		if a.HasSharedAccess() {
			if fj, err := s.folderFor(ctx, f, a, "shared", "/shared", "Shared", marks, "shared"); err == nil {
				res.Folders = append(res.Folders, fj)
			}
		}
		res.Folders = append(res.Folders, s.receivedFolders(ctx, a, f)...)
		if a.FullAccess {
			res.Folders = append(res.Folders, s.usersFolder())
		}
		return res, nil
	case vfs.KindUsersRoot:
		res.Name, res.Permission, res.Rights = "All users", "read", vfs.RRead.Object()
		res.Breadcrumbs = []breadcrumb{{"All users", "/users"}}
		res.Folders = append(res.Folders, s.userFolders(ctx, a, f, marks)...)
		return res, nil
	case vfs.KindWithMeRoot:
		res.Name, res.Permission, res.Rights = "Shared with me", "read", vfs.RRead.Object()
		res.Breadcrumbs = []breadcrumb{{"Shared with me", "/with-me"}}
		res.Folders = append(res.Folders, s.receivedFolders(ctx, a, f)...)
		return res, nil
	}
	abs, err := s.Res.Abs(t.Rel, t.Root)
	if err != nil {
		return nil, err
	}
	st, err := os.Stat(abs)
	if err != nil || !st.IsDir() {
		return nil, errNotFound()
	}
	if rec := s.vaults.byPath(t.Rel); rec != nil || s.vaults.containing(t.Rel) != nil {
		if rec == nil {
			rec = s.vaults.containing(t.Rel)
		}
		if rec.OwnerID != a.UserID || o.noVaults {
			return nil, errNotFound()
		}
		if rq, ok := ctx.Value(reqKey).(*Req); ok && rq.Session != nil && s.vaults.storeFor(rec, rq.Session.ID, true) != nil {
			return nil, errUseVaultAPI(rec.ID)
		}
		return nil, errVaultLocked(rec.ID)
	}
	res.Permission, res.Rights = t.Rights.Summary(), t.Rights.Object()
	res.Name = s.virtualName(a, t)
	res.Breadcrumbs = s.crumbs(a, t)
	// subfolders
	ents, _ := os.ReadDir(abs)
	names := []string{}
	for _, e := range ents {
		if e.IsDir() && !vfs.IsIgnoredName(e.Name()) {
			names = append(names, e.Name())
		}
	}
	sort.Slice(names, func(i, j int) bool { return strings.ToLower(names[i]) < strings.ToLower(names[j]) })
	for _, n := range names {
		rel := t.Rel + "/" + n
		if !a.Reach(rel) {
			continue
		}
		if o.noVaults && s.vaults.byPath(rel) != nil {
			continue
		}
		fj, err := s.folderFor(ctx, f, a, rel, strings.TrimRight(t.Virtual, "/")+"/"+n, n, marks, t.Root)
		if err != nil {
			continue
		}
		res.Folders = append(res.Folders, fj)
	}
	// media (none in traverse-only folders)
	if !t.Rights.Has(vfs.RRead) {
		return res, nil
	}
	where, args := typeCond(o.typ)
	qy := library.Query{Dir: t.Rel, Where: where, Args: args, Order: sortOrder(o.sort, o.order), Limit: o.limit, Offset: o.offset, NoFilter: o.noFilter}
	if o.recursive {
		// The whole tree below the folder, cut down to what the user may read: nested folders
		// without read (and their subtrees) stay out, exactly as in the timeline. Vault files
		// are never in the library. A copy kept in two subfolders is shown once.
		which := "all"
		if a.FullAccess {
			which = "library"
		}
		sc := a.Scope(which)
		tree := "(m.path >= ? AND m.path < ?)"
		if where != "" {
			tree += " AND " + where
		}
		qy.Dir, qy.Scope, qy.Where, qy.Args, qy.Collapse = "", &sc, tree, append([]any{t.Rel + "/", t.Rel + "0"}, args...), true
	}
	items, err := s.Lib.List(ctx, f, qy)
	if err != nil {
		return nil, err
	}
	res.Media = toMediaList(a, items)
	res.Total, err = s.Lib.Count(ctx, f, qy)
	return res, err
}

// usersFolder is the "/users" entry of the browse root (full-access users only).
func (s *Server) usersFolder() folderJSON {
	fj := folderJSON{Path: "/users", Name: "All users", Permission: "read", Rights: vfs.RRead.Object()}
	if abs, err := s.Res.Abs(vfs.UsersRoot, vfs.UsersRoot); err == nil {
		if st, err := os.Stat(abs); err == nil {
			fj.ModifiedAt = rfc3339(st.ModTime())
		}
		if ents, err := os.ReadDir(abs); err == nil {
			for _, e := range ents {
				if e.IsDir() && !vfs.IsIgnoredName(e.Name()) {
					fj.FolderCount++
				}
			}
		}
	}
	return fj
}

// displayNames maps usernames to display names.
func (s *Server) displayNames(ctx context.Context) map[string]string {
	m := map[string]string{}
	rows, err := s.DB.R.QueryContext(ctx, `SELECT username, display_name FROM users`)
	if err != nil {
		return m
	}
	defer rows.Close()
	for rows.Next() {
		var u, d string
		if rows.Scan(&u, &d) == nil {
			m[u] = d
		}
	}
	return m
}

// userFolders lists one folder per personal space below /users, named by display name.
func (s *Server) userFolders(ctx context.Context, a *vfs.Access, f library.Filter, marks map[string]bool) []folderJSON {
	out := []folderJSON{}
	abs, err := s.Res.Abs(vfs.UsersRoot, vfs.UsersRoot)
	if err != nil {
		return out
	}
	ents, _ := os.ReadDir(abs)
	names := s.displayNames(ctx)
	for _, e := range ents {
		if !e.IsDir() || vfs.IsIgnoredName(e.Name()) {
			continue
		}
		rel := vfs.UsersRoot + "/" + e.Name()
		label := e.Name()
		if d := names[e.Name()]; d != "" {
			label = d
		}
		fj, err := s.folderFor(ctx, f, a, rel, "/users/"+e.Name(), label, marks, rel)
		if err == nil {
			out = append(out, fj)
		}
	}
	sort.Slice(out, func(i, j int) bool { return strings.ToLower(out[i].Name) < strings.ToLower(out[j].Name) })
	return out
}

func (s *Server) virtualName(a *vfs.Access, t *vfs.Target) string {
	switch {
	case t.Virtual == "/personal":
		return "Personal"
	case t.Virtual == "/shared":
		return "Shared"
	case t.Kind == vfs.KindUser && t.Rel == t.Root:
		name := path.Base(t.Rel)
		if d := s.displayNames(context.Background())[name]; d != "" {
			return d
		}
		return name
	case t.Kind == vfs.KindReceived && t.Rel == t.Root:
		for _, rc := range a.Received {
			if rc.ID == t.ShareID {
				return path.Base(rc.Rel) + " (" + rc.OwnerName + ")"
			}
		}
	}
	return path.Base(t.Virtual)
}

func (s *Server) crumbs(a *vfs.Access, t *vfs.Target) []breadcrumb {
	out := []breadcrumb{}
	parts := strings.Split(strings.Trim(t.Virtual, "/"), "/")
	cur := ""
	for i, p := range parts {
		cur += "/" + p
		name := p
		if i == 0 {
			switch p {
			case "personal":
				name = "Personal"
			case "shared":
				name = "Shared"
			case "with-me":
				name = "Shared with me"
			case "users":
				name = "All users"
			}
		}
		if t.Kind == vfs.KindUser && i == 1 {
			if d := s.displayNames(context.Background())[p]; d != "" {
				name = d
			}
		}
		if t.Kind == vfs.KindReceived && i == 1 {
			for _, rc := range a.Received {
				if strconv.FormatInt(rc.ID, 10) == p {
					name = path.Base(rc.Rel) + " (" + rc.OwnerName + ")"
				}
			}
		}
		out = append(out, breadcrumb{name, cur})
	}
	return out
}

func (s *Server) receivedFolders(ctx context.Context, a *vfs.Access, f library.Filter) []folderJSON {
	out := []folderJSON{}
	for _, rc := range a.Received {
		abs, err := s.Res.Abs(rc.Rel, rc.Rel)
		if err != nil {
			continue
		}
		if st, err := os.Stat(abs); err != nil || !st.IsDir() {
			continue
		}
		vp := "/with-me/" + strconv.FormatInt(rc.ID, 10)
		fj, err := s.folderFor(ctx, f, a, rc.Rel, vp, path.Base(rc.Rel)+" ("+rc.OwnerName+")", map[string]bool{}, rc.Rel)
		if err == nil {
			out = append(out, fj)
		}
	}
	return out
}

// ---- scope based listings ----

func (s *Server) timelineBuckets(w http.ResponseWriter, r *http.Request) error {
	rq := getReq(r)
	a, err := s.access(r)
	if err != nil {
		return err
	}
	which, err := scopeFor(r, a)
	if err != nil {
		return err
	}
	sc := a.Scope(which)
	where, args := typeCond(r.URL.Query().Get("type"))
	b, err := s.Lib.Buckets(r.Context(), filterFor(rq.User), library.Query{Scope: &sc, Where: where, Args: args, Collapse: true})
	if err != nil {
		return err
	}
	writeJSON(w, 200, map[string]any{"buckets": b})
	return nil
}

// timelineMax is the largest page of GET /timeline (and the default size).
const timelineMax = 20000

func (s *Server) timeline(w http.ResponseWriter, r *http.Request) error {
	rq := getReq(r)
	a, err := s.access(r)
	if err != nil {
		return err
	}
	month := r.URL.Query().Get("month")
	t0, err := time.Parse("2006-01", month)
	if err != nil {
		return errBad("month must be YYYY-MM")
	}
	t1 := t0.AddDate(0, 1, 0)
	which, err := scopeFor(r, a)
	if err != nil {
		return err
	}
	sc := a.Scope(which)
	where := "m.taken_at >= ? AND m.taken_at < ?"
	args := []any{t0.Unix(), t1.Unix()}
	if c, ca := typeCond(r.URL.Query().Get("type")); c != "" {
		where += " AND " + c
		args = append(args, ca...)
	}
	// Backward compatible paging: without parameters the first 20000 items are returned as
	// before; offset/limit page through bigger months and nextOffset says whether more follow.
	offset := queryInt(r, "offset", 0, 0, 1<<30)
	limit := queryInt(r, "limit", timelineMax, 1, timelineMax)
	f := filterFor(rq.User)
	qy := library.Query{Scope: &sc, Where: where, Args: args, Order: "m.taken_at DESC, m.id DESC", Limit: limit, Offset: offset, Collapse: true}
	items, err := s.Lib.List(r.Context(), f, qy)
	if err != nil {
		return err
	}
	total, err := s.Lib.Count(r.Context(), f, qy)
	if err != nil {
		return err
	}
	var next any
	if offset+len(items) < total && len(items) > 0 {
		next = offset + len(items)
	}
	writeJSON(w, 200, map[string]any{"media": toMediaList(a, items), "total": total, "nextOffset": next})
	return nil
}

func parseDay(s string) (time.Time, bool) {
	t, err := time.Parse("2006-01-02", s)
	return t, err == nil
}

// searchDirExpr is an SQL expression yielding the part of m.dir the caller sees in virtual
// paths: the real location above a personal space, the shared space or a received share root
// (the owner's username, "users/...") is never matched by a search term.
func searchDirExpr(a *vfs.Access) (string, []any) {
	var sb strings.Builder
	var args []any
	sb.WriteString("CASE")
	add := func(p string, start int) {
		sb.WriteString(" WHEN (m.dir = ? OR (m.dir >= ? AND m.dir < ?)) THEN substr(m.dir, " + strconv.Itoa(start) + ")")
		args = append(args, p, p+"/", p+"0")
	}
	pr := a.PersonalRoot()
	add(pr, utf8.RuneCountInString(pr)+2)
	add(vfs.SharedRoot, utf8.RuneCountInString(vfs.SharedRoot)+2)
	for _, rc := range a.Received {
		add(rc.Rel, utf8.RuneCountInString(parentRel(rc.Rel))+2)
	}
	sb.WriteString(" ELSE substr(m.dir, " + strconv.Itoa(utf8.RuneCountInString(vfs.UsersRoot)+2) + ") END")
	return sb.String(), args
}

func (s *Server) search(w http.ResponseWriter, r *http.Request) error {
	rq := getReq(r)
	a, err := s.access(r)
	if err != nil {
		return err
	}
	q := r.URL.Query()
	which, err := scopeFor(r, a)
	if err != nil {
		return err
	}
	sc := a.Scope(which)
	conds := []string{}
	var args []any
	if t := strings.TrimSpace(q.Get("q")); t != "" {
		if len(t) > 100 {
			return errBad("query too long")
		}
		like := "%" + likeEscape(strings.ToLower(t)) + "%"
		pc, pa := placeSearchCond(strings.ToLower(t))
		dirExpr, dirArgs := searchDirExpr(a)
		conds = append(conds, `(lower(m.name) LIKE ? ESCAPE '\' OR lower(`+dirExpr+`) LIKE ? ESCAPE '\' OR lower(COALESCE(m.model,'')) LIKE ? ESCAPE '\' OR lower(COALESCE(m.make,'')) LIKE ? ESCAPE '\' OR `+pc+`)`)
		// Argument order follows the placeholders: name, folder expression (CASE args, then the
		// pattern), model, make, place.
		args = append(args, like)
		args = append(args, dirArgs...)
		args = append(args, like, like, like)
		args = append(args, pa...)
	}
	pcond, pargs, perr := placeParamCond(q.Get("countryCode"), q.Get("city"))
	if perr != nil {
		return perr
	}
	if pcond != "" {
		conds = append(conds, pcond)
		args = append(args, pargs...)
	}
	if v := q.Get("personId"); v != "" {
		c, ca, err := s.personSearchCond(r, v)
		if err != nil {
			return err
		}
		conds = append(conds, c)
		args = append(args, ca...)
	}
	if v := q.Get("from"); v != "" {
		d, ok := parseDay(v)
		if !ok {
			return errBad("from must be YYYY-MM-DD")
		}
		conds = append(conds, "m.taken_at >= ?")
		args = append(args, d.Unix())
	}
	if v := q.Get("to"); v != "" {
		d, ok := parseDay(v)
		if !ok {
			return errBad("to must be YYYY-MM-DD")
		}
		conds = append(conds, "m.taken_at < ?")
		args = append(args, d.AddDate(0, 0, 1).Unix())
	}
	if c, _ := typeCond(q.Get("type")); c != "" {
		conds = append(conds, c)
	}
	if q.Get("favorite") == "true" {
		conds = append(conds, "EXISTS(SELECT 1 FROM favorites fv WHERE fv.user_id=? AND fv.media_id=m.id)")
		args = append(args, rq.User.ID)
	}
	off, lim := pageParams(r)
	qy := library.Query{Scope: &sc, Where: strings.Join(conds, " AND "), Args: args, Order: "m.taken_at DESC, m.id DESC", Limit: lim, Offset: off, Collapse: true}
	f := filterFor(rq.User)
	items, err := s.Lib.List(r.Context(), f, qy)
	if err != nil {
		return err
	}
	total, err := s.Lib.Count(r.Context(), f, qy)
	if err != nil {
		return err
	}
	writeJSON(w, 200, map[string]any{"media": toMediaList(a, items), "total": total})
	return nil
}

func (s *Server) favorites(w http.ResponseWriter, r *http.Request) error {
	rq := getReq(r)
	a, err := s.access(r)
	if err != nil {
		return err
	}
	sc := a.Scope("all")
	off, lim := pageParams(r)
	qy := library.Query{Scope: &sc, Where: "EXISTS(SELECT 1 FROM favorites fv WHERE fv.user_id=? AND fv.media_id=m.id)", Args: []any{rq.User.ID},
		Order: "m.taken_at DESC, m.id DESC", Limit: lim, Offset: off}
	f := folderFilterFor(rq.User)
	items, err := s.Lib.List(r.Context(), f, qy)
	if err != nil {
		return err
	}
	total, err := s.Lib.Count(r.Context(), f, qy)
	if err != nil {
		return err
	}
	writeJSON(w, 200, map[string]any{"media": toMediaList(a, items), "total": total, "folders": s.favoriteFolders(r.Context(), f, a)})
	return nil
}

func (s *Server) memories(w http.ResponseWriter, r *http.Request) error {
	rq := getReq(r)
	a, err := s.access(r)
	if err != nil {
		return err
	}
	sc := a.Scope("all")
	f := filterFor(rq.User)
	now := time.Now().UTC()
	out := []map[string]any{}
	for y := 1; y <= 40; y++ {
		day := time.Date(now.Year()-y, now.Month(), now.Day(), 0, 0, 0, 0, time.UTC)
		if day.Month() != now.Month() { // Feb 29 in non-leap years
			continue
		}
		items, err := s.Lib.List(r.Context(), f, library.Query{Scope: &sc, Where: "m.taken_at >= ? AND m.taken_at < ?",
			Args: []any{day.Unix(), day.AddDate(0, 0, 1).Unix()}, Order: "m.taken_at ASC, m.id ASC", Limit: 20, Collapse: true})
		if err != nil {
			return err
		}
		if len(items) == 0 {
			continue
		}
		out = append(out, map[string]any{"yearsAgo": y, "date": day.Format("2006-01-02"), "media": toMediaList(a, items)})
	}
	writeJSON(w, 200, map[string]any{"memories": out})
	return nil
}

// mapMaxPoints caps the number of points of GET /map.
const mapMaxPoints = 50000

func (s *Server) mapPoints(w http.ResponseWriter, r *http.Request) error {
	rq := getReq(r)
	a, err := s.access(r)
	if err != nil {
		return err
	}
	which, err := scopeFor(r, a)
	if err != nil {
		return err
	}
	sc := a.Scope(which)
	// At most mapMaxPoints points (newest first) are returned; truncated tells whether more exist.
	items, err := s.Lib.List(r.Context(), filterFor(rq.User), library.Query{Scope: &sc, Where: "m.lat IS NOT NULL AND m.lon IS NOT NULL", Order: "m.taken_at DESC", Limit: mapMaxPoints + 1, Collapse: true})
	if err != nil {
		return err
	}
	truncated := len(items) > mapMaxPoints
	if truncated {
		items = items[:mapMaxPoints]
	}
	pts := make([]map[string]any, 0, len(items))
	for _, it := range items {
		pts = append(pts, map[string]any{"id": it.ID, "lat": *it.Lat, "lon": *it.Lon, "thumbVersion": thumbVersion(it.FP)})
	}
	writeJSON(w, 200, map[string]any{"points": pts, "truncated": truncated})
	return nil
}

var _ = auth.MinPasswordLength
