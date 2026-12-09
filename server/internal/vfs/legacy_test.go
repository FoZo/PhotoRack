package vfs

import "testing"

// A partially migrated installation may still have the pre-rename internal directory: it must
// stay invisible and unreachable.
func TestLegacyInternalDirIgnored(t *testing.T) {
	if !IsIgnoredName(LegacyInternalDir) || !IsIgnoredName(InternalDir) || !IsIgnoredName(".photofolder-vault") {
		t.Fatal("internal names must be ignored")
	}
	r, err := NewResolver(t.TempDir())
	if err != nil {
		t.Fatal(err)
	}
	for _, rel := range []string{LegacyInternalDir, LegacyInternalDir + "/trash", InternalDir + "/trash"} {
		if _, err := r.Abs(rel, "users/alice"); err != ErrForbidden {
			t.Fatalf("%s: got %v, want ErrForbidden", rel, err)
		}
	}
}
