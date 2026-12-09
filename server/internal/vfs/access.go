package vfs

import (
	"sort"
	"strings"
	"sync"
)

// Received describes a folder shared with the user by another user (directly or via a group).
type Received struct {
	ID         int64
	OwnerName  string
	Rel        string // real path of the shared folder
	Rights     Rights
	ViaGroupID int64  // 0 for direct user shares
	ViaGroup   string // group name for group shares
}

// Access is the per-request snapshot of everything a user may reach.
type Access struct {
	UserID   int64
	Username string
	IsAdmin  bool
	Groups   map[int64]bool // explicit groups plus Everyone
	Rules    *RuleSet       // shared space rules (nil = none)
	Missing  map[string]bool
	Received []Received
	// FullAccess is set only for effective full-access users (flag AND two-factor enabled):
	// they hold every right on the whole library, including all personal spaces.
	FullAccess bool
	// OnPrivate, when set, is called with the username whose personal space is entered
	// through a virtual path by a full-access user (audit hook).
	OnPrivate func(owner string)
	// Public marks the synthetic access of a public link: virtual paths are always the
	// "/with-me/<id>" form and never reveal the real location.
	Public bool
	// Deny lists real folders (and everything below them) that are invisible to this access
	// although a received/linked root covers them (nested denies of the link owner).
	Deny []string
	// Limit, when set, restricts folder statistics (counts, covers) to this scope.
	Limit *Scope

	once   sync.Once
	grants []string // sorted rule folders (existing) whose effective rights contain read

	treesOnce sync.Once
	trees     []Tree
}

// PersonalRoot returns the real path of the user's personal space.
func (a *Access) PersonalRoot() string { return "users/" + a.Username }

// sharedAll reports whether the user holds every right on the whole shared space.
func (a *Access) sharedAll() bool { return a.IsAdmin || a.FullAccess }

// UsersRoot is the real directory containing the personal spaces.
const UsersRoot = "users"

// inUsers reports whether rel lies inside some user's personal space (users/<name>[/...]).
func inUsers(rel string) bool {
	if !strings.HasPrefix(rel, UsersRoot+"/") || len(rel) <= len(UsersRoot)+1 {
		return false
	}
	return rel[len(UsersRoot)+1] != '/'
}

func isShared(rel string) bool { return rel == SharedRoot || strings.HasPrefix(rel, SharedRoot+"/") }

func (a *Access) prepare() {
	a.once.Do(func() {
		if a.Rules == nil || a.sharedAll() {
			return
		}
		for _, p := range a.Rules.Paths {
			if a.Missing[p] {
				continue
			}
			if r, _, _ := a.Rules.Resolve(a.UserID, a.Groups, p); r.Has(RRead) {
				a.grants = append(a.grants, p)
			}
		}
	})
}

// SharedRights resolves the rights on a real path inside the shared space.
func (a *Access) SharedRights(rel string) Rights {
	if !isShared(rel) {
		return 0
	}
	if a.sharedAll() {
		return RAll
	}
	r, _, _ := a.Rules.Resolve(a.UserID, a.Groups, rel)
	return r
}

// Denied reports whether rel lies in or below one of the Deny folders.
func (a *Access) Denied(rel string) bool {
	for _, d := range a.Deny {
		if rel == d || strings.HasPrefix(rel, d+"/") {
			return true
		}
	}
	return false
}

// RightsFor computes the caller's rights on a real relative path (personal, shared, received).
func (a *Access) RightsFor(rel string) Rights {
	if len(a.Deny) > 0 && a.Denied(rel) {
		return 0
	}
	pr := a.PersonalRoot()
	if rel == pr || strings.HasPrefix(rel, pr+"/") {
		return RAll
	}
	if a.FullAccess && inUsers(rel) {
		return RAll
	}
	var r Rights
	if isShared(rel) {
		r = a.SharedRights(rel)
	}
	for _, rc := range a.Received {
		if rel == rc.Rel || strings.HasPrefix(rel, rc.Rel+"/") {
			r |= rc.Rights
		}
	}
	return r
}

