package api

import (
	"bytes"
	"encoding/json"
	"os"
	"path/filepath"
	"testing"
	"time"
)

// blank returns b the way Android hands it out: zeros from..to.
func blank(b []byte, from, to int) []byte {
	out := bytes.Clone(b)
	clear(out[from:to])
	return out
}

// restorePlace does what the app does: the block sums first, then the blocks asked for.
func (c *client) restorePlace(orig []byte) map[string]any {
	c.e.t.Helper()
	const bs = 4096
	blocks := []string{}
	at := func(i int) []byte { return orig[i*bs : min(len(orig), (i+1)*bs)] }
	for i := 0; i*bs < len(orig); i++ {
		blocks = append(blocks, sumOf(at(i)))
	}
	body := map[string]any{"size": len(orig), "sha1": sumOf(orig), "blockSize": bs, "blocks": blocks}
	code, out := c.json("POST", "/backup/places/restore", body)
	if code != 200 {
		c.e.t.Fatalf("restore: %d %v", code, out)
	}
	if out["status"] != "need" {
		return out
	}
	data := map[int][]byte{}
	for _, b := range out["blocks"].([]any) {
		data[int(b.(float64))] = at(int(b.(float64)))
	}
	body["data"] = data
	code, out = c.json("POST", "/backup/places/restore", body)
	if code != 200 {
		c.e.t.Fatalf("restore with data: %d %v", code, out)
	}
	return out
}

func (c *client) blankSizes(sizes ...int) []any {
	c.e.t.Helper()
	code, out := c.json("POST", "/backup/places/check", map[string]any{"sizes": sizes})
	if code != 200 {
		c.e.t.Fatalf("check: %d %v", code, out)
	}
	return out["sizes"].([]any)
}

func TestRestorePlace(t *testing.T) {
	e := newEnv(t)
	alice, bob := e.login("alice"), e.login("bob")
	orig := photo("a photo with its place")
	sent := blank(orig, 100, 180)
	up := func(c *client, dir, name string, b []byte) (int64, string) {
		t.Helper()
		_, out := c.upload(dir, name, b, map[string]any{"modifiedAt": "2024-05-01T10:00:00Z"})
		if out["status"] != "done" {
			t.Fatalf("upload: %v", out)
		}
		m := out["media"].(map[string]any)
		return int64(m["id"].(float64)), m["path"].(string)
	}
	id, _ := up(alice, "/personal", "IMG_1.jpg", sent)
	id2, _ := up(alice, "/shared/Family", "copy.jpg", sent)
	bobs, _ := up(bob, "/personal", "IMG_1.jpg", sent)
	other := photo("another photo, same len")[:len(orig)]
	up(alice, "/personal", "other.jpg", other)

	var fp string
	e.srv.DB.R.QueryRow(`SELECT fp FROM media WHERE id=?`, id).Scan(&fp)
	if _, err := e.srv.DB.W.Exec(`INSERT INTO faces(media_id,fp,x,y,w,h,score,landmarks,embedding) VALUES(?,?,0,0,1,1,1,x'00',x'00')`, id, fp); err != nil {
		t.Fatal(err)
	}
	thumb := e.srv.Thumbs.Path(fp, "sm")
	os.MkdirAll(filepath.Dir(thumb), 0o755)
	os.WriteFile(thumb, []byte("thumb"), 0o644)

	if got := alice.blankSizes(len(orig), 5); len(got) != 1 || int(got[0].(float64)) != len(orig) {
		t.Fatalf("sizes: %v", got)
	}
	if out := alice.restorePlace(orig); out["status"] != "done" || out["restored"].(float64) != 2 {
		t.Fatalf("restore: %v", out)
	}
	read := func(rel string) []byte {
		b, err := os.ReadFile(filepath.Join(e.root, rel))
		if err != nil {
			t.Fatal(err)
		}
		return b
	}
	if !bytes.Equal(read("users/alice/IMG_1.jpg"), orig) || !bytes.Equal(read("shared/Family/copy.jpg"), orig) {
		t.Fatal("the originals are not in place")
	}
	if !bytes.Equal(read("users/alice/other.jpg"), other) || !bytes.Equal(read("users/bob/IMG_1.jpg"), sent) {
		t.Fatal("other files were changed")
	}
	if st, _ := os.Stat(filepath.Join(e.root, "users/alice/IMG_1.jpg")); !st.ModTime().Equal(time.Date(2024, 5, 1, 10, 0, 0, 0, time.UTC)) {
		t.Fatalf("time changed: %v", st.ModTime())
	}
	// The same rows, also after the next scan; faces and thumbnails go along.
	for rel, want := range map[string]int64{"users/alice/IMG_1.jpg": id, "shared/Family/copy.jpg": id2, "users/bob/IMG_1.jpg": bobs} {
		if got, err := e.srv.Scan.IndexFile(t.Context(), rel); err != nil || got != want {
			t.Fatalf("%s: id %d, want %d (%v)", rel, got, want, err)
		}
	}
	var now, sum, ffp string
	e.srv.DB.R.QueryRow(`SELECT fp,sha1 FROM media WHERE id=?`, id).Scan(&now, &sum)
	e.srv.DB.R.QueryRow(`SELECT fp FROM faces WHERE media_id=?`, id).Scan(&ffp)
	if now == fp || ffp != now || sum != sumOf(orig) {
		t.Fatalf("fp %s -> %s, face %s, sha1 %s", fp, now, ffp, sum)
	}
	if !e.srv.Thumbs.Exists(now, "sm") {
		t.Fatal("thumbnail lost")
	}
	// Again: nothing left to do. The backup knows the original now.
	if out := alice.restorePlace(orig); out["status"] != "none" {
		t.Fatalf("second time: %v", out)
	}
	if _, out := alice.json("POST", "/backup/check", map[string]any{"sha1s": []string{sumOf(orig)}}); len(out["existing"].([]any)) != 1 {
		t.Fatalf("backup check: %v", out)
	}
}

