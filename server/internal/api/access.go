package api

import (
	"context"
	"net/http"
	"os"
	"path"
	"path/filepath"
	"strconv"
	"strings"
	"sync"
	"time"

	"photorack/internal/auth"
	"photorack/internal/db"
	"photorack/internal/library"
	"photorack/internal/media"
	"photorack/internal/vfs"
)

// ---- access snapshot ----

type aclCache struct {
	mu      sync.Mutex
	rs      *vfs.RuleSet
	missing map[string]bool
	at      time.Time
	owners  map[int64]ownerAcc
}

type ownerAcc struct {
	a  *vfs.Access
	at time.Time
}

// invalidateACL drops the cached rule set (call after any change to rules, groups or rule paths).
func (s *Server) invalidateACL() {
	s.acl.mu.Lock()
	s.acl.rs, s.acl.owners = nil, nil
	s.acl.mu.Unlock()
}

// ruleSet returns the cached shared rules and the set of rule folders missing on disk.
func (s *Server) ruleSet(ctx context.Context) (*vfs.RuleSet, map[string]bool, error) {
	s.acl.mu.Lock()
	defer s.acl.mu.Unlock()
	if s.acl.rs != nil && time.Since(s.acl.at) < 5*time.Second {
		return s.acl.rs, s.acl.missing, nil
	}
	rows, err := s.DB.R.QueryContext(ctx, `SELECT id, path, subject_type, subject_id, rights FROM shared_rules`)
	if err != nil {
		return nil, nil, err
	}
	var rules []vfs.Rule
	for rows.Next() {
		var r vfs.Rule
		var t string
		var rt int
		if err := rows.Scan(&r.ID, &r.Path, &t, &r.Subject, &rt); err != nil {
			rows.Close()
			return nil, nil, err
		}
		r.Type, r.Rights = vfs.SubjectUser, vfs.Rights(rt)
		if t == "group" {
			r.Type = vfs.SubjectGroup
		}
		rules = append(rules, r)
	}
	rows.Close()
	rs := vfs.NewRuleSet(rules)
	missing := map[string]bool{}
	for _, p := range rs.Paths {
		if st, err := os.Stat(filepath.Join(s.Res.Root, filepath.FromSlash(p))); err != nil || !st.IsDir() {
			missing[p] = true
		}
	}
	s.acl.rs, s.acl.missing, s.acl.at = rs, missing, time.Now()
	return rs, missing, nil
}

// userGroups returns the ids of the groups of a user, always including Everyone.
func (s *Server) userGroups(ctx context.Context, uid int64) (map[int64]bool, error) {
	g := map[int64]bool{vfs.EveryoneGroupID: true}
	rows, err := s.DB.R.QueryContext(ctx, `SELECT group_id FROM group_members WHERE user_id=?`, uid)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	for rows.Next() {
		var id int64
		if err := rows.Scan(&id); err != nil {
			return nil, err
		}
		g[id] = true
	}
	return g, rows.Err()
}

// accessFor builds the access snapshot of a user.
func (s *Server) accessFor(ctx context.Context, u *auth.User) (*vfs.Access, error) {
	rs, missing, err := s.ruleSet(ctx)
	if err != nil {
		return nil, err
	}
	groups, err := s.userGroups(ctx, u.ID)
	if err != nil {
		return nil, err
	}
	a := &vfs.Access{UserID: u.ID, Username: u.Username, IsAdmin: u.IsAdmin, FullAccess: u.FullAccessActive(), Groups: groups, Rules: rs, Missing: missing}
	gids := make([]any, 0, len(groups))
	for g := range groups {
		gids = append(gids, g)
	}
	args := append([]any{u.ID, u.ID}, gids...)
	rows, err := s.DB.R.QueryContext(ctx, `SELECT sh.id, o.username, sh.path, sh.rights, COALESCE(sh.grantee_group_id,0), COALESCE(g.name,'')
		FROM shares sh JOIN users o ON o.id=sh.owner_id LEFT JOIN user_groups g ON g.id=sh.grantee_group_id
		WHERE o.disabled=0 AND sh.owner_id<>? AND (sh.grantee_user_id=? OR sh.grantee_group_id IN (`+db.Placeholders(len(gids))+`)) ORDER BY sh.id`, args...)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	for rows.Next() {
		var rc vfs.Received
		var rt int
		if err := rows.Scan(&rc.ID, &rc.OwnerName, &rc.Rel, &rt, &rc.ViaGroupID, &rc.ViaGroup); err != nil {
			return nil, err
		}
		rc.Rights = vfs.Normalize(vfs.Rights(rt) & vfs.RGrantable)
		a.Received = append(a.Received, rc)
	}
	return a, rows.Err()
}

