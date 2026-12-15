package dedupe

import (
	"os"
	"path/filepath"
	"testing"
	"time"
)

func write(t *testing.T, p, s string) {
	t.Helper()
	if err := os.WriteFile(p, []byte(s), 0o644); err != nil {
		t.Fatal(err)
	}
}

func read(t *testing.T, p string) string {
	t.Helper()
	b, err := os.ReadFile(p)
	if err != nil {
		t.Fatal(err)
	}
	return string(b)
}

func TestPlace(t *testing.T) {
	d := t.TempDir()
	src := filepath.Join(d, "a.jpg")
	write(t, src, "photo")
	caps := Probe(d)
	t.Logf("filesystem of the test dir: %+v", caps)

	p := New(Defaults())
	m, err := p.Place(src, filepath.Join(d, "b.jpg"), time.Unix(1_600_000_000, 0))
	if err != nil {
		t.Fatal(err)
	}
	want := Hardlink
	if caps.Reflink {
		want = Reflink
	}
	if m != want || read(t, filepath.Join(d, "b.jpg")) != "photo" {
		t.Fatalf("auto placed with %q, want %q", m, want)
	}
	// Never replaces a file.
	if _, err := p.Place(src, filepath.Join(d, "b.jpg"), time.Time{}); !os.IsExist(err) {
		t.Fatalf("existing destination: %v", err)
	}
	// Deleting the original leaves the placed file intact.
	os.Remove(src)
	if read(t, filepath.Join(d, "b.jpg")) != "photo" {
		t.Fatal("placed file lost its content")
	}

	write(t, src, "photo")
	if !caps.Reflink {
		p.Set(Settings{Mode: ModeReflink})
		if _, err := p.Place(src, filepath.Join(d, "c.jpg"), time.Time{}); err != ErrUnsupported {
			t.Fatalf("reflink only on %s: %v", caps.FS, err)
		}
		p.Set(Settings{Mode: ModeReflink, AllowCopy: true})
		m, err := p.Place(src, filepath.Join(d, "c.jpg"), time.Unix(1_600_000_000, 0))
		if err != nil || m != Copy || read(t, filepath.Join(d, "c.jpg")) != "photo" || SameFile(src, filepath.Join(d, "c.jpg")) {
			t.Fatalf("copy: %q %v", m, err)
		}
		if st, _ := os.Stat(filepath.Join(d, "c.jpg")); st.ModTime().Unix() != 1_600_000_000 {
			t.Fatal("copy keeps the given time")
		}
	}
	p.Set(Settings{Mode: ModeOff, AllowCopy: true})
	if _, err := p.Place(src, filepath.Join(d, "e.jpg"), time.Time{}); err != ErrUnsupported {
		t.Fatal("off places nothing")
	}
}

func TestMerge(t *testing.T) {
	d := t.TempDir()
	a, b, c := filepath.Join(d, "a.jpg"), filepath.Join(d, "b.jpg"), filepath.Join(d, "c.jpg")
	big := string(make([]byte, 64<<10)) // not inline: small files can live inside btrfs metadata
	write(t, a, "same bytes"+big)
	write(t, b, "same bytes"+big)
	write(t, c, "other byte"+big)
	caps := Probe(d)
	p := New(Defaults())

	if _, err := p.Merge(a, c, true); !IsDiffers(err) {
		t.Fatalf("different files merged: %v", err)
	}
	if read(t, c) != "other byte"+big {
		t.Fatal("different file changed")
	}
	if !caps.Dedupe {
		if _, err := p.Merge(a, b, false); err != ErrUnsupported {
			t.Fatalf("without hard links and block sharing nothing happens: %v", err)
		}
	}
	r, err := p.Merge(a, b, true)
	if err != nil {
		t.Fatal(err)
	}
	if caps.Dedupe {
		if r.Method != Reflink || SameFile(a, b) {
			t.Fatalf("expected shared blocks: %+v", r)
		}
	} else if r.Method != Hardlink || !SameFile(a, b) || r.Bytes != int64(len("same bytes"+big)) {
		t.Fatalf("expected a hard link: %+v", r)
	}
	if read(t, b) != "same bytes"+big {
		t.Fatal("merged file lost its content")
	}
	if r, err := p.Merge(a, b, true); err != nil || r.Method != None {
		t.Fatalf("merging again does nothing: %+v %v", r, err)
	}
}
