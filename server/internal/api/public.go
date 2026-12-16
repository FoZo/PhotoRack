package api

import (
	"context"
	"database/sql"
	"net/http"
	"os"
	"path"
	"strconv"
	"strings"
	"time"

	"github.com/go-chi/chi/v5"

	"photorack/internal/auth"
	"photorack/internal/library"
	"photorack/internal/media"
	"photorack/internal/vfs"
)

type pubCtx struct {
	link   *linkRow
	acc    *vfs.Access
	isFile bool
	name   string
	abs    string
	token  string
	album  *albumRow // set for album links
	owner  *vfs.Access
}

const pubPrefix = "/with-me/1"

var pubFilter = library.Filter{}

func (s *Server) publicLink(r *http.Request) (*pubCtx, error) {
	token := chi.URLParam(r, "token")
	if len(token) < 20 || len(token) > 80 {
		return nil, errNotFound()
	}
	l, err := scanLink(s.DB.R.QueryRowContext(r.Context(), `SELECT `+linkCols+` FROM links WHERE token=?`, token))
	if err != nil {
		return nil, errNotFound()
	}
	if l.Expires != nil && time.Now().Unix() > *l.Expires {
		return nil, errNotFound()
	}
	// The link only works while its owner still exists, is enabled and still holds the
	// share right on the target (or still owns the album).
	oa := s.freshAccess(r.Context(), l.OwnerID)
	if oa == nil {
		return nil, errNotFound()
	}
	if l.AlbumID != 0 {
		alb, err := s.loadAlbum(r.Context(), l.AlbumID)
		if err != nil || alb.OwnerID != l.OwnerID {
			return nil, errNotFound()
		}
		return &pubCtx{link: l, acc: &vfs.Access{Username: "\x00public"}, name: alb.Name, token: token, album: alb, owner: oa}, nil
	}
	if rt := oa.RightsFor(l.Path); !rt.Has(vfs.RShare) || !rt.Has(vfs.RRead) {
		return nil, errNotFound()
	}
	abs, err := s.Res.Abs(l.Path, l.Path)
	if err != nil {
		return nil, errNotFound()
	}
	st, err := os.Stat(abs)
	if err != nil {
		return nil, errNotFound()
	}
	// The link shows what its owner may read right now: nested folders the owner is denied
	// (e.g. a rule added after the link was created) are invisible through the link too.
	deny := oa.DeniedBelow(l.Path)
	acc := &vfs.Access{Username: "\x00public", Public: true, Received: []vfs.Received{{ID: 1, Rel: l.Path, Rights: vfs.RRead}},
		Deny: deny, Limit: &vfs.Scope{Trees: []vfs.Tree{{Prefix: l.Path, Excludes: deny}}}}
	return &pubCtx{link: l, acc: acc, isFile: !st.IsDir(), name: path.Base(l.Path), abs: abs, token: token, owner: oa}, nil
}

// freshAccess builds an uncached access snapshot of a user; nil when missing or disabled.
func (s *Server) freshAccess(ctx context.Context, id int64) *vfs.Access {
	u, err := s.Auth.GetUser(ctx, id)
	if err != nil || u.Disabled {
		return nil
	}
	a, err := s.accessFor(ctx, u)
	if err != nil {
		return nil
	}
	return a
}

func (s *Server) linkCookieName(l *linkRow) string {
	return "photorack_link_" + strconv.FormatInt(l.ID, 10)
}

func (s *Server) linkCookieValue(l *linkRow, exp int64) string {
	pw := ""
	if l.PwHash != nil {
		pw = *l.PwHash
	}
	return strconv.FormatInt(exp, 10) + "." + auth.MAC(s.Cfg.SecretKey, "link|"+strconv.FormatInt(l.ID, 10)+"|"+pw+"|"+strconv.FormatInt(exp, 10))
}

func (s *Server) unlocked(r *http.Request, pc *pubCtx) bool {
	if pc.link.PwHash == nil {
		return true
	}
	c, err := r.Cookie(s.linkCookieName(pc.link))
	if err != nil {
		return false
	}
	exp, _, ok := strings.Cut(c.Value, ".")
	n, err := strconv.ParseInt(exp, 10, 64)
	if !ok || err != nil || time.Now().Unix() > n {
		return false
	}
	return auth.EqualStrings(c.Value, s.linkCookieValue(pc.link, n))
}