// ownerAccess returns the (briefly cached) access snapshot of a user by id; nil when
// the user is gone or disabled.
func (s *Server) ownerAccess(ctx context.Context, id int64) *vfs.Access {
	s.acl.mu.Lock()
	if c, ok := s.acl.owners[id]; ok && time.Since(c.at) < 2*time.Second {
		s.acl.mu.Unlock()
		return c.a
	}
	s.acl.mu.Unlock()
	var a *vfs.Access
	if u, err := s.Auth.GetUser(ctx, id); err == nil && !u.Disabled {
		a, _ = s.accessFor(ctx, u)
	}
	s.acl.mu.Lock()
	if s.acl.owners == nil {
		s.acl.owners = map[int64]ownerAcc{}
	}
	s.acl.owners[id] = ownerAcc{a, time.Now()}
	s.acl.mu.Unlock()
	return a
}

func (s *Server) access(r *http.Request) (*vfs.Access, error) {
	rq := getReq(r)
	if rq.acc != nil {
		return rq.acc, nil
	}
	a, err := s.accessFor(r.Context(), rq.User)
	if err != nil {
		return nil, err
	}
	a.OnPrivate = func(owner string) { s.notePrivate(r, owner) }
	rq.acc = a
	return a, nil
}

func filterFor(u *auth.User) library.Filter {
	return library.Filter{UserID: u.ID, Exts: u.Settings.VisibleExtensions,
		HideRaw: u.Settings.RawPairs == auth.RawPairsJPEG, HideRawPartner: u.Settings.RawPairs == auth.RawPairsRAW}
}

// folderFilterFor is filterFor for folders, albums and favorites: a folder that holds nothing
// visible but RAW files shows them even when their types are hidden.
func folderFilterFor(u *auth.User) library.Filter {
	f := filterFor(u)
	f.RawFallback = true
	return f
}

// resolve resolves a virtual path to a target and verified absolute path (if it has a disk location).
func (s *Server) resolve(a *vfs.Access, vpath string) (*vfs.Target, string, error) {
	t, err := a.Resolve(vpath)
	if err != nil {
		return nil, "", err
	}
	if t.IsVirtualNode() {
		return t, "", nil
	}
	abs, err := s.Res.Abs(t.Rel, t.Root)
	if err != nil {
		return t, "", err
	}
	if err := s.vaultGuard(a, t.Rel); err != nil {
		return t, "", err
	}
	return t, abs, nil
}

// ---- JSON shapes ----

type mediaJSON struct {
	ID           int64            `json:"id"`
	Path         *string          `json:"path"`
	Name         string           `json:"name"`
	Type         string           `json:"type"`
	Ext          string           `json:"ext"`
	Category     string           `json:"category"`
	Mime         string           `json:"mime"`
	Size         int64            `json:"size"`
	Width        *int             `json:"width"`
	Height       *int             `json:"height"`
	DurationMs   *int64           `json:"durationMs"`
	TakenAt      string           `json:"takenAt"`
	ModifiedAt   string           `json:"modifiedAt"`
	Favorite     bool             `json:"favorite"`
	HasRaw       bool             `json:"hasRaw"`
	RawID        *int64           `json:"rawId"`
	ThumbVersion string           `json:"thumbVersion"`
	Permission   string           `json:"permission"`
	Rights       vfs.RightsObject `json:"rights"`
}

type exifJSON struct {
	Make         *string  `json:"make"`
	Model        *string  `json:"model"`
	Lens         *string  `json:"lens"`
	ISO          *int     `json:"iso"`
	ExposureTime *string  `json:"exposureTime"`
	FNumber      *float64 `json:"fNumber"`
	FocalLength  *float64 `json:"focalLength"`
	Latitude     *float64 `json:"latitude"`
	Longitude    *float64 `json:"longitude"`
	VideoCodec   *string  `json:"videoCodec"`
	Orientation  *int     `json:"orientation"`
}

