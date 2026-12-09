package api

import (
	"fmt"
	"testing"
)

func TestQuotaReservedAtUploadCreate(t *testing.T) {
	e := newEnv(t)
	admin := e.login("alice")
	bob := e.login("bob")
	admin.mustJSON("PATCH", fmt.Sprintf("/admin/users/%d", e.userID("bob")), map[string]any{"quotaBytes": 20000}, 200)
	create := func(name string, size int) (int, map[string]any) {
		code, b := bob.do("POST", "/uploads", map[string]any{"directory": "/personal", "filename": name, "size": size}, nil)
		return code, jm(b)
	}
	if code, out := create("a.jpg", 12000); code != 200 {
		t.Fatalf("first reservation: %d %v", code, out)
	}
	// The first upload is still open: its size counts against the quota.
	if code, _ := create("b.jpg", 12000); code != 403 {
		t.Fatalf("parallel upload over quota = %d", code)
	}
	if code, _ := create("c.jpg", 7000); code != 200 {
		t.Fatalf("upload that still fits = %d", code)
	}
}

func TestUploadRefusedWhenDiskReserveWouldBeBroken(t *testing.T) {
	e := newEnv(t)
	bob := e.login("bob")
	e.srv.Cfg.MinFreeBytes = 1 << 60
	code, b := bob.do("POST", "/uploads", map[string]any{"directory": "/personal", "filename": "a.jpg", "size": 10}, nil)
	if code != 507 {
		t.Fatalf("upload without free space = %d %s", code, b)
	}
}

func TestUploadRelativePathNeedsCreateRights(t *testing.T) {
	e := newEnv(t)
	admin := e.login("alice")
	bob := e.login("bob")
	bobID := e.userID("bob")
	e.mkShared(admin, "/shared/Drop")
	e.mkShared(admin, "/shared/Drop/Hidden")
	admin.putRules(rule("/shared/Drop", "user", bobID, "read", "create"), rule("/shared/Drop/Hidden", "user", bobID))
	for _, name := range []string{"Hidden", "Nothere"} {
		code, b := bob.do("POST", "/uploads", map[string]any{"directory": "/shared/Drop", "filename": "x.jpg", "size": 10,
			"relativePath": name + "/Deeper/x.jpg", "conflict": "skip"}, nil)
		if name == "Hidden" && code != 403 {
			t.Fatalf("relativePath through a denied folder = %d %s", code, b)
		}
		if name == "Nothere" && code != 200 {
			t.Fatalf("relativePath through a new folder = %d %s", code, b)
		}
	}
}
