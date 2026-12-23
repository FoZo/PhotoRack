package media

import (
	"context"
	"image"
	"image/jpeg"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"testing"
)

func TestJPEGSizeHint(t *testing.T) {
	for _, c := range []struct {
		w, h int64
		edge int
		want string
	}{
		{22000, 4000, 2560, "3840x698"},
		{4000, 22000, 2560, "698x3840"},
		{7728, 5152, 2560, "3840x2560"},
		{2000, 1500, 2560, "2000x1500"}, // smaller than the thumbnail
		{60000, 10, 360, "540x1"},
	} {
		if got := jpegSizeHint(c.w, c.h, c.edge); got != c.want {
			t.Errorf("%dx%d for %d: %s, want %s", c.w, c.h, c.edge, got, c.want)
		}
	}
}

// A panorama gets its large preview without being decoded at full size.
func TestPanoramaThumb(t *testing.T) {
	magick, err := exec.LookPath("magick")
	if err != nil {
		t.Skip("ImageMagick 7 is not installed")
	}
	dir := t.TempDir()
	src := filepath.Join(dir, "pano.jpg")
	f, err := os.Create(src)
	if err != nil {
		t.Fatal(err)
	}
	if err := jpeg.Encode(f, image.NewGray(image.Rect(0, 0, 12000, 1500)), nil); err != nil {
		t.Fatal(err)
	}
	f.Close()
	th := NewThumbs(&Tools{Magick: magick}, dir, 1)
	p, err := th.Ensure(context.Background(), "abcd", "lg", src, "jpg", CatImage, 0)
	if err != nil {
		t.Fatal(err)
	}
	if out, _ := exec.Command(magick, "identify", "-format", "%wx%h", p).Output(); strings.TrimSpace(string(out)) != "2560x320" {
		t.Errorf("size %s", out)
	}
}
