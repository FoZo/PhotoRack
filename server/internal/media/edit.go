package media

import (
	"context"
	"errors"
	"fmt"
	"math"
	"os"
	"path/filepath"
	"strconv"
	"strings"
	"time"
)

// EditOp is one edit operation as sent by clients.
type EditOp struct {
	Op         string  `json:"op"`
	Degrees    int     `json:"degrees"`
	Direction  string  `json:"direction"`
	X          float64 `json:"x"`
	Y          float64 `json:"y"`
	Width      float64 `json:"width"`
	Height     float64 `json:"height"`
	Brightness int     `json:"brightness"`
	Contrast   int     `json:"contrast"`
	Saturation int     `json:"saturation"`
	MaxEdge    int     `json:"maxEdge"`
	StartMs    int64   `json:"startMs"`
	EndMs      int64   `json:"endMs"`
}

// ErrBadEdit marks invalid edit requests.
var ErrBadEdit = errors.New("invalid edit")

func badEdit(f string, a ...any) error { return fmt.Errorf("%w: %s", ErrBadEdit, fmt.Sprintf(f, a...)) }

// ValidateOps checks the operation list for the given media kind.
func ValidateOps(ops []EditOp, video bool) error {
	if len(ops) == 0 || len(ops) > 32 {
		return badEdit("1 to 32 operations required")
	}
	for _, o := range ops {
		switch o.Op {
		case "rotate":
			if o.Degrees != 90 && o.Degrees != 180 && o.Degrees != 270 {
				return badEdit("rotate degrees must be 90, 180 or 270")
			}
		case "flip":
			if o.Direction != "horizontal" && o.Direction != "vertical" {
				return badEdit("flip direction must be horizontal or vertical")
			}
		case "crop":
			const eps = 1e-6
			if math.IsNaN(o.X+o.Y+o.Width+o.Height) || o.X < 0 || o.Y < 0 || o.Width <= 0 || o.Height <= 0 || o.X+o.Width > 1+eps || o.Y+o.Height > 1+eps {
				return badEdit("crop rectangle out of range")
			}
		case "adjust":
			if video {
				return badEdit("adjust is only for images")
			}
			for _, v := range []int{o.Brightness, o.Contrast, o.Saturation} {
				if v < -100 || v > 100 {
					return badEdit("adjust values must be -100..100")
				}
			}
		case "resize":
			if video {
				return badEdit("resize is only for images")
			}
			if o.MaxEdge < 16 || o.MaxEdge > 16384 {
				return badEdit("maxEdge must be 16..16384")
			}
		case "trim":
			if !video {
				return badEdit("trim is only for videos")
			}
			if o.StartMs < 0 || o.EndMs <= o.StartMs {
				return badEdit("trim range invalid")
			}
		case "mute":
			if !video {
				return badEdit("mute is only for videos")
			}
		default:
			return badEdit("unknown operation")
		}
	}
	return nil
}

// ImageDims returns the orientation-corrected dimensions of an image via ImageMagick.
func ImageDims(ctx context.Context, tools *Tools, coder, path, tmpDir string) (int, int, error) {
	in := path + "[0]"
	if coder != "" {
		in = coder + ":" + in
	}
	args := append([]string{}, MagickLimits...)
	args = append(args, in, "-auto-orient", "-format", "%w %h", "info:")
	out, _, err := runMagick(ctx, time.Minute, tools, tmpDir, args...)
	if err != nil {
		return 0, 0, err
	}
	f := strings.Fields(string(out))
	if len(f) != 2 {
		return 0, 0, errors.New("bad identify output")
	}
	w, _ := strconv.Atoi(f[0])
	h, _ := strconv.Atoi(f[1])
	if w <= 0 || h <= 0 {
		return 0, 0, errors.New("bad dimensions")
	}
	return w, h, nil
}

// EditImage applies ops to src (already a decodable path) and writes out, whose directory also
// takes the temporary files.
// coder is the ImageMagick coder prefix for src ("jpeg" etc.); outExt selects output format.
func EditImage(ctx context.Context, tools *Tools, coder, src, out, outExt string, ops []EditOp) error {
	if tools.Magick == "" {
		return ErrToolMissing
	}
	w, h, err := ImageDims(ctx, tools, coder, src, filepath.Dir(out))
	if err != nil {
		return err
	}
	in := src + "[0]"
	if coder != "" {
		in = coder + ":" + in
	}
	args := append([]string{}, MagickLimits...)
	args = append(args, in, "-auto-orient")
	for _, o := range ops {
		switch o.Op {
		case "rotate":
			args = append(args, "-rotate", strconv.Itoa(o.Degrees))
			if o.Degrees != 180 {
				w, h = h, w
			}
		case "flip":
			if o.Direction == "horizontal" {
				args = append(args, "-flop")
			} else {
				args = append(args, "-flip")
			}
		case "crop":
			cx := int(math.Round(o.X * float64(w)))
			cy := int(math.Round(o.Y * float64(h)))
			cw := int(math.Round(o.Width * float64(w)))
			ch := int(math.Round(o.Height * float64(h)))
			if cw < 1 {
				cw = 1
			}
			if ch < 1 {
				ch = 1
			}
			if cx+cw > w {
				cw = w - cx
			}
			if cy+ch > h {
				ch = h - cy
			}
			if cw < 1 || ch < 1 {
				return badEdit("crop is empty")
			}
			args = append(args, "-crop", fmt.Sprintf("%dx%d+%d+%d", cw, ch, cx, cy), "+repage")
			w, h = cw, ch
		case "adjust":
			if o.Brightness != 0 || o.Contrast != 0 {
				args = append(args, "-brightness-contrast", fmt.Sprintf("%dx%d", o.Brightness, o.Contrast))
			}
			if o.Saturation != 0 {
				args = append(args, "-modulate", fmt.Sprintf("100,%d,100", 100+o.Saturation))
			}
		case "resize":
			args = append(args, "-resize", fmt.Sprintf("%dx%d>", o.MaxEdge, o.MaxEdge))
			if m := max(w, h); m > o.MaxEdge {
				f := float64(o.MaxEdge) / float64(m)
				w, h = max(1, int(float64(w)*f)), max(1, int(float64(h)*f))
			}
		}
	}
	switch outExt {
	case "jpg", "jpeg":
		args = append(args, "-quality", "93", "-sampling-factor", "4:2:0")
	case "webp":
		args = append(args, "-quality", "92")
	}
	prefix := map[string]string{"jpg": "jpeg", "jpeg": "jpeg", "png": "png", "gif": "gif", "webp": "webp", "heic": "heic", "heif": "heic", "avif": "avif", "bmp": "bmp", "tif": "tiff", "tiff": "tiff", "jxl": "jxl"}[outExt]
	if prefix == "" {
		prefix = "jpeg"
	}
	args = append(args, prefix+":"+out)
	_, _, err = runMagick(ctx, 5*time.Minute, tools, filepath.Dir(out), args...)
	return err
}

