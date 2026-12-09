package vfs

import (
	"errors"
	"sort"
	"strings"
)

// Rights is a set of per-folder rights.
type Rights uint8

// Individual rights. Every non-empty set implies RRead (see Normalize).
const (
	RRead Rights = 1 << iota
	RCreate
	REdit
	RMove
	RDelete
	RShare
)

// RAll is the full set (owners, admins, "Manager" preset).
const RAll = RRead | RCreate | REdit | RMove | RDelete | RShare

// RGrantable is the set that can be granted by a user share (share is not).
const RGrantable = RAll &^ RShare

var rightNames = []struct {
	r Rights
	n string
}{{RRead, "read"}, {RCreate, "create"}, {REdit, "edit"}, {RMove, "move"}, {RDelete, "delete"}, {RShare, "share"}}

// ErrBadRight is returned by ParseRights for unknown names.
var ErrBadRight = errors.New("unknown right")

// Has reports whether all rights in x are present.
func (r Rights) Has(x Rights) bool { return r&x == x }

// Normalize makes every non-empty set contain read.
func Normalize(r Rights) Rights {
	if r != 0 {
		r |= RRead
	}
	return r
}

// Names returns the API names of the set in canonical order (never nil).
func (r Rights) Names() []string {
	out := []string{}
	for _, x := range rightNames {
		if r&x.r != 0 {
			out = append(out, x.n)
		}
	}
	return out
}

// ParseRights converts API names into a normalized set. Unknown names are rejected.
func ParseRights(names []string) (Rights, error) {
	var r Rights
	for _, n := range names {
		found := false
		for _, x := range rightNames {
			if x.n == n {
				r |= x.r
				found = true
			}
		}
		if !found {
			return 0, ErrBadRight
		}
	}
	return Normalize(r), nil
}

// Summary returns the legacy "none" | "read" | "write" summary.
func (r Rights) Summary() string {
	switch {
	case r == 0:
		return "none"
	case r == RRead:
		return "read"
	}
	return "write"
}

// RightsObject is the JSON object form of a rights set.
type RightsObject struct {
	Read   bool `json:"read"`
	Create bool `json:"create"`
	Edit   bool `json:"edit"`
	Move   bool `json:"move"`
	Delete bool `json:"delete"`
	Share  bool `json:"share"`
}

// Object returns the JSON object form.
func (r Rights) Object() RightsObject {
	return RightsObject{r.Has(RRead) && r != 0, r&RCreate != 0, r&REdit != 0, r&RMove != 0, r&RDelete != 0, r&RShare != 0}
}

// ---- legacy summary type (kept for callers that only need none/read/write) ----

// Perm is a coarse permission level (summary of a Rights set).
type Perm int

// Permission levels.
const (
	PermNone Perm = iota
	PermRead
	PermWrite
)

// String returns the API name of the permission.
func (p Perm) String() string {
	switch p {
	case PermRead:
		return "read"
	case PermWrite:
		return "write"
	}
	return "none"
}

// Rights converts a coarse level into the rights a caller must hold: read for
// PermRead, the full modifying set (create, edit, move, delete) for PermWrite.
func (p Perm) Rights() Rights {
	switch p {
	case PermRead:
		return RRead
	case PermWrite:
		return RRead | RCreate | REdit | RMove | RDelete
	}
	return 0
}

// PermOf returns the coarse level of a set.
func PermOf(r Rights) Perm {
	switch {
	case r == 0:
		return PermNone
	case r == RRead:
		return PermRead
	}
	return PermWrite
}

// ---- shared space rule set ----

// SubjectType says whether a rule applies to a user or a group.
type SubjectType uint8

// Subject types.
const (
	SubjectUser SubjectType = iota + 1
	SubjectGroup
)

// String returns the API/DB name.
func (t SubjectType) String() string {
	if t == SubjectGroup {
		return "group"
	}
	return "user"
}

// EveryoneGroupID is the id of the builtin group containing every user.
const EveryoneGroupID int64 = 1

// SharedRoot is the real path of the shared space.
const SharedRoot = "shared"

// Rule is one (folder, subject, rights) entry of the shared space ACL.
type Rule struct {
	ID      int64
	Path    string // real path: "shared" or "shared/<...>"
	Type    SubjectType
	Subject int64
	Rights  Rights
}

// RuleSet indexes rules by folder.
type RuleSet struct {
	byPath map[string][]Rule
	Paths  []string // sorted distinct folders that have rules
}

// NewRuleSet builds the index.
func NewRuleSet(rules []Rule) *RuleSet {
	rs := &RuleSet{byPath: map[string][]Rule{}}
	for _, r := range rules {
		rs.byPath[r.Path] = append(rs.byPath[r.Path], r)
	}
	for p := range rs.byPath {
		rs.Paths = append(rs.Paths, p)
	}
	sort.Strings(rs.Paths)
	return rs
}

// With returns a new rule set containing the rules of rs plus extra.
func (rs *RuleSet) With(extra []Rule) *RuleSet {
	var all []Rule
	if rs != nil {
		for _, p := range rs.Paths {
			all = append(all, rs.byPath[p]...)
		}
	}
	return NewRuleSet(append(all, extra...))
}

// RulesAt returns the rules attached to exactly this folder.
func (rs *RuleSet) RulesAt(path string) []Rule {
	if rs == nil {
		return nil
	}
	return rs.byPath[path]
}

// decide applies the rules of one folder to a user; ok=false when none apply.
func decideAt(rules []Rule, userID int64, groups map[int64]bool) (r Rights, src Rule, ok bool) {
	for _, x := range rules {
		if x.Type == SubjectUser && x.Subject == userID {
			return Normalize(x.Rights), x, true
		}
	}
	for _, x := range rules {
		if x.Type == SubjectGroup && groups[x.Subject] {
			if !ok || popcount(x.Rights) > popcount(src.Rights) {
				src = x
			}
			r |= x.Rights
			ok = true
		}
	}
	return Normalize(r), src, ok
}

func popcount(r Rights) int {
	n := 0
	for ; r != 0; r &= r - 1 {
		n++
	}
	return n
}

// Resolve walks from rel up to the shared root and returns the rights decided by
// the deepest folder that has at least one rule applying to the user, plus that
// rule (for explanation) and the folder it sits on. rel must be "shared" or below.
func (rs *RuleSet) Resolve(userID int64, groups map[int64]bool, rel string) (Rights, Rule, bool) {
	if rs == nil || !(rel == SharedRoot || strings.HasPrefix(rel, SharedRoot+"/")) {
		return 0, Rule{}, false
	}
	for p := rel; ; {
		if rules := rs.byPath[p]; len(rules) > 0 {
			if r, src, ok := decideAt(rules, userID, groups); ok {
				return r, src, true
			}
		}
		if p == SharedRoot {
			return 0, Rule{}, false
		}
		i := strings.LastIndexByte(p, '/')
		if i < 0 {
			return 0, Rule{}, false
		}
		p = p[:i]
	}
}