type albumRef struct {
	ID   int64  `json:"id"`
	Name string `json:"name"`
}

type mediaDetailJSON struct {
	mediaJSON
	Exif       exifJSON   `json:"exif"`
	FolderPath *string    `json:"folderPath"`
	Albums     []albumRef `json:"albums"`
	Place      *placeJSON `json:"place"`
	Faces      []faceJSON `json:"faces"`
}

func thumbVersion(fp string) string {
	if len(fp) > 8 {
		return fp[:8]
	}
	return fp
}

func baseMedia(it *library.Item) mediaJSON {
	return mediaJSON{
		ID: it.ID, Name: it.Name, Type: media.TypeOf(it.Category), Ext: it.Ext, Category: it.Category,
		Mime: media.MimeOf(it.Ext), Size: it.Size, Width: it.Width, Height: it.Height, DurationMs: it.DurationMs,
		TakenAt: rfc3339(time.Unix(it.TakenAt, 0)), ModifiedAt: rfc3339(time.Unix(0, it.MtimeNs)),
		Favorite: it.Favorite, HasRaw: it.RawID != nil, RawID: it.RawID, ThumbVersion: thumbVersion(it.FP),
	}
}

// toMedia converts an item; ok=false when the caller has no virtual path or no read right for it.
func toMedia(a *vfs.Access, it *library.Item) (mediaJSON, bool) {
	rights := a.RightsFor(it.Dir)
	vp, ok := a.VirtualFor(it.Path)
	if !ok || !rights.Has(vfs.RRead) {
		return mediaJSON{}, false
	}
	m := baseMedia(it)
	m.Path = &vp
	m.Permission, m.Rights = rights.Summary(), rights.Object()
	return m, true
}

// toMediaAlbum converts an item reachable through an album: items the caller cannot
// reach by folder get path null and read-only rights.
func toMediaAlbum(a *vfs.Access, it *library.Item) mediaJSON {
	if m, ok := toMedia(a, it); ok {
		return m
	}
	m := baseMedia(it)
	m.Permission, m.Rights = "read", vfs.RRead.Object()
	return m
}

func toMediaList(a *vfs.Access, items []library.Item) []mediaJSON {
	out := make([]mediaJSON, 0, len(items))
	for i := range items {
		if m, ok := toMedia(a, &items[i]); ok {
			out = append(out, m)
		}
	}
	return out
}

func fillDetail(m mediaJSON, it *library.Item) mediaDetailJSON {
	d := mediaDetailJSON{mediaJSON: m, Albums: []albumRef{}, Faces: []faceJSON{}}
	if m.Path != nil {
		f := path.Dir(*m.Path)
		d.FolderPath = &f
	}
	d.Exif = exifJSON{Make: it.Make, Model: it.Model, Lens: it.Lens, ISO: it.ISO, ExposureTime: it.Exposure, FNumber: it.FNumber,
		FocalLength: it.Focal, Latitude: it.Lat, Longitude: it.Lon, VideoCodec: it.VCodec, Orientation: it.Orientation}
	return d
}

func toDetail(a *vfs.Access, it *library.Item) (mediaDetailJSON, bool) {
	m, ok := toMedia(a, it)
	if !ok {
		return mediaDetailJSON{}, false
	}
	return fillDetail(m, it), true
}

// itemAccess is the result of resolving a media id for a caller.
type itemAccess struct {
	It        *library.Item
	A         *vfs.Access
	Abs       string
	AlbumOnly bool // reachable only through an album shared with the caller
	Rights    vfs.Rights
}

