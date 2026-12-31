package api

import (
	"fmt"
	"os"
	"path/filepath"
	"testing"
	"time"
)

// A vault locked while files are being imported stays open until they are all in, then closes.
func TestVaultImportSurvivesLock(t *testing.T) {
	e := newEnv(t)
	e.vaultSetup()
	bin := filepath.Join(t.TempDir(), "magick")
	if err := os.WriteFile(bin, []byte("#!/bin/sh\nsleep 0.1\nexit 1\n"), 0o755); err != nil {
		t.Fatal(err)
	}
	e.srv.Tools.Magick = bin
	bob := e.login("bob")
	id, _ := bob.createVault("/personal/V")
	inbox := filepath.Join(e.root, "users/bob/Inbox")
	os.MkdirAll(inbox, 0o755)
	paths := []string{}
	for i := range 6 {
		name := fmt.Sprintf("%d.jpg", i)
		if err := os.WriteFile(filepath.Join(inbox, name), realJPEG(30+i, 20, byte(i)), 0o644); err != nil {
			t.Fatal(err)
		}
		paths = append(paths, "/personal/Inbox/"+name)
	}
	done := make(chan map[string]any, 1)
	go func() {
		done <- bob.mustJSON("POST", vp(id, "/import"), map[string]any{"paths": paths, "mode": "copy"}, 200)
	}()
	for start := time.Now(); ; time.Sleep(5 * time.Millisecond) {
		if in, _ := filepath.Glob(filepath.Join(e.root, "users/bob/V/*.pfv")); len(in) > 0 {
			break
		}
		if time.Since(start) > 10*time.Second {
			t.Fatal("the import did not start")
		}
	}
	if code, b := bob.do("POST", vp(id, "/lock"), nil, nil); code >= 300 {
		t.Fatalf("lock: %d %s", code, b)
	}
	select {
	case res := <-done:
		t.Fatalf("the import ended before the lock: %v", res)
	default:
	}
	res := <-done
	for _, r := range res["results"].([]any) {
		if r.(map[string]any)["error"] != nil {
			t.Fatalf("import: %v", res)
		}
	}
	if code, _ := bob.do("GET", vp(id, "/browse"), nil, nil); code != 423 {
		t.Fatalf("the vault is still open: %d", code)
	}
}
