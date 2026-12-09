package vfs

import (
	"math/rand"
	"sort"
	"strings"
	"testing"
)

const (
	uAlice = int64(1)
	uBob   = int64(2)
	gFam   = int64(2)
	gKids  = int64(3)
)

func user(p string, id int64, r Rights) Rule {
	return Rule{Path: p, Type: SubjectUser, Subject: id, Rights: r}
}
func group(p string, id int64, r Rights) Rule {
	return Rule{Path: p, Type: SubjectGroup, Subject: id, Rights: r}
}

func acc(id int64, admin bool, rules []Rule, groups ...int64) *Access {
	g := map[int64]bool{EveryoneGroupID: true}
	for _, x := range groups {
		g[x] = true
	}
	return &Access{UserID: id, Username: "u", IsAdmin: admin, Groups: g, Rules: NewRuleSet(rules), Missing: map[string]bool{}}
}

func TestRightsParseAndSummary(t *testing.T) {
	r, err := ParseRights([]string{"create"})
	if err != nil || r != RRead|RCreate {
		t.Fatalf("create implies read: %v %v", r, err)
	}
	if r, _ := ParseRights(nil); r != 0 {
		t.Fatal("empty must stay empty")
	}
	if _, err := ParseRights([]string{"bogus"}); err == nil {
		t.Fatal("unknown right accepted")
	}
	if PermOf(RRead) != PermRead || PermOf(RRead|RShare) != PermWrite || PermOf(0) != PermNone {
		t.Fatal("summary")
	}
	o := (RRead | RMove).Object()
	if !o.Read || !o.Move || o.Create || o.Delete {
		t.Fatalf("object %+v", o)
	}
	if got := strings.Join(RAll.Names(), ","); got != "read,create,edit,move,delete,share" {
		t.Fatal(got)
	}
}

func TestResolutionAlgorithm(t *testing.T) {
	rules := []Rule{
		group("shared", EveryoneGroupID, RRead),
		group("shared/Family", gFam, RRead|RCreate),
		group("shared/Family", gKids, RRead|RDelete),
		user("shared/Family", uBob, RRead),                     // user rule beats the union of group rules
		group("shared/Family/Private", EveryoneGroupID, 0),     // explicit deny
		group("shared/Family/Private/Open", gFam, RRead|REdit), // re-grant below a deny
		group("shared/Closed", EveryoneGroupID, 0),
		user("shared/Closed", uAlice, RAll),
	}
	rs := NewRuleSet(rules)
	check := func(uid int64, groups []int64, rel string, want Rights) {
		t.Helper()
		g := map[int64]bool{EveryoneGroupID: true}
		for _, x := range groups {
			g[x] = true
		}
		if got, _, _ := rs.Resolve(uid, g, rel); got != want {
			t.Errorf("user %d groups %v %s = %v, want %v", uid, groups, rel, got.Names(), want.Names())
		}
	}
	check(uAlice, nil, "shared/x/y", RRead)                                     // Everyone at the root
	check(uAlice, []int64{gFam}, "shared/Family/a/b", RRead|RCreate)            // deepest folder wins
	check(uAlice, []int64{gFam, gKids}, "shared/Family", RRead|RCreate|RDelete) // union of groups
	check(uBob, []int64{gFam, gKids}, "shared/Family/z", RRead)                 // user beats groups
	check(uAlice, []int64{gFam}, "shared/Family/Private/x", 0)                  // deny
	check(uAlice, []int64{gFam}, "shared/Family/Private/Open/x", RRead|REdit)   // re-grant
	check(uBob, nil, "shared/Family/Private/Open", 0)                           // gFam-only rule does not apply, Private denies Everyone
	check(uAlice, nil, "shared/Closed/a", RAll)                                 // user rule beats Everyone deny
	check(uBob, nil, "shared/Closed/a", 0)
	check(uAlice, nil, "users/alice", 0) // outside the shared space
}