func (s *Server) publicAuthed(r *http.Request) (*pubCtx, error) {
	pc, err := s.publicLink(r)
	if err != nil {
		return nil, err
	}
	if !s.unlocked(r, pc) {
		return nil, &apiError{Status: 401, Code: "unauthorized", Msg: "password required"}
	}
	return pc, nil
}

func stripPub(p string) string {
	p = strings.TrimPrefix(p, pubPrefix)
	if p == "" {
		return "/"
	}
	return p
}

func (s *Server) pubMedia(pc *pubCtx, it *library.Item) (mediaJSON, bool) {
	if pc.album != nil {
		m := baseMedia(it)
		m.Permission, m.Rights = "read", vfs.RRead.Object()
		return m, true
	}
	m, ok := toMedia(pc.acc, it)
	if !ok {
		return m, false
	}
	if m.Path != nil {
		p := stripPub(*m.Path)
		m.Path = &p
	}
	if pc.isFile {
		p := "/" + pc.name
		m.Path = &p
	}
	m.Favorite, m.Permission, m.Rights = false, "read", vfs.RRead.Object()
	return m, true
}

func (s *Server) pubBrowse(r *http.Request, pc *pubCtx, rel string, o browseOpts) (*browseResult, error) {
	if pc.album != nil {
		if rel != "/" {
			return nil, errNotFound()
		}
		res := &browseResult{Path: "/", Name: pc.name, Permission: "read", Rights: vfs.RRead.Object(), Breadcrumbs: []breadcrumb{}, Folders: []folderJSON{}, Media: []mediaJSON{}}
		where, args := typeCond(o.typ)
		q := s.albumQuery(r.Context(), pc.album, s.albumScope(r.Context(), pc.album.OwnerID, true), sortOrder(o.sort, o.order), o.limit, o.offset)
		if where != "" {
			q.Where += " AND " + where
			q.Args = append(q.Args, args...)
		}
		items, err := s.Lib.List(r.Context(), pubFilter, q)
		if err != nil {
			return nil, err
		}
		for i := range items {
			if m, ok := s.pubMedia(pc, &items[i]); ok {
				res.Media = append(res.Media, m)
			}
		}
		res.Total, err = s.Lib.Count(r.Context(), pubFilter, q)
		return res, err
	}
	if pc.isFile {
		it, err := s.Lib.GetByPath(r.Context(), pubFilter, pc.link.Path)
		res := &browseResult{Path: "/", Name: pc.name, Permission: "read", Rights: vfs.RRead.Object(), Breadcrumbs: []breadcrumb{}, Folders: []folderJSON{}, Media: []mediaJSON{}}
		if err == nil {
			if m, ok := s.pubMedia(pc, it); ok {
				res.Media = append(res.Media, m)
			}
		}
		res.Total = len(res.Media)
		return res, nil
	}
	vp := pubPrefix
	if rel != "/" {
		vp += rel
	}
	o.noFilter = false
	o.noVaults = true
	res, err := s.browseCore(r.Context(), pc.acc, pubFilter, vp, o)
	if err != nil {
		return nil, err
	}
	res.Path = stripPub(res.Path)
	if res.Path == "/" {
		res.Name = pc.name
	}
	for i := range res.Folders {
		res.Folders[i].Path = stripPub(res.Folders[i].Path)
		res.Folders[i].Permission, res.Folders[i].Shared, res.Folders[i].Rights = "read", false, vfs.RRead.Object()
	}
	for i := range res.Media {
		if res.Media[i].Path != nil {
			p := stripPub(*res.Media[i].Path)
			res.Media[i].Path = &p
		}
		res.Media[i].Permission, res.Media[i].Rights = "read", vfs.RRead.Object()
	}
	crumbs := []breadcrumb{{pc.name, "/"}}
	for _, c := range res.Breadcrumbs[min(2, len(res.Breadcrumbs)):] {
		crumbs = append(crumbs, breadcrumb{c.Name, stripPub(c.Path)})
	}
	res.Breadcrumbs = crumbs
	res.Permission, res.Rights = "read", vfs.RRead.Object()
	return res, nil
}

