package media

import (
	"context"
	"fmt"
	"os/exec"
	"path/filepath"
	"testing"
)

// The converted copy has at most 1080 pixels on the short side, whichever side that is.
func TestCopySize(t *testing.T) {
	tools := Detect()
	if tools.FFmpeg == "" || tools.FFprobe == "" {
		t.Skip("ffmpeg not installed")
	}
	tools.HWAccel = ""
	dir := t.TempDir()
	for i, x := range [][4]int{{3840, 2160, 1920, 1080}, {2160, 3840, 1080, 1920}, {1280, 720, 1280, 720}, {720, 1280, 720, 1280}, {1440, 1440, 1080, 1080}} {
		in, out := filepath.Join(dir, fmt.Sprintf("i%d.mp4", i)), filepath.Join(dir, fmt.Sprintf("o%d.mp4", i))
		if b, err := exec.Command("ffmpeg", "-nostdin", "-v", "error", "-f", "lavfi", "-i", fmt.Sprintf("testsrc=size=%dx%d:rate=2:duration=1", x[0], x[1]),
			"-pix_fmt", "yuv420p", "-c:v", "libx264", "-preset", "ultrafast", in).CombinedOutput(); err != nil {
			t.Skipf("cannot build test video: %v %s", err, b)
		}
		if err := TranscodeFile(context.Background(), tools, in, out, 1000, nil); err != nil {
			t.Fatal(err)
		}
		var m Meta
		if err := ProbeVideo(context.Background(), tools, out, &m); err != nil || m.Width != x[2] || m.Height != x[3] {
			t.Errorf("%v: %dx%d %v", x, m.Width, m.Height, err)
		}
	}
}
