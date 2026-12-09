package api

import (
	"os"
	"path/filepath"
	"sort"
	"strings"
	"testing"
	"time"
)

func TestTimelinePaginationAndCSP(t *testing.T) {
	e := newEnv(t)
	bob := e.login("bob")
	for _, n := range []string{"a.jpg", "b.jpg", "c.jpg"} {
		e.uploadID(bob, "/personal", n)
	}
	month := time.Now().UTC().Format("2006-01")
	all := bob.mustJSON("GET", "/timeline?month="+month, nil, 200)
	if len(all["media"].([]any)) != 3 || all["nextOffset"] != nil || all["total"].(float64) != 3 {
		t.Fatalf("default page: %v", all)
	}
	p1 := bob.mustJSON("GET", "/timeline?month="+month+"&limit=2", nil, 200)
	if len(p1["media"].([]any)) != 2 || p1["nextOffset"] != float64(2) {
		t.Fatalf("first page: %v", p1)
	}
	p2 := bob.mustJSON("GET", "/timeline?month="+month+"&limit=2&offset=2", nil, 200)
	if len(p2["media"].([]any)) != 1 || p2["nextOffset"] != nil {
		t.Fatalf("second page: %v", p2)
	}
	resp, _ := bob.raw("GET", "/meta/info", nil)
	if !strings.Contains(resp.Header.Get("Content-Security-Policy"), "object-src 'none'") {
		t.Fatal("CSP lacks object-src 'none'")
	}
	if pts := bob.mustJSON("GET", "/map", nil, 200); pts["truncated"] != false {
		t.Fatalf("map: %v", pts)
	}
}

// The scanner skips video-named files with non-container content (DASH manifests), names with
// backslashes/bidi characters and symlinks that leave their folder.
func TestScannerSkipsUnsafeFiles(t *testing.T) {
	e := newEnv(t)
	bob := filepath.Join(e.root, "users/bob")
	mpd := `<MPD xmlns="urn:mpeg:dash:schema:mpd:2011"><Period><BaseURL>file:///etc/</BaseURL></Period></MPD>`
	os.WriteFile(filepath.Join(bob, "evil.mp4"), []byte(mpd), 0o644)
	os.WriteFile(filepath.Join(bob, "back\\slash.jpg"), jpegBytes(), 0o644)
	os.WriteFile(filepath.Join(bob, "bidi‮gpj.jpg"), jpegBytes(), 0o644)
	os.WriteFile(filepath.Join(bob, "ok.jpg"), jpegBytes(), 0o644)
	os.MkdirAll(filepath.Join(bob, "sub"), 0o755)
	os.WriteFile(filepath.Join(bob, "sub", "inner.jpg"), jpegBytes(), 0o644)
	os.Symlink(filepath.Join(bob, "sub", "inner.jpg"), filepath.Join(bob, "link-inner.jpg"))
	os.Symlink(filepath.Join(bob, "ok.jpg"), filepath.Join(bob, "link-ok.jpg"))
	old := time.Now().Add(-time.Hour)
	for _, n := range []string{"evil.mp4", "back\\slash.jpg", "bidi‮gpj.jpg", "ok.jpg", "sub/inner.jpg"} {
		os.Chtimes(filepath.Join(bob, n), old, old)
	}
	if _, err := e.srv.Scan.SyncDir(t.Context(), "users/bob", true); err != nil {
		t.Fatal(err)
	}
	rows, _ := e.srv.DB.R.Query(`SELECT name FROM media WHERE dir='users/bob'`)
	var got []string
	for rows.Next() {
		var n string
		rows.Scan(&n)
		got = append(got, n)
	}
	rows.Close()
	sort.Strings(got)
	if strings.Join(got, ",") != "link-ok.jpg,ok.jpg" {
		t.Fatalf("indexed: %v", got)
	}
}
