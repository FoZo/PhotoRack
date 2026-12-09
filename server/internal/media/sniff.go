package media

import (
	"bytes"
	"io"
	"os"
)

// sniffCoder inspects the first bytes of a file and returns the ImageMagick coder for its
// real image format, or "" when the content is not one of the supported raster formats.
// Only coders that are also in the policy allowlist are ever returned.
func sniffCoder(head []byte) string {
	switch {
	case bytes.HasPrefix(head, []byte{0xFF, 0xD8, 0xFF}):
		return "jpeg"
	case bytes.HasPrefix(head, []byte{0x89, 'P', 'N', 'G', '\r', '\n', 0x1A, '\n'}):
		return "png"
	case bytes.HasPrefix(head, []byte("GIF87a")), bytes.HasPrefix(head, []byte("GIF89a")):
		return "gif"
	case len(head) >= 12 && bytes.Equal(head[0:4], []byte("RIFF")) && bytes.Equal(head[8:12], []byte("WEBP")):
		return "webp"
	case bytes.HasPrefix(head, []byte{'I', 'I', 0x2A, 0x00}), bytes.HasPrefix(head, []byte{'M', 'M', 0x00, 0x2A}):
		return "tiff"
	case bytes.HasPrefix(head, []byte("BM")):
		return "bmp"
	case bytes.HasPrefix(head, []byte{0xFF, 0x0A}),
		bytes.HasPrefix(head, []byte{0x00, 0x00, 0x00, 0x0C, 'J', 'X', 'L', ' '}):
		return "jxl"
	case len(head) >= 12 && bytes.Equal(head[4:8], []byte("ftyp")):
		brand := string(head[8:12])
		switch brand {
		case "avif", "avis":
			return "avif"
		case "heic", "heix", "heim", "heis", "hevc", "hevx", "mif1", "msf1":
			return "heic"
		}
	}
	return ""
}

// CoderForFile returns the ImageMagick coder prefix for a file, preferring the format
// detected from its content (files are often misnamed, e.g. PNG or HEIC saved as .jpg)
// and falling back to the extension mapping.
func CoderForFile(path, ext string) string {
	if f, err := os.Open(path); err == nil {
		head := make([]byte, 32)
		n, _ := io.ReadFull(f, head)
		f.Close()
		if c := sniffCoder(head[:n]); c != "" {
			return c
		}
	}
	return coderPrefix[ext]
}