// CopyMetadata copies EXIF/XMP/IPTC from src to dst with exiftool, resetting orientation
// (ImageMagick has already applied it) and dropping the stale embedded thumbnail.
func CopyMetadata(ctx context.Context, tools *Tools, src, dst string) error {
	if tools.Exiftool == "" {
		return nil
	}
	switch ExtOf(dst) {
	case "jpg", "jpeg", "png", "webp", "tif", "tiff":
	default:
		return nil
	}
	_, _, err := Run(ctx, time.Minute, tools.Exiftool, "-overwrite_original", "-q", "-m", "-tagsFromFile", src,
		"-all:all", "-Orientation#=1", "-IFD1:all=", "-ThumbnailImage=", "--", dst)
	return err
}

// SetTakenAt writes the capture date into the file's metadata.
func SetTakenAt(ctx context.Context, tools *Tools, path, ext, category string, t time.Time) error {
	if tools.Exiftool == "" {
		return ErrToolMissing
	}
	ds := t.UTC().Format("2006:01:02 15:04:05")
	var args []string
	switch category {
	case CatImage:
		switch ext {
		case "jpg", "jpeg", "tif", "tiff", "png", "webp":
		default:
			return badEdit("cannot write metadata for this format")
		}
		args = []string{"-AllDates=" + ds}
	case CatVideo:
		switch ext {
		case "mp4", "m4v", "mov", "3gp", "3g2":
		default:
			return badEdit("cannot write metadata for this format")
		}
		args = []string{"-QuickTime:CreateDate=" + ds, "-QuickTime:ModifyDate=" + ds, "-QuickTime:MediaCreateDate=" + ds, "-QuickTime:TrackCreateDate=" + ds}
	default:
		return badEdit("cannot write metadata for RAW files")
	}
	full := append([]string{"-overwrite_original", "-q", "-m"}, args...)
	full = append(full, "--", path)
	_, _, err := Run(ctx, 2*time.Minute, tools.Exiftool, full...)
	return err
}

// EditVideo applies ops to a video with ffmpeg and writes an MP4 to out.
func EditVideo(ctx context.Context, tools *Tools, src, out string, ops []EditOp) error {
	if tools.FFmpeg == "" {
		return ErrToolMissing
	}
	var vf []string
	var pre, post []string
	mute := false
	for _, o := range ops {
		switch o.Op {
		case "rotate":
			switch o.Degrees {
			case 90:
				vf = append(vf, "transpose=1")
			case 180:
				vf = append(vf, "hflip", "vflip")
			case 270:
				vf = append(vf, "transpose=2")
			}
		case "flip":
			if o.Direction == "horizontal" {
				vf = append(vf, "hflip")
			} else {
				vf = append(vf, "vflip")
			}
		case "crop":
			vf = append(vf, fmt.Sprintf("crop=trunc(iw*%.6f/2)*2:trunc(ih*%.6f/2)*2:trunc(iw*%.6f/2)*2:trunc(ih*%.6f/2)*2", o.Width, o.Height, o.X, o.Y))
		case "trim":
			post = append(post, "-ss", fmt.Sprintf("%.3f", float64(o.StartMs)/1000), "-t", fmt.Sprintf("%.3f", float64(o.EndMs-o.StartMs)/1000))
		case "mute":
			mute = true
		}
	}
	_ = pre
	vf = append(vf, "scale=trunc(iw/2)*2:trunc(ih/2)*2", "format=yuv420p")
	in, err := FFInputArgs(src)
	if err != nil {
		return err
	}
	args := []string{"-nostdin", "-v", "error", "-y"}
	args = append(args, in...)
	args = append(args, "-i", src, "-map", "0:v:0")
	if !mute {
		args = append(args, "-map", "0:a:0?")
	}
	args = append(args, post...)
	args = append(args, "-vf", strings.Join(vf, ","), "-c:v", "libx264", "-preset", "medium", "-crf", "20")
	if mute {
		args = append(args, "-an")
	} else {
		args = append(args, "-c:a", "aac", "-b:a", "192k")
	}
	args = append(args, "-map_metadata", "0", "-movflags", "+faststart", "-f", "mp4", out)
	_, _, err = Run(ctx, 30*time.Minute, tools.FFmpeg, args...)
	if err == nil {
		if st, e := os.Stat(out); e != nil || st.Size() == 0 {
			return errors.New("empty output")
		}
	}
	return err
}

// CoderFor returns the ImageMagick coder prefix for an extension ("" if unknown).
func CoderFor(ext string) string { return coderPrefix[ext] }