func TestAdminAndTraverse(t *testing.T) {
	rules := []Rule{group("shared/A/B/C", gFam, RRead)}
	adm := acc(9, true, rules)
	if adm.RightsFor("shared/anything/deep") != RAll || !adm.HasSharedAccess() {
		t.Fatal("admin must have all rights")
	}
	fam := acc(uAlice, false, rules, gFam)
	if fam.RightsFor("shared/A") != 0 || !fam.Traverse("shared/A") || !fam.Traverse("shared/A/B") || !fam.Traverse("shared") {
		t.Fatal("traverse chain")
	}
	if fam.Traverse("shared/A/B/C") || fam.RightsFor("shared/A/B/C/D") != RRead {
		t.Fatal("granted folder")
	}
	if fam.Traverse("shared/A/X") || fam.Traverse("shared/Other") {
		t.Fatal("unrelated folders must not be traversable")
	}
	if _, err := fam.Resolve("/shared/A"); err != nil {
		t.Fatal(err)
	}
	if tg, _ := fam.Resolve("/shared/A"); !tg.Traverse || tg.Rights != 0 {
		t.Fatalf("target %+v", tg)
	}
	if _, err := fam.Resolve("/shared/A/X"); err == nil {
		t.Fatal("unrelated resolved")
	}
	none := acc(uBob, false, rules)
	if none.HasSharedAccess() || none.Traverse("shared") {
		t.Fatal("no access must hide the shared root")
	}
	// A missing rule folder does not make anything traversable.
	m := acc(uAlice, false, rules, gFam)
	m.Missing = map[string]bool{"shared/A/B/C": true}
	if m.HasSharedAccess() || m.Traverse("shared/A") {
		t.Fatal("missing folder granted traversal")
	}
}

func TestContainsDenied(t *testing.T) {
	rules := []Rule{group("shared", EveryoneGroupID, RRead), group("shared/A/Hidden", EveryoneGroupID, 0), group("shared/B/Ok", EveryoneGroupID, RRead)}
	a := acc(uAlice, false, rules)
	if !a.ContainsDenied("shared/A") || !a.ContainsDenied("shared") || a.ContainsDenied("shared/B") || a.ContainsDenied("shared/A/Hidden") {
		t.Fatal("ContainsDenied")
	}
	if acc(1, true, rules).ContainsDenied("shared/A") {
		t.Fatal("admin")
	}
}

// inTrees evaluates a Scope the way the SQL clause does.
func inTrees(trees []Tree, p string) bool {
	under := func(prefix string) bool { return strings.HasPrefix(p, prefix+"/") }
	for _, t := range trees {
		if !under(t.Prefix) {
			continue
		}
		ok := true
		for _, e := range t.Excludes {
			if under(e) {
				ok = false
			}
		}
		if ok {
			return true
		}
	}
	return false
}