// itemAccessFor loads a media item and verifies the caller holds the rights `need` on its
// folder. Read-only needs are also satisfied through an album shared with the caller.
func (s *Server) itemAccessFor(r *http.Request, idStr string, need vfs.Rights) (*itemAccess, error) {
	id, err := strconv.ParseInt(idStr, 10, 64)
	if err != nil || id <= 0 {
		return nil, errNotFound()
	}
	a, err := s.access(r)
	if err != nil {
		return nil, err
	}
	u := getReq(r).User
	it, err := s.Lib.Get(r.Context(), filterFor(u), id)
	if err != nil {
		return nil, errNotFound()
	}
	need |= vfs.RRead
	rights := a.RightsFor(it.Dir)
	if rights.Has(vfs.RRead) {
		if a.FullAccess {
			if owner, ok := otherUserOf(it.Path, a.Username); ok {
				s.notePrivate(r, owner)
			}
		}
		if !rights.Has(need) {
			return nil, errForbidden("permission denied")
		}
		root, ok := a.RootFor(it.Path)
		if !ok {
			return nil, errNotFound()
		}
		abs, err := s.Res.Abs(it.Path, root)
		if err != nil {
			return nil, errNotFound()
		}
		return &itemAccess{It: it, A: a, Abs: abs, Rights: rights}, nil
	}
	if need == vfs.RRead && s.albumGrant(r.Context(), a, it) {
		root, ok := vfs.RootOfReal(it.Path)
		if !ok {
			return nil, errNotFound()
		}
		abs, err := s.Res.Abs(it.Path, root)
		if err != nil {
			return nil, errNotFound()
		}
		return &itemAccess{It: it, A: a, Abs: abs, AlbumOnly: true, Rights: vfs.RRead}, nil
	}
	return nil, errNotFound()
}

// itemForUser is the legacy coarse form of itemAccessFor (PermRead / PermWrite).
func (s *Server) itemForUser(r *http.Request, idStr string, need vfs.Perm) (*library.Item, *vfs.Access, string, error) {
	ia, err := s.itemAccessFor(r, idStr, need.Rights())
	if err != nil {
		return nil, nil, "", err
	}
	return ia.It, ia.A, ia.Abs, nil
}

// ---- folders ----

type folderJSON struct {
	Path              string           `json:"path"`
	Name              string           `json:"name"`
	ItemCount         int              `json:"itemCount"`
	FolderCount       int              `json:"folderCount"`
	CoverID           *int64           `json:"coverId"`
	CoverThumbVersion *string          `json:"coverThumbVersion"`
	CoverCustom       bool             `json:"coverCustom"`
	ModifiedAt        string           `json:"modifiedAt"`
	Permission        string           `json:"permission"`
	Shared            bool             `json:"shared"`
	Favorite          bool             `json:"favorite"`
	Rights            vfs.RightsObject `json:"rights"`
	Vault             *vaultRef        `json:"vault"`
}

// vaultRef marks a vault root folder; ID is only set for the owner.
type vaultRef struct {
	ID     *int64 `json:"id,omitempty"`
	Locked bool   `json:"locked"`
}

type breadcrumb struct {
	Name string `json:"name"`
	Path string `json:"path"`
}

// sharedMarks returns real paths of the user's folders that have shares or links.
func (s *Server) sharedMarks(ctx context.Context, userID int64) map[string]bool {
	m := map[string]bool{}
	for _, q := range []string{`SELECT path FROM shares WHERE owner_id=?`, `SELECT path FROM links WHERE owner_id=? AND path IS NOT NULL`} {
		rows, err := s.DB.R.QueryContext(ctx, q, userID)
		if err != nil {
			continue
		}
		for rows.Next() {
			var p string
			if rows.Scan(&p) == nil {
				m[p] = true
			}
		}
		rows.Close()
	}
	return m
}

// visibleSubdirs counts the subfolders of a folder the caller can list.
func (s *Server) visibleSubdirs(a *vfs.Access, rel, abs string) int {
	ents, err := os.ReadDir(abs)
	if err != nil {
		return 0
	}
	n := 0
	for _, e := range ents {
		if e.IsDir() && !vfs.IsIgnoredName(e.Name()) && a.Reach(rel+"/"+e.Name()) {
			n++
		}
	}
	return n
}

