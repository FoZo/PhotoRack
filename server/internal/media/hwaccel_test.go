package media

import (
	"context"
	"os"
	"path/filepath"
	"slices"
	"strings"
	"testing"
)

func TestTranscodeVideoArgs(t *testing.T) {
	tools := &Tools{HWAccel: HWAccelVAAPI, HWDevice: "/dev/dri/renderD129"}
	if got := transcodeLevels(tools); !slices.Equal(got, []hwLevel{hwFull, hwEncode, hwNone}) {
		t.Fatalf("levels: %v", got)
	}
	pre, video := transcodeVideoArgs(tools, hwFull)
	if !slices.Contains(pre, "-hwaccel") || !slices.Contains(pre, "/dev/dri/renderD129") || !strings.Contains(strings.Join(video, " "), "scale_vaapi") || !slices.Contains(video, "h264_vaapi") {
		t.Fatalf("full: %v %v", pre, video)
	}
	pre, video = transcodeVideoArgs(tools, hwEncode)
	if !slices.Equal(pre, []string{"-vaapi_device", "/dev/dri/renderD129"}) || !strings.Contains(strings.Join(video, " "), "hwupload") || !slices.Contains(video, "h264_vaapi") {
		t.Fatalf("encode: %v %v", pre, video)
	}
	// The software fallback ignores the GPU even when it is configured.
	pre, video = transcodeVideoArgs(tools, hwNone)
	if pre != nil || !slices.Contains(video, "libx264") {
		t.Fatalf("software: %v %v", pre, video)
	}
	if got := transcodeLevels(&Tools{}); !slices.Equal(got, []hwLevel{hwNone}) {
		t.Fatalf("off levels: %v", got)
	}
	pre, video = transcodeVideoArgs(&Tools{}, hwFull)
	if pre != nil || !slices.Contains(video, "libx264") {
		t.Fatalf("hw requested but off: %v %v", pre, video)
	}
}

func TestEnableHWAccelErrors(t *testing.T) {
	tools := &Tools{FFmpeg: "/usr/bin/ffmpeg"}
	if err := tools.EnableHWAccel(context.Background(), "", ""); err != nil || tools.HWAccel != HWAccelOff || tools.HWAccelLabel() != "software" {
		t.Fatalf("off: %v %q", err, tools.HWAccel)
	}
	if err := tools.EnableHWAccel(context.Background(), "cuda", ""); err == nil {
		t.Fatal("unknown mode accepted")
	}
	err := tools.EnableHWAccel(context.Background(), HWAccelVAAPI, filepath.Join(t.TempDir(), "renderD128"))
	if err == nil || !strings.Contains(err.Error(), "not available") || tools.HWAccel != HWAccelOff {
		t.Fatalf("missing device: %v %q", err, tools.HWAccel)
	}
	if err := (&Tools{}).EnableHWAccel(context.Background(), HWAccelVAAPI, ""); err != ErrToolMissing {
		t.Fatalf("no ffmpeg: %v", err)
	}
}

// A GPU that fails mid-way must not lose the transcode: it is redone in software.
func TestTranscodeFallsBackToSoftware(t *testing.T) {
	tools := Detect()
	if tools.FFmpeg == "" {
		t.Skip("ffmpeg not installed")
	}
	dir := t.TempDir()
	src := mkVideo(t, dir)
	tools.HWAccel, tools.HWDevice = HWAccelVAAPI, filepath.Join(dir, "no-such-render-node")
	out := filepath.Join(dir, "out.mp4")
	if err := TranscodeFile(context.Background(), tools, src, out, 1000, nil); err != nil {
		t.Fatalf("transcode: %v", err)
	}
	if st, err := os.Stat(out); err != nil || st.Size() == 0 {
		t.Fatalf("no output: %v", err)
	}
}
