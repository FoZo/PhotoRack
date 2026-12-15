package library

import (
	"context"
	"math/rand"
	"path/filepath"
	"testing"

	"photorack/internal/db"
	"photorack/internal/vfs"
)

func seed(t *testing.T) *Lib {
	t.Helper()
	d, err := db.Open(filepath.Join(t.TempDir(), "t.db"))
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { d.Close() })
	ins := func(path, dir, name, stem, ext, cat string, taken int64) {
		_, err := d.W.Exec(`INSERT INTO media(path,dir,name,stem,ext,category,size,mtime_ns,fp,taken_at,created_at) VALUES(?,?,?,?,?,?,1,1,?,?,0)`,
			path, dir, name, stem, ext, cat, path, taken)
		if err != nil {
			t.Fatal(err)
		}
	}
	ins("users/alice/a/IMG_1.jpg", "users/alice/a", "IMG_1.jpg", "img_1", "jpg", "image", 100)
	ins("users/alice/a/IMG_1.CR2", "users/alice/a", "IMG_1.CR2", "img_1", "cr2", "raw", 100)
	ins("users/alice/a/IMG_2.CR2", "users/alice/a", "IMG_2.CR2", "img_2", "cr2", "raw", 200)
	ins("users/alice/a/clip.mp4", "users/alice/a", "clip.mp4", "clip", "mp4", "video", 300)
	ins("users/bob/b.jpg", "users/bob", "b.jpg", "b", "jpg", "image", 400)
	ins("shared/Family/f.jpg", "shared/Family", "f.jpg", "f", "jpg", "image", 500)
	ins("shared/Secret/s.jpg", "shared/Secret", "s.jpg", "s", "jpg", "image", 600)
	ins("shared/root.jpg", "shared", "root.jpg", "root", "jpg", "image", 700)
	return &Lib{DB: d}
}

func names(items []Item) map[string]bool {
	m := map[string]bool{}
	for _, it := range items {
		m[it.Name] = true
	}
	return m
}

func TestVisibilityFilter(t *testing.T) {
	l := seed(t)
	ctx := context.Background()
	dirQ := Query{Dir: "users/alice/a"}

	items, _ := l.List(ctx, Filter{}, dirQ)
	if len(items) != 4 {
		t.Fatalf("no filter: %d", len(items))
	}
	// Only JPEG: RAW and video are hidden but still counted nowhere.
	f := Filter{Exts: []string{"jpg", "jpeg"}}
	items, _ = l.List(ctx, f, dirQ)
	if n := names(items); len(n) != 1 || !n["IMG_1.jpg"] {
		t.Fatalf("jpg only: %v", n)
	}
	if c, _ := l.Count(ctx, f, dirQ); c != 1 {
		t.Fatalf("count %d", c)
	}
	// Empty list hides everything.
	if items, _ = l.List(ctx, Filter{Exts: []string{}}, dirQ); len(items) != 0 {
		t.Fatalf("empty visible list: %d", len(items))
	}
	// Hide RAW duplicates: IMG_1.CR2 is hidden behind IMG_1.jpg; IMG_2.CR2 has no sibling.
	f = Filter{HideRaw: true}
	items, _ = l.List(ctx, f, dirQ)
	n := names(items)
	if n["IMG_1.CR2"] || !n["IMG_2.CR2"] || !n["IMG_1.jpg"] || len(n) != 3 {
		t.Fatalf("hide raw: %v", n)
	}
	for _, it := range items {
		if it.Name == "IMG_1.jpg" && it.RawID == nil {
			t.Fatal("rawId missing on the visible sibling")
		}
		if it.Name == "IMG_2.CR2" && it.RawID != nil {
			t.Fatal("rawId on item without sibling")
		}
	}
	// If the JPEG itself is filtered out by extension, the RAW must not vanish just because of it.
	f = Filter{HideRaw: true, Exts: []string{"cr2"}}
	items, _ = l.List(ctx, f, dirQ)
	if n := names(items); len(n) != 2 || !n["IMG_1.CR2"] {
		t.Fatalf("raw with hidden jpg: %v", n)
	}
	// The other way round: the RAW of a pair is shown, its JPEG hidden; a JPEG without RAW stays.
	f = Filter{HideRawPartner: true}
	items, _ = l.List(ctx, f, dirQ)
	if n := names(items); n["IMG_1.jpg"] || !n["IMG_1.CR2"] || !n["IMG_2.CR2"] || len(n) != 3 {
		t.Fatalf("hide jpeg of pairs: %v", n)
	}
	// A hidden RAW type does not take its JPEG with it.
	f = Filter{HideRawPartner: true, Exts: []string{"jpg"}}
	items, _ = l.List(ctx, f, dirQ)
	if n := names(items); !n["IMG_1.jpg"] || len(n) != 1 {
		t.Fatalf("jpeg with hidden raw: %v", n)
	}
	// Counts and buckets use the same filter.
	b, _ := l.Buckets(ctx, Filter{HideRaw: true}, Query{Dir: "users/alice/a"})
	total := 0
	for _, x := range b {
		total += x.Count
	}
	if total != 3 {
		t.Fatalf("buckets total %d", total)
	}
	fi, _ := l.FolderInfo(ctx, Filter{Exts: []string{"mp4"}}, "users/alice", nil)
	if fi.ItemCount != 0 || !fi.HasCover {
		t.Fatalf("folder info %+v", fi)
	}
}