// TestScopeMatchesPerItemResolution compares the readable-prefix scope with a brute-force
// per-item resolution on randomly generated trees and rules.
func TestScopeMatchesPerItemResolution(t *testing.T) {
	rnd := rand.New(rand.NewSource(7))
	names := []string{"a", "b", "c"}
	var folders []string
	var gen func(prefix string, depth int)
	gen = func(prefix string, depth int) {
		folders = append(folders, prefix)
		if depth == 0 {
			return
		}
		for _, n := range names {
			if rnd.Intn(3) > 0 {
				gen(prefix+"/"+n, depth-1)
			}
		}
	}
	gen("shared", 4)
	sort.Strings(folders)
	rightsPool := []Rights{0, RRead, RRead | RCreate, RAll}
	for iter := 0; iter < 300; iter++ {
		var rules []Rule
		for _, f := range folders {
			if rnd.Intn(4) != 0 {
				continue
			}
			if rnd.Intn(2) == 0 {
				rules = append(rules, group(f, []int64{EveryoneGroupID, gFam, gKids}[rnd.Intn(3)], rightsPool[rnd.Intn(4)]))
			} else {
				rules = append(rules, user(f, []int64{uAlice, uBob}[rnd.Intn(2)], rightsPool[rnd.Intn(4)]))
			}
		}
		// De-duplicate (path, subject) like the DB constraint.
		seen := map[string]bool{}
		var uniq []Rule
		for _, r := range rules {
			k := r.Path + r.Type.String() + string(rune(r.Subject))
			if !seen[k] {
				seen[k] = true
				uniq = append(uniq, r)
			}
		}
		var groups []int64
		if rnd.Intn(2) == 0 {
			groups = append(groups, gFam)
		}
		if rnd.Intn(2) == 0 {
			groups = append(groups, gKids)
		}
		a := acc([]int64{uAlice, uBob}[rnd.Intn(2)], false, uniq, groups...)
		trees := a.SharedTrees()
		for _, f := range folders {
			item := f + "/file.jpg" // a media item directly inside the folder
			want := a.RightsFor(f).Has(RRead)
			if got := inTrees(trees, item); got != want {
				t.Fatalf("iter %d folder %s: scope=%v brute=%v rules=%+v trees=%+v", iter, f, got, want, uniq, trees)
			}
			// Traversal never grants more than listing: a readable folder is never "traverse".
			if want && a.Traverse(f) {
				t.Fatalf("readable folder %s flagged traverse-only", f)
			}
		}
		// Traverse correctness against brute force over descendants.
		for _, f := range folders {
			if a.RightsFor(f) != 0 {
				continue
			}
			want := false
			for _, d := range folders {
				if strings.HasPrefix(d, f+"/") && a.RightsFor(d).Has(RRead) {
					// only folders that carry a rule are grants; inherited rights cannot differ from f's (0)
					want = true
				}
			}
			if got := a.Traverse(f); got != want {
				t.Fatalf("iter %d traverse %s = %v, want %v (rules %+v)", iter, f, got, want, uniq)
			}
		}
	}
}

func TestFullAccessResolution(t *testing.T) {
	plain := &Access{UserID: 1, Username: "alice", Groups: map[int64]bool{EveryoneGroupID: true}}
	full := &Access{UserID: 1, Username: "alice", FullAccess: true, Groups: map[int64]bool{EveryoneGroupID: true}}
	if _, err := plain.Resolve("/users"); err == nil {
		t.Fatal("/users must not resolve without full access")
	}
	if _, err := plain.Resolve("/users/bob/x"); err == nil {
		t.Fatal("/users/bob must not resolve without full access")
	}
	if plain.RightsFor("users/bob/x") != 0 {
		t.Fatal("plain user must have no rights in another space")
	}
	root, err := full.Resolve("/users")
	if err != nil || root.Kind != KindUsersRoot || !root.IsVirtualNode() {
		t.Fatalf("/users: %v %+v", err, root)
	}
	var seen string
	full.OnPrivate = func(o string) { seen = o }
	tg, err := full.Resolve("/users/bob/Trips")
	if err != nil || tg.Rel != "users/bob/Trips" || tg.Root != "users/bob" || tg.Rights != RAll || seen != "bob" {
		t.Fatalf("/users/bob/Trips: %v %+v %q", err, tg, seen)
	}
	seen = ""
	if _, err := full.Resolve("/users/alice"); err != nil || seen != "" {
		t.Fatalf("own space via /users must not be flagged private: %v %q", err, seen)
	}
	if v, ok := full.VirtualFor("users/bob/a.jpg"); !ok || v != "/users/bob/a.jpg" {
		t.Fatalf("virtual for foreign file: %q %v", v, ok)
	}
	if v, _ := full.VirtualFor("users/alice/a.jpg"); v != "/personal/a.jpg" {
		t.Fatalf("own files keep /personal: %q", v)
	}
	if full.RightsFor("shared/Any/thing") != RAll || full.RightsFor("users") != 0 {
		t.Fatal("rights: shared all, bare users root none")
	}
	if !full.Scope("library").All || plain.Scope("library").All {
		t.Fatal("library scope only for full access")
	}
}
