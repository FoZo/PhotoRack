package media

import (
	"context"
	"fmt"
	"os"
	"time"
)

// Hardware video encoding. Only playback transcodes use it (they are the long-running jobs);
// edits keep the software encoder for quality, thumbnails only decode a frame.
const (
	HWAccelOff   = ""
	HWAccelVAAPI = "vaapi"
)

// DefaultHWDevice is the first DRM render node, the GPU on most single-GPU machines.
const DefaultHWDevice = "/dev/dri/renderD128"

// EnableHWAccel checks that the GPU can encode H.264 with a one-second test clip and, if so,
// turns hardware encoding on for transcodes. On failure the tools stay on the software
// encoder and the returned error says why.
func (t *Tools) EnableHWAccel(ctx context.Context, mode, device string) error {
	t.HWAccel, t.HWDevice = HWAccelOff, ""
	if mode == HWAccelOff {
		return nil
	}
	if mode != HWAccelVAAPI {
		return fmt.Errorf("unknown hardware acceleration %q", mode)
	}
	if t.FFmpeg == "" {
		return ErrToolMissing
	}
	if device == "" {
		device = DefaultHWDevice
	}
	if _, err := os.Stat(device); err != nil {
		return fmt.Errorf("%s is not available in the container (pass the device through): %w", device, err)
	}
	args := []string{"-nostdin", "-v", "error", "-vaapi_device", device,
		"-f", "lavfi", "-i", "testsrc2=size=320x240:rate=10", "-t", "1",
		"-vf", "format=nv12,hwupload", "-c:v", "h264_vaapi", "-f", "null", "-"}
	if _, stderr, err := Run(ctx, 30*time.Second, t.FFmpeg, args...); err != nil {
		return fmt.Errorf("test encode on %s failed: %w: %s", device, err, firstLine(string(stderr)))
	}
	t.HWAccel, t.HWDevice = mode, device
	return nil
}

// HWAccelLabel describes the video encoder for the admin page.
func (t *Tools) HWAccelLabel() string {
	if t.HWAccel == HWAccelVAAPI {
		return "VAAPI (" + t.HWDevice + ")"
	}
	return "software"
}

// Transcode pipelines, tried in this order until one succeeds.
type hwLevel int

const (
	hwFull   hwLevel = iota // GPU decode, scale and encode: almost no CPU
	hwEncode                // software decode (codecs the GPU cannot decode), GPU encode
	hwNone                  // all software
)

// transcodeLevels lists the pipelines to try for the configured acceleration.
func transcodeLevels(t *Tools) []hwLevel {
	if t.HWAccel == HWAccelVAAPI {
		return []hwLevel{hwFull, hwEncode, hwNone}
	}
	return []hwLevel{hwNone}
}

// The size of the converted copy: at most 1080 pixels on the short side, so that upright videos
// are not made smaller than lying ones.
const (
	copyWidth  = "'if(gt(iw,ih),-2,2*trunc(min(1080,iw)/2))'"
	copyHeight = "'if(gt(iw,ih),2*trunc(min(1080,ih)/2),-2)'"
)

// transcodeVideoArgs returns the input options and the video filter/encoder options of a
// playback transcode: at most 1080p, H.264, 8-bit 4:2:0.
func transcodeVideoArgs(t *Tools, level hwLevel) (pre, video []string) {
	if t.HWAccel == HWAccelVAAPI {
		switch level {
		case hwFull:
			return []string{"-hwaccel", "vaapi", "-hwaccel_device", t.HWDevice, "-hwaccel_output_format", "vaapi"},
				[]string{"-vf", "scale_vaapi=w=" + copyWidth + ":h=" + copyHeight + ":format=nv12", "-c:v", "h264_vaapi", "-qp", "23"}
		case hwEncode:
			return []string{"-vaapi_device", t.HWDevice},
				[]string{"-vf", "scale=w=" + copyWidth + ":h=" + copyHeight + ",format=nv12,hwupload", "-c:v", "h264_vaapi", "-qp", "23"}
		}
	}
	return nil, []string{"-vf", "scale=w=" + copyWidth + ":h=" + copyHeight + ",format=yuv420p", "-c:v", "libx264", "-preset", "veryfast", "-crf", "23"}
}