func TestRestorePlaceOnlyOverBlanks(t *testing.T) {
	e := newEnv(t)
	alice, bob := e.login("alice"), e.login("bob")
	have := photo("what the server has")
	alice.upload("/personal", "a.jpg", have, nil)
	file := filepath.Join(e.root, "users/alice/a.jpg")

	// One other byte where the file is not blank: not the same photo.
	changed := bytes.Clone(have)
	changed[200] ^= 0xff
	if out := alice.restorePlace(changed); out["status"] != "none" {
		t.Fatalf("a changed file was taken: %v", out)
	}
	// Bob cannot learn about or change files of alice.
	if got := bob.blankSizes(len(have)); len(got) != 0 {
		t.Fatalf("bob sees %v", got)
	}
	if out := bob.restorePlace(changed); out["status"] != "none" {
		t.Fatalf("bob: %v", out)
	}
	if b, _ := os.ReadFile(file); !bytes.Equal(b, have) {
		t.Fatal("the file was changed")
	}
	// Wrong data and nonsense sizes are refused.
	for _, body := range []map[string]any{
		{"size": 10, "sha1": sumOf(have), "blockSize": 4096, "blocks": []string{}},
		{"size": 10, "sha1": sumOf(have), "blockSize": 1, "blocks": make([]string, 10)},
		{"size": 10, "sha1": sumOf(have), "blockSize": 4096, "blocks": []string{sumOf(have)}, "data": map[int][]byte{0: []byte("0123456789")}},
		{"size": 10, "sha1": sumOf(have), "blockSize": 4096, "blocks": []string{sumOf(have)}, "data": map[int][]byte{7: []byte("0123456789")}},
	} {
		if code, out := alice.json("POST", "/backup/places/restore", body); code != 400 {
			b, _ := json.Marshal(body)
			t.Fatalf("%s: %d %v", b, code, out)
		}
	}
}

func TestOnlyBlanked(t *testing.T) {
	for _, c := range []struct {
		have, orig string
		want       bool
	}{
		{"ab\x00\x00ef", "abcdef", true},
		{"abcdef", "abcdef", true},
		{"abXdef", "abcdef", false},
		{"\x00\x00\x00\x08free\x00\x00", "\x00\x00\x00\x08\xa9xyz\x12\x34", true},
		{"\x00\x00\x00\x08frex\x00\x00", "\x00\x00\x00\x08\xa9xyz\x12\x34", false},
		{"fre", "xyz", false},
		{"abc", "abcd", false},
	} {
		if got := onlyBlanked([]byte(c.have), []byte(c.orig)); got != c.want {
			t.Errorf("%q over %q: %v", c.orig, c.have, got)
		}
	}
}
