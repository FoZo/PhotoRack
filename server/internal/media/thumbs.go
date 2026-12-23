package media

import (
	"bufio"
	"context"
	"crypto/sha256"
	"encoding/binary"
	"encoding/hex"
	"errors"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"strconv"
	"strings"
	"sync"
	"time"
)

// ThumbSizes maps size names to the long edge in pixels.
var ThumbSizes = map[string]int{"sm": 360, "md": 1280, "lg": 2560}

// ErrUnsupported is returned when a file cannot be decoded.
var ErrUnsupported = errors.New("cannot decode file")

// ErrBusy is returned when a thumbnail could not be made in time (a long queue, slow storage):
// unlike ErrUnsupported it is worth trying again later.
var ErrBusy = errors.New("thumbnail not ready in time")

// Fingerprint computes hex sha256 of (size || first 64 KiB || last 64 KiB).
func Fingerprint(path string, size int64) (string, error) {
	f, err := os.Open(path)
	if err != nil {
		return "", err
	}
	defer f.Close()
	h := sha256.New()
	var sz [8]byte
	binary.LittleEndian.PutUint64(sz[:], uint64(size))
	h.Write(sz[:])
	const chunk = 64 << 10
	buf := make([]byte, chunk)
	n, err := io.ReadFull(f, buf)
	if err != nil && err != io.ErrUnexpectedEOF && err != io.EOF {
		return "", err
	}
	h.Write(buf[:n])
	if size > chunk {
		off := size - chunk
		if off < chunk {
			off = chunk
		}
		n, err := f.ReadAt(buf, off)
		if err != nil && err != io.EOF {
			return "", err
		}
		h.Write(buf[:n])
	}
	return hex.EncodeToString(h.Sum(nil)), nil
}

// SHA1File computes the hex sha1 of a file.
func SHA1File(ctx context.Context, path string) (string, error) {
	f, err := os.Open(path)
	if err != nil {
		return "", err
	}
	defer f.Close()
	return SHA1Reader(ctx, f)
}

// Thumbs generates and caches thumbnails.
type Thumbs struct {
	tools *Tools
	dir   string
	tmp   string
	sem   chan struct{}

	mu     sync.Mutex
	flight map[string]*flight
}

type flight struct {
	done chan struct{}
	err  error
}

// NewThumbs creates the thumbnailer rooted at stateDir/thumbs.
func NewThumbs(tools *Tools, stateDir string, workers int) *Thumbs {
	t := &Thumbs{tools: tools, dir: filepath.Join(stateDir, "thumbs"), tmp: filepath.Join(stateDir, "tmp"),
		sem: make(chan struct{}, workers), flight: map[string]*flight{}}
	os.MkdirAll(t.dir, 0o750)
	os.RemoveAll(t.tmp)
	os.MkdirAll(t.tmp, 0o750)
	return t
}

// TmpDir returns the scratch directory.
func (t *Thumbs) TmpDir() string { return t.tmp }

// Dir returns the thumbs cache directory.
func (t *Thumbs) Dir() string { return t.dir }

// Path returns the cache path for a fingerprint and size.
func (t *Thumbs) Path(fp, size string) string {
	if len(fp) < 2 {
		return filepath.Join(t.dir, "xx", fp+"-"+size+".webp")
	}
	return filepath.Join(t.dir, fp[:2], fp+"-"+size+".webp")
}

// Exists reports whether a cached thumbnail exists.
func (t *Thumbs) Exists(fp, size string) bool {
	_, err := os.Stat(t.Path(fp, size))
	return err == nil
}

var coderPrefix = map[string]string{
	"jpg": "jpeg", "jpeg": "jpeg", "png": "png", "gif": "gif", "webp": "webp", "heic": "heic", "heif": "heic",
	"avif": "avif", "bmp": "bmp", "tif": "tiff", "tiff": "tiff", "jxl": "jxl",
}

// MagickLimits are applied to every ImageMagick invocation.
var MagickLimits = []string{"-limit", "memory", "1GiB", "-limit", "map", "2GiB", "-limit", "disk", "4GiB", "-limit", "area", "400MP", "-limit", "thread", "2", "-limit", "time", "120"}

// ThumbLimits are the tighter limits used when decoding images only to make thumbnails.
var ThumbLimits = []string{"-limit", "memory", "256MiB", "-limit", "map", "512MiB", "-limit", "disk", "2GiB", "-limit", "thread", "2", "-limit", "time", "120"}

// MaxThumbPixels is the largest image (width*height) that is decoded for a thumbnail.
// Bigger images stay viewable as originals but get no generated thumbnail (decompression bombs).
// Room for medium format (102 MP), pixel-shift (240 MP) and stitched panoramas; JPEGs are decoded
// at a fraction of their size anyway (see magickThumb).
const MaxThumbPixels = 300_000_000