func TestRawFallback(t *testing.T) {
	l := seed(t)
	ctx := context.Background()
	for _, x := range [][3]string{{"R1.NEF", "nef", "raw"}, {"R2.DNG", "dng", "raw"}, {"c.mp4", "mp4", "video"}} {
		p := "users/alice/raws/" + x[0]
		if _, err := l.DB.W.Exec(`INSERT INTO media(path,dir,name,stem,ext,category,size,mtime_ns,fp,taken_at,created_at) VALUES(?,?,?,?,?,?,1,1,?,1,0)`,
			p, "users/alice/raws", x[0], x[0], x[1], x[2], p); err != nil {
			t.Fatal(err)
		}
	}
	list := func(f Filter, dir string) map[string]bool {
		t.Helper()
		items, err := l.List(ctx, f, Query{Dir: dir})
		if err != nil {
			t.Fatal(err)
		}
		if c, _ := l.Count(ctx, f, Query{Dir: dir}); c != len(items) {
			t.Fatalf("count %d, list %d", c, len(items))
		}
		return names(items)
	}
	jpg := Filter{Exts: []string{"jpg"}, HideRaw: true, RawFallback: true}
	// Nothing visible in the folder: its RAWs are shown, other hidden types are not.
	if n := list(jpg, "users/alice/raws"); len(n) != 2 || !n["R1.NEF"] || !n["R2.DNG"] {
		t.Fatalf("raw folder: %v", n)
	}
	fi, err := l.FolderInfo(ctx, jpg, "users/alice/raws", nil)
	if err != nil || fi.ItemCount != 2 || !fi.HasCover {
		t.Fatalf("raw folder info %+v %v", fi, err)
	}
	// A visible file in the folder keeps the RAWs hidden.
	if n := list(jpg, "users/alice/a"); len(n) != 1 || !n["IMG_1.jpg"] {
		t.Fatalf("mixed folder: %v", n)
	}
	// Without the option (timeline, search) and with an empty list nothing changes.
	if n := list(Filter{Exts: []string{"jpg"}}, "users/alice/raws"); len(n) != 0 {
		t.Fatalf("no fallback: %v", n)
	}
	if n := list(Filter{Exts: []string{}, RawFallback: true}, "users/alice/raws"); len(n) != 0 {
		t.Fatalf("empty list: %v", n)
	}
}

