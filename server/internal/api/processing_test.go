package api

import (
	"testing"

	"photorack/internal/load"
)

func TestAdminProcessing(t *testing.T) {
	e := newEnv(t)
	admin, bob := e.login("alice"), e.login("bob")
	if code, _ := bob.do("GET", "/admin/processing", nil, nil); code != 403 {
		t.Fatalf("non-admin read: %d", code)
	}
	code, b := admin.do("GET", "/admin/processing", nil, nil)
	got := jsonOf(t, b)
	if code != 200 || got["mode"] != "always" || got["lowPriority"] != true || got["workers"] != float64(1) || got["running"] != true {
		t.Fatalf("defaults: %d %s", code, b)
	}
	for _, bad := range []map[string]any{
		{"workers": 0, "mode": "always", "from": "01:00", "to": "07:00"},
		{"workers": 1, "mode": "never", "from": "01:00", "to": "07:00"},
		{"workers": 1, "mode": "window", "from": "1", "to": "07:00"},
	} {
		if code, b := admin.do("PUT", "/admin/processing", bad, nil); code != 400 {
			t.Errorf("%v accepted: %d %s", bad, code, b)
		}
	}
	code, b = admin.do("PUT", "/admin/processing", map[string]any{"workers": 1, "lowPriority": false, "mode": "paused", "from": "1:30", "to": "6:00"}, nil)
	got = jsonOf(t, b)
	if code != 200 || got["mode"] != "paused" || got["running"] != false || got["from"] != "01:30" || got["lowPriority"] != false {
		t.Fatalf("save: %d %s", code, b)
	}
	if st := e.srv.Load.Get(); st.Mode != load.ModePaused || st.LowPriority {
		t.Fatalf("not in effect: %+v", st)
	}
	// Stored: a restarted server picks the settings up again.
	e.srv.Load.Set(load.Defaults(1))
	e.srv.initProcessing()
	if st := e.srv.Load.Get(); st.Mode != load.ModePaused || st.From != "01:30" {
		t.Fatalf("not stored: %+v", st)
	}
}
