package media

import (
	"os"
	"path/filepath"
	"testing"
)

func TestSniffCoder(t *testing.T) {
	cases := map[string][]byte{
		"jpeg": {0xFF, 0xD8, 0xFF, 0xE0},
		"png":  {0x89, 'P', 'N', 'G', '\r', '\n', 0x1A, '\n'},
		"gif":  []byte("GIF89a...."),
		"webp": []byte("RIFF\x00\x00\x00\x00WEBPVP8 "),
		"tiff": {'I', 'I', 0x2A, 0x00},
		"heic": []byte("\x00\x00\x00\x18ftypheic\x00\x00\x00\x00"),
		"avif": []byte("\x00\x00\x00\x1cftypavif\x00\x00\x00\x00"),
		"":     []byte("push graphic-context"), // MVG must never be detected
	}
	for want, head := range cases {
		if got := sniffCoder(head); got != want {
			t.Errorf("sniffCoder(%q) = %q, want %q", head, got, want)
		}
	}
}

func TestCoderForFileMisnamed(t *testing.T) {
	dir := t.TempDir()
	p := filepath.Join(dir, "screenshot.jpg")
	if err := os.WriteFile(p, []byte{0x89, 'P', 'N', 'G', '\r', '\n', 0x1A, '\n', 0, 0}, 0o600); err != nil {
		t.Fatal(err)
	}
	if got := CoderForFile(p, "jpg"); got != "png" {
		t.Fatalf("got %q, want png", got)
	}
	unknown := filepath.Join(dir, "x.jpg")
	os.WriteFile(unknown, []byte("not an image"), 0o600)
	if got := CoderForFile(unknown, "jpg"); got != "jpeg" {
		t.Fatalf("fallback got %q, want jpeg", got)
	}
}