func TestScopeQueries(t *testing.T) {
	l := seed(t)
	ctx := context.Background()
	a := &vfs.Access{UserID: 1, Username: "alice", Groups: map[int64]bool{vfs.EveryoneGroupID: true},
		Rules: vfs.NewRuleSet([]vfs.Rule{
			{Path: "shared", Type: vfs.SubjectGroup, Subject: vfs.EveryoneGroupID, Rights: vfs.RRead},
			{Path: "shared/Secret", Type: vfs.SubjectGroup, Subject: vfs.EveryoneGroupID, Rights: 0},
		}),
		Received: []vfs.Received{{ID: 1, Rel: "users/bob", Rights: vfs.RRead}}}
	sc := a.Scope("all")
	items, err := l.List(ctx, Filter{}, Query{Scope: &sc})
	if err != nil {
		t.Fatal(err)
	}
	n := names(items)
	if n["s.jpg"] {
		t.Fatal("ACL none folder leaked")
	}
	for _, want := range []string{"IMG_1.jpg", "f.jpg", "root.jpg", "b.jpg"} {
		if !n[want] {
			t.Errorf("missing %s", want)
		}
	}
	sc = a.Scope("personal")
	items, _ = l.List(ctx, Filter{}, Query{Scope: &sc})
	if n := names(items); n["f.jpg"] || n["b.jpg"] || !n["clip.mp4"] {
		t.Fatalf("personal scope: %v", n)
	}
	// A sibling directory sharing a name prefix must not leak ("users/alice" vs "users/alice2").
	l.DB.W.Exec(`INSERT INTO media(path,dir,name,stem,ext,category,size,mtime_ns,fp,taken_at,created_at) VALUES('users/alice2/x.jpg','users/alice2','x.jpg','x','jpg','image',1,1,'z',1,0)`)
	items, _ = l.List(ctx, Filter{}, Query{Scope: &sc})
	if names(items)["x.jpg"] {
		t.Fatal("prefix collision leaked another user's file")
	}
}

// TestSharedScopeSQLMatchesBruteForce builds a random folder tree with random rules and
// checks that the SQL listing equals a per-item rights resolution.
func TestSharedScopeSQLMatchesBruteForce(t *testing.T) {
	d, err := db.Open(filepath.Join(t.TempDir(), "t.db"))
	if err != nil {
		t.Fatal(err)
	}
	defer d.Close()
	l := &Lib{DB: d}
	rnd := rand.New(rand.NewSource(11))
	var folders []string
	var gen func(p string, depth int)
	gen = func(p string, depth int) {
		folders = append(folders, p)
		if depth == 0 {
			return
		}
		for _, n := range []string{"a", "b", "a2", "a_b"} {
			if rnd.Intn(3) > 0 {
				gen(p+"/"+n, depth-1)
			}
		}
	}
	gen("shared", 4)
	for i, f := range folders {
		for j := 0; j < 2; j++ {
			name := "f" + string(rune('a'+j)) + ".jpg"
			if _, err := d.W.Exec(`INSERT INTO media(path,dir,name,stem,ext,category,size,mtime_ns,fp,taken_at,created_at) VALUES(?,?,?,?,?,?,1,1,?,?,0)`,
				f+"/"+name, f, name, "f", "jpg", "image", f+name, int64(i*10+j)); err != nil {
				t.Fatal(err)
			}
		}
	}
	rights := []vfs.Rights{0, vfs.RRead, vfs.RRead | vfs.RCreate, vfs.RAll}
	ctx := context.Background()
	for iter := 0; iter < 150; iter++ {
		var rules []vfs.Rule
		seen := map[string]bool{}
		for _, f := range folders {
			if rnd.Intn(4) != 0 {
				continue
			}
			typ, sub := vfs.SubjectGroup, []int64{vfs.EveryoneGroupID, 2}[rnd.Intn(2)]
			if rnd.Intn(3) == 0 {
				typ, sub = vfs.SubjectUser, 1
			}
			k := f + typ.String() + string(rune(sub))
			if seen[k] {
				continue
			}
			seen[k] = true
			rules = append(rules, vfs.Rule{Path: f, Type: typ, Subject: sub, Rights: rights[rnd.Intn(4)]})
		}
		a := &vfs.Access{UserID: 1, Username: "alice", Groups: map[int64]bool{vfs.EveryoneGroupID: true, 2: rnd.Intn(2) == 0}, Rules: vfs.NewRuleSet(rules)}
		sc := a.Scope("shared")
		items, err := l.List(ctx, Filter{}, Query{Scope: &sc})
		if err != nil {
			t.Fatal(err)
		}
		got := map[string]bool{}
		for _, it := range items {
			got[it.Path] = true
		}
		want := 0
		for _, f := range folders {
			if a.RightsFor(f).Has(vfs.RRead) {
				for _, n := range []string{"fa.jpg", "fb.jpg"} {
					want++
					if !got[f+"/"+n] {
						t.Fatalf("iter %d: %s/%s missing, rules %+v", iter, f, n, rules)
					}
				}
			}
		}
		if len(got) != want {
			t.Fatalf("iter %d: leaked items: got %d want %d, rules %+v", iter, len(got), want, rules)
		}
	}
}
