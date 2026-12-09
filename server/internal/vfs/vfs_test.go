package vfs

import (
	"errors"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func TestCleanVirtual(t *testing.T) {
	good := map[string]string{
		"/": "/", "/personal": "/personal", "/personal/": "/personal", "/personal/a b/c": "/personal/a b/c",
		"/shared/Ünï/ф": "/shared/Ünï/ф", "/personal/a..b": "/personal/a..b", "/personal/%2e%2e": "/personal/%2e%2e",
	}
	for in, want := range good {
		got, err := CleanVirtual(in)
		if err != nil || got != want {
			t.Errorf("CleanVirtual(%q) = %q, %v; want %q", in, got, err, want)
		}
	}
	bad := []string{
		"", "personal", "../etc", "/personal/../../etc/passwd", "/personal/..", "/personal/./x", "/personal//x",
		"/personal/a\x00b", "/personal/a\\b", "/personal/a\nb", "/personal/\x7f", "/personal/.hidden", "/personal/.photorack/trash",
		"/personal/@eaDir", "/personal/Thumbs.db", "/personal/\xff\xfe", "/personal/a‮b", strings.Repeat("/a", 3000),
		"/personal/" + strings.Repeat("x", 256),
	}
	for _, in := range bad {
		if got, err := CleanVirtual(in); err == nil {
			t.Errorf("CleanVirtual(%q) accepted as %q", in, got)
		}
	}
}

func TestValidName(t *testing.T) {
	for _, n := range []string{"a", "IMG_1.jpg", "my photo (1).png", "ф.jpg"} {
		if err := ValidName(n); err != nil {
			t.Errorf("ValidName(%q): %v", n, err)
		}
	}
	for _, n := range []string{"", ".", "..", ".hidden", "a/b", "a\\b", "a\x00", "a\tb", "trailing ", "dot.", strings.Repeat("x", 256), "@eaDir", "Thumbs.db"} {
		if err := ValidName(n); err == nil {
			t.Errorf("ValidName(%q) accepted", n)
		}
	}
}

func setup(t *testing.T) (*Resolver, string, string) {
	t.Helper()
	root := t.TempDir()
	outside := t.TempDir()
	for _, d := range []string{"users/alice/Trips", "users/bob", "shared/Family", ".photorack/trash"} {
		if err := os.MkdirAll(filepath.Join(root, d), 0o755); err != nil {
			t.Fatal(err)
		}
	}
	os.WriteFile(filepath.Join(outside, "secret.jpg"), []byte("x"), 0o644)
	os.WriteFile(filepath.Join(root, "users/bob/private.jpg"), []byte("x"), 0o644)
	r, err := NewResolver(root)
	if err != nil {
		t.Fatal(err)
	}
	return r, root, outside
}

func TestResolverSymlinkEscape(t *testing.T) {
	r, root, outside := setup(t)
	os.Symlink(outside, filepath.Join(root, "users/alice/esc"))
	os.Symlink(filepath.Join(root, "users/bob"), filepath.Join(root, "users/alice/tobob"))
	os.Symlink(filepath.Join(root, ".photorack"), filepath.Join(root, "shared/internal"))
	os.Symlink("../../../../../../etc/passwd", filepath.Join(root, "users/alice/rel.jpg"))

	cases := []struct{ rel, root string }{
		{"users/alice/esc", "users/alice"},
		{"users/alice/esc/secret.jpg", "users/alice"},
		{"users/alice/tobob/private.jpg", "users/alice"}, // inside the data dir but another user's space
		{"shared/internal/trash", "shared"},
		{"users/alice/rel.jpg", "users/alice"},
		{"users/alice/esc/newfile.jpg", "users/alice"}, // creation below an escaping symlink
	}
	for _, c := range cases {
		if p, err := r.Abs(c.rel, c.root); err == nil {
			t.Errorf("Abs(%q) resolved to %q, expected rejection", c.rel, p)
		}
	}
	if p, err := r.Abs("users/alice/Trips", "users/alice"); err != nil || !strings.HasSuffix(p, "Trips") {
		t.Errorf("legit path rejected: %v %v", p, err)
	}
	if p, err := r.Abs("users/alice/Trips/new", "users/alice"); err != nil {
		t.Errorf("creation path rejected: %v %v", p, err)
	}
}

func TestResolverBadInput(t *testing.T) {
	r, _, _ := setup(t)
	for _, rel := range []string{"", "/etc/passwd", "users/alice/../bob", "users/alice/./x", "users//alice", "users/alice/\x00", ".photorack/trash", ".photorack"} {
		if _, err := r.Abs(rel, "users/alice"); err == nil {
			t.Errorf("Abs(%q) accepted", rel)
		}
	}
	// A path outside the stated permission root is refused even without symlinks.
	if _, err := r.Abs("users/bob/private.jpg", "users/alice"); err == nil {
		t.Errorf("cross-user path accepted")
	}
	if _, err := r.Abs("users/alice/Trips/x", "shared"); !errors.Is(err, ErrForbidden) && err == nil {
		t.Errorf("path outside root accepted")
	}
}

func access() *Access {
	rs := NewRuleSet([]Rule{
		{Path: "shared", Type: SubjectGroup, Subject: EveryoneGroupID, Rights: RRead},
		{Path: "shared/Family", Type: SubjectUser, Subject: 1, Rights: RRead | RCreate | REdit | RMove | RDelete},
		{Path: "shared/Secret", Type: SubjectGroup, Subject: EveryoneGroupID, Rights: 0},
	})
	return &Access{UserID: 1, Username: "alice", Groups: map[int64]bool{EveryoneGroupID: true}, Rules: rs,
		Received: []Received{{ID: 7, OwnerName: "bob", Rel: "users/bob/Holiday", Rights: RRead}}}
}

func TestPermissions(t *testing.T) {
	a := access()
	tests := []struct {
		rel  string
		want Perm
	}{
		{"users/alice", PermWrite}, {"users/alice/x/y.jpg", PermWrite},
		{"users/alicia/x.jpg", PermNone}, {"users/bob/private.jpg", PermNone},
		{"shared", PermRead}, {"shared/Docs/a.jpg", PermRead}, {"shared/Family/a.jpg", PermWrite}, {"shared/Secret/a.jpg", PermNone},
		{"users/bob/Holiday", PermRead}, {"users/bob/Holiday/2020/a.jpg", PermRead}, {"users/bob/Holidays/a.jpg", PermNone},
		{".photorack/trash", PermNone},
	}
	for _, tc := range tests {
		if got := a.PermForReal(tc.rel); got != tc.want {
			t.Errorf("PermForReal(%q) = %v, want %v", tc.rel, got, tc.want)
		}
	}
}

func TestResolveVirtual(t *testing.T) {
	a := access()
	tg, err := a.Resolve("/personal/Trips/x.jpg")
	if err != nil || tg.Rel != "users/alice/Trips/x.jpg" || tg.Rights != RAll || tg.Root != "users/alice" {
		t.Fatalf("personal: %+v %v", tg, err)
	}
	tg, err = a.Resolve("/with-me/7/2020")
	if err != nil || tg.Rel != "users/bob/Holiday/2020" || tg.Rights != RRead || tg.Root != "users/bob/Holiday" {
		t.Fatalf("received: %+v %v", tg, err)
	}
	if _, err = a.Resolve("/with-me/8"); err == nil {
		t.Error("unknown share resolved")
	}
	if _, err = a.Resolve("/shared/Secret/a.jpg"); err == nil {
		t.Error("denied shared folder resolved")
	}
	if _, err = a.Resolve("/users/bob"); err == nil {
		t.Error("raw real path resolved")
	}
	if _, err = a.Resolve("/personal/../../users/bob"); err == nil {
		t.Error("traversal resolved")
	}
	noShared := &Access{Username: "carol", UserID: 3, Groups: map[int64]bool{1: true}}
	if _, err = noShared.Resolve("/shared"); err == nil {
		t.Error("shared visible without access")
	}
	if vp, _ := a.VirtualFor("users/bob/Holiday/a.jpg"); vp != "/with-me/7/a.jpg" {
		t.Errorf("VirtualFor received = %q", vp)
	}
	if vp, ok := a.VirtualFor("shared/Secret/a.jpg"); ok {
		t.Errorf("VirtualFor hidden shared = %q", vp)
	}
}

func TestScope(t *testing.T) {
	a := access()
	s := a.Scope("all")
	want := map[string]bool{"users/alice": true, "users/bob/Holiday": true}
	if len(s.Prefixes) != len(want) {
		t.Fatalf("prefixes %v", s.Prefixes)
	}
	for _, p := range s.Prefixes {
		if !want[p] {
			t.Errorf("unexpected prefix %q", p)
		}
	}
	if len(s.Trees) != 1 || s.Trees[0].Prefix != "shared" || len(s.Trees[0].Excludes) != 1 || s.Trees[0].Excludes[0] != "shared/Secret" {
		t.Errorf("trees %+v", s.Trees)
	}
	if p := a.Scope("personal"); len(p.Prefixes) != 1 || len(p.Trees) != 0 {
		t.Errorf("personal scope %+v", p)
	}
}
