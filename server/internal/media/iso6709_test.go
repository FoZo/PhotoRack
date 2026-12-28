package media

import (
	"context"
	"os/exec"
	"path/filepath"
	"testing"
)

func TestParseISO6709(t *testing.T) {
	for in, want := range map[string][3]float64{
		"+42.6977+023.3219/":         {42.6977, 23.3219, 1},
		"-33.8688+151.2093+012.345/": {-33.8688, 151.2093, 1},
		"+27.5916-086.5640CRSWGS_84": {27.5916, -86.564, 1},
		"+42.6977-023.3219":          {42.6977, -23.3219, 1},
		"+00.0000+000.0000/":         {},
		"+95.0000+023.3219/":         {},
		"+4241.86+02319.31/":         {}, // degrees and minutes
		"Sofia":                      {},
		"":                           {},
	} {
		lat, lon, ok := parseISO6709(in)
		if ok != (want[2] == 1) || (ok && (lat != want[0] || lon != want[1])) {
			t.Errorf("%q: %v %v %v", in, lat, lon, ok)
		}
	}
}

func TestProbeVideoFindsPlaceAtTheEnd(t *testing.T) {
	tools := Detect()
	if tools.FFmpeg == "" || tools.FFprobe == "" {
		t.Skip("ffmpeg not installed")
	}
	dir := t.TempDir()
	out := filepath.Join(dir, "gps.mp4")
	if b, err := exec.Command("ffmpeg", "-nostdin", "-v", "error", "-i", mkVideo(t, dir), "-c", "copy", "-metadata", "location=+42.6977+023.3219/", out).CombinedOutput(); err != nil {
		t.Skipf("cannot build test video: %v %s", err, b)
	}
	var m Meta
	if err := ProbeVideo(context.Background(), tools, out, &m); err != nil || m.Lat == nil || *m.Lat != 42.6977 || *m.Lon != 23.3219 {
		t.Fatalf("%v %+v", err, m)
	}
}
