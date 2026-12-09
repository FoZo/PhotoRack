package zipstream

import "testing"

func TestIsHiddenInternalNames(t *testing.T) {
	for _, n := range []string{".photorack", ".photofolder", ".photorack-vault", ".photofolder-vault"} {
		if !IsHidden(n) {
			t.Fatalf("%s must be hidden", n)
		}
	}
}