// folderFor describes the folder at real path rel with virtual path vp.
func (s *Server) folderFor(ctx context.Context, f library.Filter, a *vfs.Access, rel, vp, name string, marks map[string]bool, root string) (folderJSON, error) {
	rights := a.RightsFor(rel)
	fj := folderJSON{Path: vp, Name: name, Permission: rights.Summary(), Rights: rights.Object(), Shared: marks[rel], Favorite: !a.Public && s.isFolderFavorite(ctx, a.UserID, rel)}
	abs, err := s.Res.Abs(rel, root)
	if err != nil {
		return fj, err
	}
	st, err := os.Stat(abs)
	if err != nil {
		return fj, err
	}
	fj.ModifiedAt = rfc3339(st.ModTime())
	if rec := s.vaults.byPath(rel); rec != nil {
		// A vault root reveals nothing about its content: no counts, no cover. Only the owner
		// sees the id and, while the session has it unlocked, the item count.
		fj.Vault = &vaultRef{Locked: true}
		if rec.OwnerID == a.UserID {
			id := rec.ID
			fj.Vault.ID = &id
			if rq, ok := ctx.Value(reqKey).(*Req); ok && rq.Session != nil {
				if vs := s.vaults.storeFor(rec, rq.Session.ID, false); vs != nil {
					fj.Vault.Locked = false
					fj.ItemCount = vs.ItemCount()
				}
			}
		}
		return fj, nil
	}
	fj.FolderCount = s.visibleSubdirs(a, rel, abs)
	var scope *vfs.Scope
	if a.Limit != nil {
		scope = a.Limit
	} else if rel == vfs.SharedRoot || strings.HasPrefix(rel, vfs.SharedRoot+"/") {
		scope = &vfs.Scope{Trees: a.SharedTrees()}
	}
	fi, err := s.Lib.FolderInfo(ctx, f, rel, scope)
	if err != nil {
		return fj, err
	}
	fj.ItemCount = fi.ItemCount
	if fi.HasCover {
		id := fi.CoverID
		v := thumbVersion(fi.CoverFP)
		fj.CoverID, fj.CoverThumbVersion = &id, &v
		fj.CoverCustom = fi.CoverCustom
	}
	return fj, nil
}

// ---- download store ----

type dlItem struct {
	Abs      string
	Name     string
	IsDir    bool
	AllowDir func(abs string) bool // optional: skip subfolders the caller may not read
}

type dlEntry struct {
	// gen, if set, streams the response itself (vault downloads decrypt on the fly).
	gen     func(ctx context.Context, w http.ResponseWriter) error
	items   []dlItem
	expires time.Time
	name    string
	// owner is the user who created the token; 0 for public link downloads (bearer, but the
	// token is single use and short lived).
	owner int64
}

// maxDownloadsPerUser bounds the outstanding download tokens of one user.
const maxDownloadsPerUser = 50

type downloadStore struct {
	mu sync.Mutex
	m  map[string]*dlEntry
}

func newDownloadStore() *downloadStore { return &downloadStore{m: map[string]*dlEntry{}} }

func (d *downloadStore) put(e *dlEntry) string {
	tok := auth.RandomToken(24)
	d.mu.Lock()
	defer d.mu.Unlock()
	now := time.Now()
	count, oldest, oldestKey := 0, time.Time{}, ""
	for k, v := range d.m {
		if now.After(v.expires) {
			delete(d.m, k)
			continue
		}
		if e.owner != 0 && v.owner == e.owner {
			count++
			if oldestKey == "" || v.expires.Before(oldest) {
				oldest, oldestKey = v.expires, k
			}
		}
	}
	if count >= maxDownloadsPerUser {
		delete(d.m, oldestKey) // drop the user's oldest outstanding token
	}
	if len(d.m) > 20000 {
		return "" // global safety valve
	}
	e.expires = now.Add(5 * time.Minute)
	d.m[auth.HashToken(tok)] = e
	return tok
}

// take consumes a token. Tokens created by a user can only be redeemed by that user
// (uid 0 = unauthenticated request); a wrong caller does not burn the token.
func (d *downloadStore) take(tok string, uid int64) *dlEntry {
	d.mu.Lock()
	defer d.mu.Unlock()
	k := auth.HashToken(tok)
	e, ok := d.m[k]
	if !ok {
		return nil
	}
	if e.owner != 0 && e.owner != uid {
		return nil
	}
	delete(d.m, k)
	if time.Now().After(e.expires) {
		return nil
	}
	return e
}