func (s *Server) publicInfo(w http.ResponseWriter, r *http.Request) error {
	pc, err := s.publicLink(r)
	if err != nil {
		return err
	}
	un := s.unlocked(r, pc)
	var exp any
	if pc.link.Expires != nil {
		exp = rfc3339(time.Unix(*pc.link.Expires, 0))
	}
	out := map[string]any{"name": pc.name, "isFolder": !pc.isFile, "isAlbum": pc.album != nil, "requiresPassword": !un, "allowDownload": pc.link.Download, "expiresAt": exp}
	if un {
		res, err := s.pubBrowse(r, pc, "/", browseOpts{sort: "date", offset: 0, limit: 200})
		if err != nil {
			return err
		}
		out["browse"] = res
		s.DB.W.ExecContext(r.Context(), `UPDATE links SET views=views+1 WHERE id=?`, pc.link.ID)
		s.inboxAdd(r.Context(), []int64{pc.link.OwnerID}, inboxLinkOpened, itoa64(pc.link.ID), 1, map[string]any{"name": pc.name, "linkId": pc.link.ID})
	}
	writeJSON(w, 200, out)
	return nil
}

func (s *Server) publicUnlock(w http.ResponseWriter, r *http.Request) error {
	pc, err := s.publicLink(r)
	if err != nil {
		return err
	}
	var in struct{ Password string }
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	if pc.link.PwHash == nil {
		w.WriteHeader(204)
		return nil
	}
	ip := s.clientIP(r)
	key := "l:" + pc.token + ":" + ipKey(ip)
	if l, d := s.linkLock.Locked(key); l {
		return errTooMany(d)
	}
	if l, d := s.ipLock.Locked(ipKey(ip)); l {
		return errTooMany(d)
	}
	if !auth.VerifyPassword(in.Password, *pc.link.PwHash) {
		s.linkLock.Fail(key)
		s.ipLock.Fail(ipKey(ip))
		s.Audit.Log(0, "", ip, "link_unlock_failed", strconv.FormatInt(pc.link.ID, 10), "")
		return &apiError{Status: 401, Code: "unauthorized", Msg: "wrong password"}
	}
	s.linkLock.Reset(key)
	exp := time.Now().Add(12 * time.Hour)
	http.SetCookie(w, &http.Cookie{Name: s.linkCookieName(pc.link), Value: s.linkCookieValue(pc.link, exp.Unix()), Path: "/api/v1/public/" + pc.token,
		HttpOnly: true, Secure: s.Cfg.SecureCookies(), SameSite: http.SameSiteStrictMode, MaxAge: 12 * 3600})
	w.WriteHeader(204)
	return nil
}

func (s *Server) publicBrowse(w http.ResponseWriter, r *http.Request) error {
	pc, err := s.publicAuthed(r)
	if err != nil {
		return err
	}
	p := r.URL.Query().Get("path")
	if p == "" {
		p = "/"
	}
	cp, err := vfs.CleanVirtual(p)
	if err != nil {
		return err
	}
	q := r.URL.Query()
	off, lim := pageParams(r)
	res, err := s.pubBrowse(r, pc, cp, browseOpts{sort: q.Get("sort"), order: q.Get("order"), typ: q.Get("type"), offset: off, limit: lim})
	if err != nil {
		return err
	}
	writeJSON(w, 200, res)
	return nil
}

