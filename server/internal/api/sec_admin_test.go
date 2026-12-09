package api

import (
	"fmt"
	"testing"
)

// A non-full-access admin must not be able to take over (or remove) a full-access account.
func TestAdminCannotTakeOverFullAccessUser(t *testing.T) {
	e := newEnv(t)
	fa := e.login("alice") // admin, will be full access
	e.setFull("alice", true, true)
	bob := e.login("bob")
	if _, err := e.srv.DB.W.Exec(`UPDATE users SET is_admin=1 WHERE username='bob'`); err != nil {
		t.Fatal(err)
	}
	e.addUser("carol")
	e.setFull("carol", true, true)
	cid := e.userID("carol")
	path := fmt.Sprintf("/admin/users/%d", cid)

	for name, body := range map[string]map[string]any{
		"password":  {"password": "attacker-password-1"},
		"resetTotp": {"resetTotp": true},
		"disable":   {"disabled": true},
		"isAdmin":   {"isAdmin": false},
	} {
		if code, b := bob.do("PATCH", path, body, nil); code != 403 {
			t.Fatalf("%s by non-full-access admin = %d %s", name, code, b)
		}
	}
	if code, b := bob.do("DELETE", path, nil, nil); code != 403 {
		t.Fatalf("delete by non-full-access admin = %d %s", code, b)
	}
	// Harmless fields stay allowed for a plain admin.
	bob.mustJSON("PATCH", path, map[string]any{"displayName": "Carol"}, 200)
	// The full-access admin may still do all of it.
	fa.mustJSON("PATCH", path, map[string]any{"resetTotp": true}, 200)
	if e.auditCount("admin_totp_reset", "carol") != 1 {
		t.Fatal("TOTP reset not audited under its own action")
	}

	// Self password change through the admin endpoint is refused.
	if code, _ := fa.do("PATCH", fmt.Sprintf("/admin/users/%d", e.userID("alice")), map[string]any{"password": "another-password-1"}, nil); code != 400 {
		t.Fatalf("admin self password change = %d", code)
	}
	if code, _ := fa.do("DELETE", path, nil, nil); code != 204 {
		t.Fatalf("full-access admin deleting a user = %d", code)
	}
	fa.mustJSON("PATCH", fmt.Sprintf("/admin/users/%d", e.userID("bob")), map[string]any{"isAdmin": false}, 200)
	// The last full-access account cannot be demoted, disabled or deleted (guard runs in the update tx).
	aid := e.userID("alice")
	if code, _ := fa.do("PATCH", fmt.Sprintf("/admin/users/%d", aid), map[string]any{"fullAccess": false}, nil); code != 409 {
		t.Fatalf("demote last full-access = %d", code)
	}
	if code, _ := fa.do("PATCH", fmt.Sprintf("/admin/users/%d", aid), map[string]any{"isAdmin": false}, nil); code != 409 {
		t.Fatalf("demote last admin = %d", code)
	}
}