// magickSem bounds concurrent ImageMagick processes independently of the thumbnail workers.
var magickSem = make(chan struct{}, 2)

// runMagick runs ImageMagick under the global concurrency limit. Pixels that do not fit in memory go
// to files in tmpDir: /tmp is a small RAM disk in the container, too small for a panorama.
func runMagick(ctx context.Context, timeout time.Duration, tools *Tools, tmpDir string, args ...string) ([]byte, []byte, error) {
	select {
	case magickSem <- struct{}{}:
		defer func() { <-magickSem }()
	case <-ctx.Done():
		return nil, nil, ctx.Err()
	}
	return Run(ctx, timeout, tools.Magick, append([]string{"-define", "registry:temporary-path=" + tmpDir}, args...)...)
}

// pingSize reads only the header of in (an ImageMagick input spec) and returns the size of the
// image; more than MaxThumbPixels is an error.
func pingSize(ctx context.Context, tools *Tools, tmpDir, in string) (w, h int64, err error) {
	args := append([]string{}, ThumbLimits...)
	args = append(args, "-ping", in, "-format", "%w %h", "info:")
	out, _, err := runMagick(ctx, time.Minute, tools, tmpDir, args...)
	if err != nil {
		return 0, 0, err
	}
	f := strings.Fields(string(out))
	if len(f) != 2 {
		return 0, 0, errors.New("bad ping output")
	}
	var e1, e2 error
	w, e1 = strconv.ParseInt(f[0], 10, 64)
	h, e2 = strconv.ParseInt(f[1], 10, 64)
	if e1 != nil || e2 != nil || w <= 0 || h <= 0 || w*h > MaxThumbPixels {
		return 0, 0, errors.New("image too large for thumbnail")
	}
	return w, h, nil
}

// jpegSizeHint is the size libjpeg may shrink a w x h photo to while decoding it for a thumbnail of
// edge pixels: 1.5 times the thumbnail, in the shape of the photo. The shape matters: ImageMagick
// goes by the side that would shrink least, so with a square hint a long panorama was decoded at
// full size because of its short side.
func jpegSizeHint(w, h int64, edge int) string {
	long, want := max(w, h), int64(edge*3/2)
	if long <= want {
		return fmt.Sprintf("%dx%d", w, h)
	}
	return fmt.Sprintf("%dx%d", max(1, w*want/long), max(1, h*want/long))
}

// Ensure returns the thumbnail path, generating it when missing.
func (t *Thumbs) Ensure(ctx context.Context, fp, size, src, ext, category string, durationMs int64) (string, error) {
	edge, ok := ThumbSizes[size]
	if !ok {
		return "", fmt.Errorf("bad size")
	}
	out := t.Path(fp, size)
	if _, err := os.Stat(out); err == nil {
		return out, nil
	}
	key := fp + "-" + size
	t.mu.Lock()
	if f, ok := t.flight[key]; ok {
		t.mu.Unlock()
		select {
		case <-f.done:
		case <-ctx.Done():
			return "", ctx.Err()
		}
		if f.err != nil {
			return "", f.err
		}
		return out, nil
	}
	f := &flight{done: make(chan struct{})}
	t.flight[key] = f
	t.mu.Unlock()
	// The generation itself must not depend on the first caller's context being cancelled
	// midway for everyone waiting; use a detached context with its own timeout. The time spent
	// waiting for a free slot does not count: a folder full of RAW files on slow storage queues
	// dozens of thumbnails, and the last ones used to time out before they even started.
	go func() {
		wait, stopWait := context.WithTimeout(context.Background(), 30*time.Minute)
		defer stopWait()
		select {
		case t.sem <- struct{}{}:
			gctx, cancel := context.WithTimeout(context.Background(), 5*time.Minute)
			f.err = t.generate(gctx, out, src, ext, category, edge, durationMs)
			if f.err != nil && gctx.Err() != nil {
				f.err = fmt.Errorf("%w: %v", ErrBusy, f.err)
			}
			cancel()
			<-t.sem
		case <-wait.Done():
			f.err = ErrBusy
		}
		t.mu.Lock()
		delete(t.flight, key)
		t.mu.Unlock()
		close(f.done)
	}()
	select {
	case <-f.done:
	case <-ctx.Done():
		return "", ctx.Err()
	}
	if f.err != nil {
		return "", f.err
	}
	return out, nil
}