func (s *Server) pubItem(r *http.Request, pc *pubCtx) (*library.Item, string, error) {
	id, err := strconv.ParseInt(chi.URLParam(r, "id"), 10, 64)
	if err != nil {
		return nil, "", errNotFound()
	}
	it, err := s.Lib.Get(r.Context(), pubFilter, id)
	if err != nil {
		return nil, "", errNotFound()
	}
	if pc.album != nil {
		if !s.albumContains(r.Context(), pc.album.ID, it) {
			return nil, "", errNotFound()
		}
		if !pc.owner.RightsFor(it.Dir).Has(vfs.RShare) {
			return nil, "", errNotFound()
		}
		root, ok := vfs.RootOfReal(it.Path)
		if !ok {
			return nil, "", errNotFound()
		}
		abs, err := s.Res.Abs(it.Path, root)
		if err != nil {
			return nil, "", errNotFound()
		}
		return it, abs, nil
	}
	if it.Path != pc.link.Path && !strings.HasPrefix(it.Path, pc.link.Path+"/") {
		return nil, "", errNotFound()
	}
	if !pc.acc.RightsFor(it.Path).Has(vfs.RRead) {
		return nil, "", errNotFound()
	}
	abs, err := s.Res.Abs(it.Path, pc.link.Path)
	if err != nil {
		return nil, "", errNotFound()
	}
	return it, abs, nil
}

func (s *Server) publicThumb(w http.ResponseWriter, r *http.Request) error {
	pc, err := s.publicAuthed(r)
	if err != nil {
		return err
	}
	it, abs, err := s.pubItem(r, pc)
	if err != nil {
		return err
	}
	return s.serveThumb(w, r, it, abs, chi.URLParam(r, "size"))
}

func (s *Server) publicOriginal(w http.ResponseWriter, r *http.Request) error {
	pc, err := s.publicAuthed(r)
	if err != nil {
		return err
	}
	it, abs, err := s.pubItem(r, pc)
	if err != nil {
		return err
	}
	return s.serveOriginal(w, r, it, abs, pc.link.Download)
}

func (s *Server) publicPlayback(w http.ResponseWriter, r *http.Request) error {
	pc, err := s.publicAuthed(r)
	if err != nil {
		return err
	}
	it, abs, err := s.pubItem(r, pc)
	if err != nil {
		return err
	}
	base := "/api/v1/public/" + pc.token + "/media/" + strconv.FormatInt(it.ID, 10)
	return s.playback(r.Context(), w, it, abs, base+"/original", base+"/video")
}

func (s *Server) publicVideo(w http.ResponseWriter, r *http.Request) error {
	pc, err := s.publicAuthed(r)
	if err != nil {
		return err
	}
	it, _, err := s.pubItem(r, pc)
	if err != nil {
		return err
	}
	return s.serveTranscoded(w, r, it)
}

func (s *Server) publicDownload(w http.ResponseWriter, r *http.Request) error {
	pc, err := s.publicAuthed(r)
	if err != nil {
		return err
	}
	if !pc.link.Download {
		return errForbidden("download not allowed")
	}
	var in struct{ Paths []string }
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	if pc.album != nil {
		items, err := s.albumFiles(r.Context(), pc.album, pubFilter, true)
		if err != nil {
			return err
		}
		tok, err := s.buildItemsDownload(items, pc.album.Name+".zip", 0)
		if err != nil {
			return err
		}
		s.Audit.Log(0, "", s.clientIP(r), "link_download", strconv.FormatInt(pc.link.ID, 10), "")
		writeJSON(w, 200, map[string]string{"url": "/api/v1/fs/download/" + tok})
		return nil
	}
	if len(in.Paths) == 0 || len(in.Paths) > 5000 {
		return errBad("paths required (max 5000)")
	}
	var targets []dlTarget
	if pc.isFile {
		targets = append(targets, dlTarget{abs: pc.abs})
	} else {
		for _, p := range in.Paths {
			cp, err := vfs.CleanVirtual(p)
			if err != nil {
				return err
			}
			vp := pubPrefix
			if cp != "/" {
				vp += cp
			}
			t, abs, err := s.resolve(pc.acc, vp)
			if err != nil {
				return err
			}
			if t.IsVirtualNode() {
				return errBad("invalid path")
			}
			targets = append(targets, dlTarget{abs: abs, allowDir: s.readFilter(pc.acc)})
		}
	}
	tok, err := s.buildDownload(targets, 0)
	if err != nil {
		return err
	}
	s.Audit.Log(0, "", s.clientIP(r), "link_download", strconv.FormatInt(pc.link.ID, 10), "")
	writeJSON(w, 200, map[string]string{"url": "/api/v1/fs/download/" + tok})
	return nil
}

var _ = sql.ErrNoRows
var _ = media.CatImage
