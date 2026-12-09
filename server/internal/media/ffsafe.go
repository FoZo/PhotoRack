package media

import (
	"bytes"
	"errors"
	"io"
	"os"
)

// ErrUnknownContainer is returned when a video file does not start with a known
// media container signature. Such files are never handed to ffmpeg/ffprobe, because
// text-like inputs (DASH MPD, HLS playlists, concat lists) make the demuxers open
// arbitrary files or URLs referenced by the content.
var ErrUnknownContainer = errors.New("unknown or unsafe video container")

// SniffContainer maps the first bytes of a file to an ffmpeg demuxer name, or "" when
// the content is not a recognised binary media container.
func SniffContainer(head []byte) string {
	n := len(head)
	switch {
	case n >= 12 && bytes.Equal(head[4:8], []byte("ftyp")):
		return "mov"
	case n >= 12 && (bytes.Equal(head[4:8], []byte("moov")) || bytes.Equal(head[4:8], []byte("mdat")) ||
		bytes.Equal(head[4:8], []byte("free")) || bytes.Equal(head[4:8], []byte("wide")) ||
		bytes.Equal(head[4:8], []byte("skip")) || bytes.Equal(head[4:8], []byte("pnot"))):
		return "mov"
	case bytes.HasPrefix(head, []byte{0x1A, 0x45, 0xDF, 0xA3}):
		return "matroska"
	case n >= 12 && bytes.Equal(head[0:4], []byte("RIFF")) && bytes.Equal(head[8:12], []byte("AVI ")):
		return "avi"
	case bytes.HasPrefix(head, []byte("FLV\x01")):
		return "flv"
	case bytes.HasPrefix(head, []byte{0x30, 0x26, 0xB2, 0x75, 0x8E, 0x66, 0xCF, 0x11}):
		return "asf"
	case bytes.HasPrefix(head, []byte("OggS")):
		return "ogg"
	case bytes.HasPrefix(head, []byte{0x00, 0x00, 0x01, 0xBA}):
		return "mpeg"
	case bytes.HasPrefix(head, []byte{0x00, 0x00, 0x01, 0xB3}):
		return "mpegvideo"
	case n > 376 && head[0] == 0x47 && head[188] == 0x47 && head[376] == 0x47:
		return "mpegts"
	case n > 388 && head[4] == 0x47 && head[196] == 0x47 && head[388] == 0x47:
		return "mpegts"
	}
	return ""
}

// VideoDemuxer sniffs the container of the file at path.
func VideoDemuxer(path string) (string, error) {
	f, err := os.Open(path)
	if err != nil {
		return "", err
	}
	defer f.Close()
	head := make([]byte, 512)
	n, _ := io.ReadFull(f, head)
	if d := SniffContainer(head[:n]); d != "" {
		return d, nil
	}
	return "", ErrUnknownContainer
}

// FFInputArgs returns the hardened ffmpeg/ffprobe input options for a local file:
// the demuxer is forced from the magic bytes (no content-based probing) and only the
// plain file protocol is allowed, so playlists/manifests cannot pull in other files,
// network resources or crypto/data URLs.
func FFInputArgs(path string) ([]string, error) {
	d, err := VideoDemuxer(path)
	if err != nil {
		return nil, err
	}
	return []string{"-protocol_whitelist", "file", "-f", d}, nil
}
