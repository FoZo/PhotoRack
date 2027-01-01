package develop

import (
	"bytes"
	"context"
	"os"
	"path/filepath"
	"sync/atomic"
	"testing"
	"time"
)

func waitFile(t *testing.T, p string) {
	t.Helper()
	for range 500 {
		if _, err := os.Stat(p); err == nil {
			return
		}
		time.Sleep(10 * time.Millisecond)
	}
	t.Fatalf("%s was not written", p)
}

// What was decoded once comes from the disk after a restart, and looks the same.
func TestDiskCache(t *testing.T) {
	dir := filepath.Join(t.TempDir(), "raw")
	var calls atomic.Int32
	start := func() *Engine {
		e := NewEngine(func(ctx context.Context, src string, o Decode) (*Image, error) {
			calls.Add(1)
			w, h := 400, 200
			if o.Half {
				w, h = 200, 100
			}
			img := gradient(w, h)
			for i, v := range img.Pix { // 16 bit, as LibRaw delivers
				img.Pix[i] = float32(uint16(v*65535)) * (1.0 / 65535)
			}
			return img, nil
		})
		e.Disk = NewDiskCache(dir, 1<<30)
		return e
	}
	ctx := context.Background()
	s, part := Settings{Exposure: 0.5, Denoise: 20}, Region{X: 0.25, Y: 0.25, W: 0.5, H: 0.5}
	use := func(e *Engine) [3][]byte {
		t.Helper()
		a, err := e.Preview(ctx, "fp1", "x.dng", s)
		if err != nil {
			t.Fatal(err)
		}
		b, err := e.Detail(ctx, "fp1", "x.dng", s, part)
		if err != nil {
			t.Fatal(err)
		}
		out := filepath.Join(t.TempDir(), "o.jpg")
		if err := e.RenderFile(ctx, "fp1", "x.dng", s, out); err != nil {
			t.Fatal(err)
		}
		c, _ := os.ReadFile(out)
		return [3][]byte{a, b, c}
	}
	first := use(start())
	waitFile(t, filepath.Join(dir, "fp1-half.raw16"))
	n := calls.Load()
	e := start()
	second := use(e)
	if calls.Load() != n {
		t.Fatalf("decoded %d times after the restart", calls.Load()-n)
	}
	for i := range first {
		if !bytes.Equal(first[i], second[i]) {
			t.Errorf("picture %d differs when it comes from the disk", i)
		}
	}
	if w, h := e.FullSize("fp1"); w != 400 || h != 200 {
		t.Errorf("full size %dx%d", w, h)
	}
	// A damaged file is decoded again.
	if err := os.Truncate(filepath.Join(dir, "fp1-half.raw16"), 1000); err != nil {
		t.Fatal(err)
	}
	if b, err := start().Preview(ctx, "fp1", "x.dng", s); err != nil || !bytes.Equal(b, first[0]) || calls.Load() != n+1 {
		t.Fatalf("after damage: %v, %d decodes", err, calls.Load()-n)
	}
	waitFile(t, filepath.Join(dir, "fp1-half.raw16"))
	e.Forget("fp1")
	if left, _ := os.ReadDir(dir); len(left) != 0 {
		t.Fatalf("left after Forget: %v", left)
	}
}

func TestDiskCacheLimits(t *testing.T) {
	dir := filepath.Join(t.TempDir(), "raw")
	img := gradient(100, 100) // 60 kB each
	d := NewDiskCache(dir, 150_000)
	for i, k := range []string{"a", "b"} {
		d.store(&cached{key: k, img: img}, "half")
		old := time.Now().Add(time.Duration(i-10) * time.Hour)
		os.Chtimes(d.path(k, "half"), old, old)
	}
	if d.load("a", "half") == nil { // now the most recently used
		t.Fatal("a is missing")
	}
	d.store(&cached{key: "c", img: img}, "half")
	if d.load("b", "half") != nil || d.load("a", "half") == nil || d.load("c", "half") == nil {
		t.Fatal("not the least recently used one was removed")
	}
	d.store(&cached{key: "../x", img: img}, "half")
	d.Sweep(func(k string) bool { return k == "c" })
	if left, _ := os.ReadDir(dir); len(left) != 1 || left[0].Name() != "c-half.raw16" {
		t.Fatalf("after the sweep: %v", left)
	}
	if NewDiskCache(dir, 0) != nil {
		t.Fatal("0 must turn it off")
	}
	if _, err := os.Stat(dir); !os.IsNotExist(err) {
		t.Fatal("the kept files stay when it is turned off")
	}
	var off *DiskCache
	off.store(&cached{key: "a", img: img}, "half")
	off.Remove("a")
	off.Sweep(func(string) bool { return false })
	if off.load("a", "half") != nil {
		t.Fatal("nil cache returned an image")
	}
}