func (t *Thumbs) generate(ctx context.Context, out, src, ext, category string, edge int, durationMs int64) error {
	if err := os.MkdirAll(filepath.Dir(out), 0o750); err != nil {
		return err
	}
	tmp, err := os.CreateTemp(t.tmp, "thumb-*.webp")
	if err != nil {
		return err
	}
	tmpName := tmp.Name()
	tmp.Close()
	defer os.Remove(tmpName)
	switch category {
	case CatVideo:
		err = t.videoThumb(ctx, tmpName, src, edge, durationMs)
	case CatRaw:
		err = t.rawThumb(ctx, tmpName, src, ext, edge, t.tmp)
	default:
		err = t.magickThumb(ctx, tmpName, CoderForFile(src, ext), src, edge, t.tmp)
	}
	if err != nil {
		return fmt.Errorf("%w: %v", ErrUnsupported, err)
	}
	st, err := os.Stat(tmpName)
	if err != nil || st.Size() == 0 {
		return ErrUnsupported
	}
	return os.Rename(tmpName, out)
}

func (t *Thumbs) magickThumb(ctx context.Context, out, coder, src string, edge int, tmpDir string) error {
	if t.tools.Magick == "" {
		return ErrToolMissing
	}
	in := src + "[0]"
	if coder != "" {
		in = coder + ":" + in
	}
	geom := strconv.Itoa(edge) + "x" + strconv.Itoa(edge) + ">"
	w, h, err := pingSize(ctx, t.tools, tmpDir, in)
	if err != nil {
		return err
	}
	args := append([]string{}, ThumbLimits...)
	if coder == "jpeg" {
		// libjpeg decodes straight at a fraction of the size (1/2, 1/4, 1/8; at least 1.5 times the
		// edge): a 24 MP photo, or the full-size preview inside a RAW file, then takes a fraction of
		// the time and memory. Twice the edge was too much for the large preview: a 40 MP photo
		// (7728 px) was decoded at full size, the pixel cache went to disk and it took 24 s instead
		// of 2 (minutes on a NAS, so the preview failed).
		args = append(args, "-define", "jpeg:size="+jpegSizeHint(w, h, edge))
	}
	args = append(args, in, "-auto-orient", "-thumbnail", geom, "-strip", "-quality", "80", "-define", "webp:method=4", "webp:"+out)
	_, _, err = runMagick(ctx, 2*time.Minute, t.tools, tmpDir, args...)
	return err
}

func (t *Thumbs) rawThumb(ctx context.Context, out, src, ext string, edge int, tmpDir string) error {
	if t.tools.Exiftool != "" {
		prev, err := ExtractRawPreview(ctx, t.tools, tmpDir, src)
		if err == nil {
			defer os.Remove(prev)
			if err := t.magickThumb(ctx, out, "jpeg", prev, edge, tmpDir); err == nil {
				return nil
			}
		}
	}
	// Fallback: let ImageMagick/libraw decode the RAW file.
	if t.tools.Magick == "" {
		return ErrToolMissing
	}
	geom := strconv.Itoa(edge) + "x" + strconv.Itoa(edge) + ">"
	if _, _, err := pingSize(ctx, t.tools, tmpDir, ext+":"+src+"[0]"); err != nil {
		return err
	}
	args := append([]string{}, ThumbLimits...)
	args = append(args, ext+":"+src+"[0]", "-auto-orient", "-thumbnail", geom, "-strip", "-quality", "80", "webp:"+out)
	_, _, err := runMagick(ctx, 3*time.Minute, t.tools, tmpDir, args...)
	return err
}

// ExtractRawPreview extracts the largest embedded JPEG from a RAW file into a temp file.
func ExtractRawPreview(ctx context.Context, tools *Tools, tmpDir, src string) (string, error) {
	if tools.Exiftool == "" {
		return "", ErrToolMissing
	}
	for _, tag := range []string{"-JpgFromRaw", "-PreviewImage", "-OtherImage", "-ThumbnailImage"} {
		data, _, err := Run(ctx, 60*time.Second, tools.Exiftool, "-b", tag, "--", src)
		if err != nil || len(data) < 1000 || data[0] != 0xff || data[1] != 0xd8 {
			continue
		}
		f, err := os.CreateTemp(tmpDir, "rawprev-*.jpg")
		if err != nil {
			return "", err
		}
		_, werr := f.Write(data)
		f.Close()
		if werr != nil {
			os.Remove(f.Name())
			return "", werr
		}
		return f.Name(), nil
	}
	return "", errors.New("no embedded preview")
}