// PermForReal returns the coarse none/read/write summary of RightsFor.
func (a *Access) PermForReal(rel string) Perm { return PermOf(a.RightsFor(rel)) }

// Traverse reports whether a shared folder without rights still leads to accessible content below it.
func (a *Access) Traverse(rel string) bool {
	if !isShared(rel) || a.sharedAll() {
		return false
	}
	a.prepare()
	if len(a.grants) == 0 || a.SharedRights(rel) != 0 {
		return false
	}
	if rel == SharedRoot {
		return true
	}
	pre := rel + "/"
	i := sort.SearchStrings(a.grants, pre)
	return i < len(a.grants) && strings.HasPrefix(a.grants[i], pre)
}

// Reach reports whether a real path can be listed at all (rights, or traverse-only).
func (a *Access) Reach(rel string) bool {
	return a.RightsFor(rel) != 0 || a.Traverse(rel)
}

// HasSharedAccess reports whether anything inside the shared space is reachable.
func (a *Access) HasSharedAccess() bool {
	if a.sharedAll() {
		return true
	}
	a.prepare()
	return len(a.grants) > 0
}

// ContainsDenied reports whether a folder tree contains a nested folder (with its own
// rules) in which the user lacks read, i.e. the user cannot see all of it.
func (a *Access) ContainsDenied(rel string) bool { return len(a.DeniedBelow(rel)) > 0 }

// DeniedBelow lists the nested folders below rel (with their own rules) in which the user
// lacks read. Their whole subtrees are invisible to the user.
func (a *Access) DeniedBelow(rel string) []string {
	if a.sharedAll() || a.Rules == nil || !isShared(rel) {
		return nil
	}
	var out []string
	pre := rel + "/"
	ps := a.Rules.Paths
	for i := sort.SearchStrings(ps, pre); i < len(ps) && strings.HasPrefix(ps[i], pre); i++ {
		if a.Missing[ps[i]] {
			continue
		}
		if r, _, _ := a.Rules.Resolve(a.UserID, a.Groups, ps[i]); !r.Has(RRead) {
			out = append(out, ps[i])
		}
	}
	return out
}

// VirtualFor returns the best virtual path (personal > shared > with-me) for a real path.
func (a *Access) VirtualFor(rel string) (string, bool) {
	if a.Public {
		for _, rc := range a.Received {
			if rel == rc.Rel {
				return "/with-me/" + itoa(rc.ID), true
			}
			if strings.HasPrefix(rel, rc.Rel+"/") {
				return "/with-me/" + itoa(rc.ID) + rel[len(rc.Rel):], true
			}
		}
		return "", false
	}
	pr := a.PersonalRoot()
	if rel == pr {
		return "/personal", true
	}
	if strings.HasPrefix(rel, pr+"/") {
		return "/personal" + rel[len(pr):], true
	}
	if isShared(rel) && a.Reach(rel) {
		return "/" + rel, true
	}
	if a.FullAccess && (inUsers(rel)) {
		return "/" + rel, true
	}
	for _, rc := range a.Received {
		if rel == rc.Rel {
			return "/with-me/" + itoa(rc.ID), true
		}
		if strings.HasPrefix(rel, rc.Rel+"/") {
			return "/with-me/" + itoa(rc.ID) + rel[len(rc.Rel):], true
		}
	}
	return "", false
}

func itoa(n int64) string {
	if n == 0 {
		return "0"
	}
	neg := n < 0
	if neg {
		n = -n
	}
	var b [20]byte
	i := len(b)
	for n > 0 {
		i--
		b[i] = byte('0' + n%10)
		n /= 10
	}
	if neg {
		i--
		b[i] = '-'
	}
	return string(b[i:])
}

// Tree is a readable directory tree minus nested subtrees the user may not read.
type Tree struct {
	Prefix   string
	Excludes []string
}

// Scope describes the set of real locations readable by a user, for SQL listings.
type Scope struct {
	All      bool     // the whole library (full-access users only); the other fields are ignored
	Prefixes []string // plain directory trees (path LIKE prefix/%)
	Trees    []Tree   // shared space trees with nested denied subtrees removed
}

