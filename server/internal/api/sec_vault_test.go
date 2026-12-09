package api

import (
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"
)

func TestVaultDeviceAddNeedsPassword(t *testing.T) {
	e := newEnv(t)
	e.vaultSetup()
	bob := e.login("bob")
	id, _ := bob.createVault("/personal/Private")
	if code, _ := bob.do("POST", vp(id, "/devices"), map[string]any{"name": "x"}, nil); code != 400 {
		t.Fatalf("device add without password = %d", code)
	}
	if code, _ := bob.do("POST", vp(id, "/devices"), map[string]any{"name": "x", "password": "wrong password here"}, nil); code != 400 {
		t.Fatalf("device add with wrong password = %d", code)
	}
	bob.mustJSON("POST", vp(id, "/devices"), map[string]any{"name": "x", "password": vpw}, 201)
}

func TestVaultLockoutCountersAreSeparatedPerSecretType(t *testing.T) {
	e := newEnv(t)
	e.vaultSetup()
	bob := e.login("bob")
	id, _ := bob.createVault("/personal/Private")
	dev := bob.mustJSON("POST", vp(id, "/devices"), map[string]any{"name": "d", "password": vpw}, 201)
	bob.mustJSON("POST", vp(id, "/lock"), nil, 200)
	e.srv.vaults.rlVault = newTestLimiter()
	e.srv.vaults.rlIP = newTestLimiter()
	for i := 0; i < 5; i++ {
		bob.do("POST", vp(id, "/unlock"), map[string]any{"password": "definitely wrong"}, nil)
	}
	if code, _ := bob.do("POST", vp(id, "/unlock"), map[string]any{"password": vpw}, nil); code != 429 {
		t.Fatalf("password should be locked: %d", code)
	}
	bob.unlock(id, map[string]any{"deviceId": dev["deviceId"], "deviceKey": dev["deviceKey"]}, 200)
}

// Recovery key and device key unlocks never depend on the registry copy of the KDF, and an
// interrupted password change (pending record) is recognised and committed.
func TestVaultKDFRegistryDesyncAndPendingRecord(t *testing.T) {
	e := newEnv(t)
	e.vaultSetup()
	bob := e.login("bob")
	id, rk := bob.createVault("/personal/Private")
	dev := bob.mustJSON("POST", vp(id, "/devices"), map[string]any{"name": "d", "password": vpw}, 201)
	bob.mustJSON("POST", vp(id, "/lock"), nil, 200)

	var good string
	e.srv.DB.R.QueryRow(`SELECT kdf FROM vaults WHERE id=?`, id).Scan(&good)
	var k map[string]any
	json.Unmarshal([]byte(good), &k)
	k["t"] = 1 // a registry copy that no longer matches the descriptor
	bad, _ := json.Marshal(k)
	if string(bad) == good {
		t.Skip("could not tamper with the KDF record of this format")
	}
	e.srv.DB.W.Exec(`UPDATE vaults SET kdf=? WHERE id=?`, string(bad), id)
	e.srv.vaults.reload()
	bob.unlock(id, map[string]any{"recoveryKey": rk}, 200)
	bob.mustJSON("POST", vp(id, "/lock"), nil, 200)
	bob.unlock(id, map[string]any{"deviceId": dev["deviceId"], "deviceKey": dev["deviceKey"]}, 200)
	bob.mustJSON("POST", vp(id, "/lock"), nil, 200)
	if code, _ := bob.do("POST", vp(id, "/unlock"), map[string]any{"password": vpw}, nil); code != 500 {
		t.Fatalf("password unlock must refuse a mismatching KDF record: %d", code)
	}
	// Crash after the descriptor write: the pending record equals the descriptor's KDF.
	e.srv.DB.W.Exec(`UPDATE vaults SET kdf_pending=? WHERE id=?`, good, id)
	e.srv.vaults.reload()
	bob.unlock(id, map[string]any{"password": vpw}, 200)
	var kdf string
	var pend *string
	e.srv.DB.R.QueryRow(`SELECT kdf, kdf_pending FROM vaults WHERE id=?`, id).Scan(&kdf, &pend)
	if kdf != good || pend != nil {
		t.Fatalf("pending change not committed: %s %v", kdf, pend)
	}
}

func TestVaultPartialsAreSweptAndPrivate(t *testing.T) {
	e := newEnv(t)
	dir := filepath.Join(e.root, "users/bob")
	old := filepath.Join(dir, ".pfv-exp-deadbeef0001")
	os.WriteFile(old, []byte("plaintext"), 0o600)
	past := os_time_hour_ago()
	os.Chtimes(old, past, past)
	e.srv.Scan.SyncDir(t.Context(), "users/bob", true)
	if _, err := os.Stat(old); !os.IsNotExist(err) {
		t.Fatal("stale plaintext partial not swept")
	}
	_ = fmt.Sprint
	_ = strings.TrimSpace
}

func os_time_hour_ago() (t time.Time) { return time.Now().Add(-2 * time.Hour) }

func TestVaultRegistryRowRemovedWithOwner(t *testing.T) {
	e := newEnv(t)
	e.vaultSetup()
	admin := e.login("alice")
	bob := e.login("bob")
	id, _ := bob.createVault("/personal/Private")
	if e.srv.vaults.get(id) == nil {
		t.Fatal("vault not registered")
	}
	if code, _ := admin.do("DELETE", fmt.Sprintf("/admin/users/%d", e.userID("bob")), nil, nil); code != 204 {
		t.Fatalf("delete user = %d", code)
	}
	var n int
	e.srv.DB.R.QueryRow(`SELECT COUNT(*) FROM vaults`).Scan(&n)
	if n != 0 || e.srv.vaults.get(id) != nil {
		t.Fatalf("vault registry row survived the owner (%d rows)", n)
	}
}
