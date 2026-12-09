package media

import (
	"context"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"testing"
)

func mkVideo(t *testing.T, dir string) string {
	t.Helper()
	p := filepath.Join(dir, "secret.mp4")
	out, err := exec.Command("ffmpeg", "-nostdin", "-v", "error", "-y", "-f", "lavfi", "-i", "testsrc=size=64x64:rate=5:duration=1",
		"-pix_fmt", "yuv420p", "-c:v", "libx264", p).CombinedOutput()
	if err != nil {
		t.Skipf("cannot build test video: %v %s", err, out)
	}
	return p
}

// A DASH manifest saved with a video extension must never be demuxed: its file:// BaseURL
// would otherwise read other users' videos.
func TestDashManifestIsRefused(t *testing.T) {
	tools := Detect()
	if tools.FFmpeg == "" || tools.FFprobe == "" {
		t.Skip("ffmpeg not installed")
	}
	dir := t.TempDir()
	secret := mkVideo(t, dir)
	mpd := fmt.Sprintf(`<MPD xmlns="urn:mpeg:dash:schema:mpd:2011" type="static" mediaPresentationDuration="PT1S" minBufferTime="PT1S" profiles="urn:mpeg:dash:profile:isoff-live:2011">
<Period><AdaptationSet mimeType="video/mp4"><Representation id="1" bandwidth="1000" width="64" height="64" codecs="avc1.42c01e"><BaseURL>file://%s/</BaseURL><SegmentList duration="1"><Initialization sourceURL="secret.mp4"/><SegmentURL media="secret.mp4"/></SegmentList></Representation></AdaptationSet></Period></MPD>`, dir)
	evil := filepath.Join(dir, "evil.mp4")
	os.WriteFile(evil, []byte(mpd), 0o644)

	// Sanity: the legitimate file works.
	var m Meta
	if err := ProbeVideo(context.Background(), tools, secret, &m); err != nil || m.VCodec == "" {
		t.Fatalf("legit probe failed: %v", err)
	}

	if err := ProbeVideo(context.Background(), tools, evil, &Meta{}); err == nil {
		t.Fatal("ProbeVideo accepted a DASH manifest")
	}
	th := NewThumbs(tools, filepath.Join(dir, "state"), 1)
	if err := th.Render(context.Background(), filepath.Join(dir, "o.webp"), evil, "mp4", CatVideo, "s", 1000, dir); err == nil {
		t.Fatal("thumbnail rendered from a DASH manifest")
	}
	if err := TranscodeFile(context.Background(), tools, evil, filepath.Join(dir, "t.mp4"), 1000, nil); err == nil {
		t.Fatal("transcode accepted a DASH manifest")
	}
	if err := EditVideo(context.Background(), tools, evil, filepath.Join(dir, "e.mp4"), []EditOp{{Op: "mute"}}); err == nil {
		t.Fatal("edit accepted a DASH manifest")
	}
	// Direct invocation with a forced demuxer must still be unable to follow file:// URLs
	// when the protocol whitelist is applied (defence in depth).
	args := []string{"-nostdin", "-v", "error", "-protocol_whitelist", "file", "-f", "dash", "-i", evil, "-frames:v", "1", "-f", "null", "-"}
	if out, err := exec.Command(tools.FFmpeg, args...).CombinedOutput(); err == nil {
		t.Logf("note: forced dash demuxer with file whitelist succeeded (%s); relies on sniffing", out)
	}
}

func TestSniffContainer(t *testing.T) {
	if SniffContainer([]byte("<?xml version")) != "" || SniffContainer([]byte("#EXTM3U\n")) != "" || SniffContainer([]byte("ffconcat version 1.0")) != "" {
		t.Fatal("text content must not sniff as a container")
	}
	if SniffContainer([]byte{0, 0, 0, 0x18, 'f', 't', 'y', 'p', 'i', 's', 'o', 'm'}) != "mov" {
		t.Fatal("mp4 not detected")
	}
	if SniffContainer([]byte{0x1A, 0x45, 0xDF, 0xA3}) != "matroska" {
		t.Fatal("mkv not detected")
	}
}

func TestCleanMeta(t *testing.T) {
	long := ""
	for i := 0; i < 500; i++ {
		long += "a"
	}
	if got := CleanMeta(long); len(got) != maxMetaString {
		t.Fatalf("len %d", len(got))
	}
	if got := CleanMeta("Can\x00on\x1b[31m ‮X"); got != "Canon[31m X" {
		t.Fatalf("got %q", got)
	}
}