// SharedTrees returns the readable subtrees of the shared space: every folder whose
// effective rights contain read becomes a prefix unless an ancestor already covers it;
// nested folders without read become excludes of the covering prefix.
func (a *Access) SharedTrees() []Tree {
	a.treesOnce.Do(func() { a.trees = a.computeSharedTrees() })
	return a.trees
}

func (a *Access) computeSharedTrees() []Tree { return a.sharedTreesWith(RRead) }

// ShareScope is the set of real locations whose content this user may hand to others
// (album shares and public album links): everything in the personal space plus shared
// folders with the share right. Received folders can never be re-shared.
func (a *Access) ShareScope() Scope {
	if a.FullAccess {
		return Scope{All: true}
	}
	return Scope{Prefixes: []string{a.PersonalRoot()}, Trees: a.sharedTreesWith(RShare)}
}

func (a *Access) sharedTreesWith(need Rights) []Tree {
	if a.sharedAll() {
		return []Tree{{Prefix: SharedRoot}}
	}
	if a.Rules == nil {
		return nil
	}
	bounds := map[string]bool{SharedRoot: true}
	for _, p := range a.Rules.Paths {
		bounds[p] = true
	}
	list := make([]string, 0, len(bounds))
	for p := range bounds {
		list = append(list, p)
	}
	sort.Strings(list)
	status := make(map[string]bool, len(list))
	parent := make(map[string]string, len(list))
	for _, p := range list {
		r, _, _ := a.Rules.Resolve(a.UserID, a.Groups, p)
		status[p] = r.Has(need)
		for q := p; ; {
			i := strings.LastIndexByte(q, '/')
			if i < 0 {
				break
			}
			q = q[:i]
			if bounds[q] {
				parent[p] = q
				break
			}
		}
	}
	idx := map[string]int{}
	var trees []Tree
	for _, p := range list {
		if status[p] && (parent[p] == "" || !status[parent[p]]) {
			idx[p] = len(trees)
			trees = append(trees, Tree{Prefix: p})
		}
	}
	for _, p := range list {
		if status[p] || parent[p] == "" || !status[parent[p]] {
			continue
		}
		top := parent[p]
		for parent[top] != "" && status[parent[top]] {
			top = parent[top]
		}
		if i, ok := idx[top]; ok {
			trees[i].Excludes = append(trees[i].Excludes, p)
		}
	}
	return trees
}

// Scope builds the readable scope. which is "all", "personal", "shared" or "library"
// (the whole library; only meaningful for full-access users, see CanLibrary).
func (a *Access) Scope(which string) Scope {
	var s Scope
	if which == "library" {
		if a.FullAccess {
			return Scope{All: true}
		}
		return s
	}
	if which != "shared" {
		s.Prefixes = append(s.Prefixes, a.PersonalRoot())
	}
	if which != "personal" {
		s.Trees = a.SharedTrees()
	}
	if which == "all" {
		for _, rc := range a.Received {
			if rc.Rights.Has(RRead) {
				s.Prefixes = append(s.Prefixes, rc.Rel)
			}
		}
	}
	return s
}

// Kind classifies a resolved virtual path.
type Kind int

// Target kinds.
const (
	KindRoot Kind = iota
	KindWithMeRoot
	KindPersonal
	KindShared
	KindReceived
	KindUsersRoot // "/users": lists the personal spaces (full access only)
	KindUser      // "/users/<name>[/...]": another (or the own) personal space
)

// Target is a resolved virtual path.
type Target struct {
	Virtual  string
	Kind     Kind
	Rel      string // real relative path ("" for purely virtual nodes)
	Root     string // permission root the path must stay within
	Rights   Rights // rights on this path itself (0 = traverse-only)
	Traverse bool   // listable although the caller has no rights here
	ShareID  int64
}

// IsVirtualNode reports whether the target has no disk location ("/", "/with-me" or "/users").
func (t *Target) IsVirtualNode() bool {
	return t.Kind == KindRoot || t.Kind == KindWithMeRoot || t.Kind == KindUsersRoot
}