func (t *Thumbs) videoThumb(ctx context.Context, out, src string, edge int, durationMs int64) error {
	if t.tools.FFmpeg == "" {
		return ErrToolMissing
	}
	ss := "1"
	if durationMs > 0 && durationMs < 2500 {
		ss = "0"
	}
	vf := fmt.Sprintf("scale='min(%d,iw)':'min(%d,ih)':force_original_aspect_ratio=decrease", edge, edge)
	in, err := FFInputArgs(src)
	if err != nil {
		return err
	}
	run := func(ss string) error {
		args := []string{"-nostdin", "-v", "error", "-y"}
		args = append(args, in...)
		args = append(args, "-ss", ss, "-i", src,
			"-frames:v", "1", "-vf", vf, "-c:v", "libwebp", "-quality", "80", "-f", "webp", out)
		_, _, err := Run(ctx, 2*time.Minute, t.tools.FFmpeg, args...)
		if err == nil {
			if st, e := os.Stat(out); e != nil || st.Size() == 0 {
				return errors.New("empty output")
			}
		}
		return err
	}
	if err := run(ss); err != nil && ss != "0" {
		return run("0")
	} else {
		return err
	}
}

// VideoFrame writes the frame at atMs (from the start) of a video to out as WebP, scaled to fit
// the given thumbnail size. Face detection in videos looks at several such frames.
func (t *Thumbs) VideoFrame(ctx context.Context, out, src, size string, atMs int64) error {
	edge, ok := ThumbSizes[size]
	if !ok {
		return fmt.Errorf("bad size")
	}
	if t.tools.FFmpeg == "" {
		return ErrToolMissing
	}
	select {
	case t.sem <- struct{}{}:
		defer func() { <-t.sem }()
	case <-ctx.Done():
		return ctx.Err()
	}
	in, err := FFInputArgs(src)
	if err != nil {
		return err
	}
	vf := fmt.Sprintf("scale='min(%d,iw)':'min(%d,ih)':force_original_aspect_ratio=decrease", edge, edge)
	args := []string{"-nostdin", "-v", "error", "-y"}
	args = append(args, in...)
	args = append(args, "-ss", fmt.Sprintf("%.3f", float64(max(atMs, 0))/1000), "-i", src,
		"-frames:v", "1", "-vf", vf, "-c:v", "libwebp", "-quality", "85", "-f", "webp", out)
	if _, _, err := Run(ctx, 2*time.Minute, t.tools.FFmpeg, args...); err != nil {
		return err
	}
	if st, err := os.Stat(out); err != nil || st.Size() == 0 {
		return errors.New("empty output")
	}
	return nil
}

// Render writes a thumbnail of the given size directly to out (no cache, no state-dir files).
// Intermediate files go to tmpDir. It is used for vault content whose plaintext must stay
// inside the vault scratch directory.
func (t *Thumbs) Render(ctx context.Context, out, src, ext, category, size string, durationMs int64, tmpDir string) error {
	edge, ok := ThumbSizes[size]
	if !ok {
		return fmt.Errorf("bad size")
	}
	select {
	case t.sem <- struct{}{}:
		defer func() { <-t.sem }()
	case <-ctx.Done():
		return ctx.Err()
	}
	var err error
	switch category {
	case CatVideo:
		err = t.videoThumb(ctx, out, src, edge, durationMs)
	case CatRaw:
		err = t.rawThumb(ctx, out, src, ext, edge, tmpDir)
	default:
		err = t.magickThumb(ctx, out, CoderForFile(src, ext), src, edge, tmpDir)
	}
	if err != nil {
		return fmt.Errorf("%w: %v", ErrUnsupported, err)
	}
	if st, err := os.Stat(out); err != nil || st.Size() == 0 {
		return ErrUnsupported
	}
	return nil
}

// Remove deletes all cached thumbnails for a fingerprint.
func (t *Thumbs) Remove(fp string) {
	for s := range ThumbSizes {
		os.Remove(t.Path(fp, s))
	}
}

// SHA1Reader hashes a reader with context cancellation checks.
func SHA1Reader(ctx context.Context, r io.Reader) (string, error) {
	h := newSHA1()
	br := bufio.NewReaderSize(r, 256<<10)
	buf := make([]byte, 256<<10)
	for {
		if ctx.Err() != nil {
			return "", ctx.Err()
		}
		n, err := br.Read(buf)
		if n > 0 {
			h.Write(buf[:n])
		}
		if err == io.EOF {
			break
		}
		if err != nil {
			return "", err
		}
	}
	return hex.EncodeToString(h.Sum(nil)), nil
}

// ListThumbFingerprints walks the cache and calls fn for each file.
func (t *Thumbs) Walk(fn func(path, fp string, mod time.Time)) {
	filepath.WalkDir(t.dir, func(p string, d os.DirEntry, err error) error {
		if err != nil || d.IsDir() {
			return nil
		}
		name := d.Name()
		if i := strings.IndexByte(name, '-'); i > 0 {
			info, _ := d.Info()
			if info != nil {
				fn(p, name[:i], info.ModTime())
			}
		}
		return nil
	})
}