// Resolve maps a (cleaned) virtual path to a real location with rights.
func (a *Access) Resolve(vpath string) (*Target, error) {
	v, err := CleanVirtual(vpath)
	if err != nil {
		return nil, err
	}
	if v == "/" {
		return &Target{Virtual: v, Kind: KindRoot, Rights: RRead}, nil
	}
	parts := strings.Split(v[1:], "/")
	switch parts[0] {
	case "personal":
		root := a.PersonalRoot()
		rel := root
		if len(parts) > 1 {
			rel += "/" + strings.Join(parts[1:], "/")
		}
		return &Target{Virtual: v, Kind: KindPersonal, Rel: rel, Root: root, Rights: RAll}, nil
	case "shared":
		rel := SharedRoot
		if len(parts) > 1 {
			rel += "/" + strings.Join(parts[1:], "/")
		}
		r := a.SharedRights(rel)
		tr := false
		if r == 0 {
			if tr = a.Traverse(rel); !tr {
				return nil, ErrNotFound
			}
		}
		return &Target{Virtual: v, Kind: KindShared, Rel: rel, Root: SharedRoot, Rights: r, Traverse: tr}, nil
	case "users":
		if !a.FullAccess {
			return nil, ErrNotFound
		}
		if len(parts) == 1 {
			return &Target{Virtual: v, Kind: KindUsersRoot, Rights: RRead}, nil
		}
		name := parts[1]
		if name == "" || name[0] == '.' {
			return nil, ErrNotFound
		}
		root := UsersRoot + "/" + name
		rel := root
		if len(parts) > 2 {
			rel += "/" + strings.Join(parts[2:], "/")
		}
		if name != a.Username && a.OnPrivate != nil {
			a.OnPrivate(name)
		}
		return &Target{Virtual: v, Kind: KindUser, Rel: rel, Root: root, Rights: RAll}, nil
	case "with-me":
		if len(parts) == 1 {
			return &Target{Virtual: v, Kind: KindWithMeRoot, Rights: RRead}, nil
		}
		for _, rc := range a.Received {
			if itoa(rc.ID) == parts[1] {
				rel := rc.Rel
				if len(parts) > 2 {
					rel += "/" + strings.Join(parts[2:], "/")
				}
				if a.Denied(rel) {
					return nil, ErrNotFound
				}
				return &Target{Virtual: v, Kind: KindReceived, Rel: rel, Root: rc.Rel, Rights: rc.Rights, ShareID: rc.ID}, nil
			}
		}
		return nil, ErrNotFound
	}
	return nil, ErrNotFound
}

// RootFor returns the permission root a real path must stay inside for this user,
// used when only a real path is known (media ids).
func (a *Access) RootFor(rel string) (string, bool) {
	if a.Denied(rel) {
		return "", false
	}
	pr := a.PersonalRoot()
	if rel == pr || strings.HasPrefix(rel, pr+"/") {
		return pr, true
	}
	if isShared(rel) && a.Reach(rel) {
		return SharedRoot, true
	}
	if a.FullAccess && inUsers(rel) {
		return RootOfReal(rel)
	}
	best := ""
	for _, rc := range a.Received {
		if (rel == rc.Rel || strings.HasPrefix(rel, rc.Rel+"/")) && rc.Rights != 0 && len(rc.Rel) > len(best) {
			best = rc.Rel
		}
	}
	if best != "" {
		return best, true
	}
	return "", false
}

// RootOfReal returns the top-level permission root of a real path without any
// access check ("users/<name>" or "shared"). It is used for content whose access
// was already established by other means (albums).
func RootOfReal(rel string) (string, bool) {
	if isShared(rel) {
		return SharedRoot, true
	}
	if strings.HasPrefix(rel, "users/") {
		parts := strings.SplitN(rel, "/", 3)
		if len(parts) >= 2 && parts[1] != "" {
			return "users/" + parts[1], true
		}
	}
	return "", false
}
