package media

import (
	"bufio"
	"context"
	"fmt"
	"log/slog"
	"os"
	"path/filepath"
	"strconv"
	"strings"
	"sync"
	"time"

	"photorack/internal/load"
)

// TranscodeState is the state of a transcode request.
type TranscodeState int

// States.
const (
	TranscodeReady TranscodeState = iota
	TranscodeProcessing
	TranscodeFailed
)

type tjob struct {
	progress float64
	failed   bool
	doneAt   time.Time
}

// Transcoder produces browser-friendly H.264/AAC MP4 files on demand.
type Transcoder struct {
	tools *Tools
	dir   string
	tmp   string
	sem   chan struct{}

	mu   sync.Mutex
	jobs map[string]*tjob
}

// NewTranscoder creates a transcoder with cache dir stateDir/transcode.
func NewTranscoder(tools *Tools, stateDir, tmpDir string, concurrency int) *Transcoder {
	if concurrency < 1 {
		concurrency = 1
	}
	t := &Transcoder{tools: tools, dir: filepath.Join(stateDir, "transcode"), tmp: tmpDir,
		sem: make(chan struct{}, concurrency), jobs: map[string]*tjob{}}
	os.MkdirAll(t.dir, 0o750)
	return t
}

// Acquire takes a transcode slot (shared with cache transcodes); call release when done.
func (t *Transcoder) Acquire(ctx context.Context) (release func(), err error) {
	select {
	case t.sem <- struct{}{}:
		return func() { <-t.sem }, nil
	case <-ctx.Done():
		return nil, ctx.Err()
	}
}

// Dir returns the cache directory.
func (t *Transcoder) Dir() string { return t.dir }

// Path returns the cache file path for a fingerprint.
func (t *Transcoder) Path(fp string) string {
	if len(fp) < 2 {
		return filepath.Join(t.dir, "xx", fp+".mp4")
	}
	return filepath.Join(t.dir, fp[:2], fp+".mp4")
}

// Active returns the number of running or queued transcodes.
func (t *Transcoder) Active() int {
	t.mu.Lock()
	defer t.mu.Unlock()
	n := 0
	for _, j := range t.jobs {
		if !j.failed && j.doneAt.IsZero() {
			n++
		}
	}
	return n
}

// Status returns the state for fp, starting a transcode when needed.
func (t *Transcoder) Status(fp, src string, durationMs int64) (TranscodeState, float64) {
	return t.status(fp, src, durationMs, false)
}

// Prepare starts a transcode ahead of playback, as background work (low priority when set).
func (t *Transcoder) Prepare(fp, src string, durationMs int64) { t.status(fp, src, durationMs, true) }

func (t *Transcoder) status(fp, src string, durationMs int64, background bool) (TranscodeState, float64) {
	if _, err := os.Stat(t.Path(fp)); err == nil {
		return TranscodeReady, 1
	}
	t.mu.Lock()
	defer t.mu.Unlock()
	if j, ok := t.jobs[fp]; ok {
		if j.failed {
			if time.Since(j.doneAt) < 10*time.Minute {
				return TranscodeFailed, 0
			}
			delete(t.jobs, fp)
		} else if j.doneAt.IsZero() {
			return TranscodeProcessing, j.progress
		} else {
			delete(t.jobs, fp)
		}
	}
	if t.tools.FFmpeg == "" {
		return TranscodeFailed, 0
	}
	j := &tjob{}
	t.jobs[fp] = j
	go t.run(fp, src, durationMs, j, background)
	return TranscodeProcessing, 0
}

func (t *Transcoder) setDone(j *tjob, failed bool) {
	t.mu.Lock()
	j.failed = failed
	j.doneAt = time.Now()
	t.mu.Unlock()
}

func (t *Transcoder) run(fp, src string, durationMs int64, j *tjob, background bool) {
	t.sem <- struct{}{}
	defer func() { <-t.sem }()
	out := t.Path(fp)
	if err := os.MkdirAll(filepath.Dir(out), 0o750); err != nil {
		t.setDone(j, true)
		return
	}
	tmp := out + ".part.mp4"
	defer os.Remove(tmp)
	ctx := context.Background()
	if background {
		ctx = load.Background(ctx)
	}
	err := TranscodeFile(ctx, t.tools, src, tmp, durationMs, func(p float64) {
		t.mu.Lock()
		j.progress = p
		t.mu.Unlock()
	})
	if err != nil {
		t.setDone(j, true)
		return
	}
	if err := os.Rename(tmp, out); err != nil {
		t.setDone(j, true)
		return
	}
	t.setDone(j, false)
}

// TranscodeFile converts src into a browser-friendly H.264/AAC MP4 at out (an existing path
// ending in .mp4). progress, if set, is called with values in [0, 0.99]. With hardware
// encoding enabled it is tried first; if the GPU run fails, the file is encoded in software.
func TranscodeFile(parent context.Context, tools *Tools, src, out string, durationMs int64, progress func(float64)) error {
	if tools.FFmpeg == "" {
		return ErrToolMissing
	}
	levels := transcodeLevels(tools)
	var err error
	for i, level := range levels {
		if err = transcodeOnce(parent, tools, src, out, durationMs, progress, level); err == nil || parent.Err() != nil || i == len(levels)-1 {
			break
		}
		// Expected for codecs the GPU cannot decode; anything else is worth a look.
		slog.Default().Info("hardware transcode failed, trying the next pipeline", "file", filepath.Base(src), "hwaccel", tools.HWAccel, "err", err)
	}
	return err
}

func transcodeOnce(parent context.Context, tools *Tools, src, out string, durationMs int64, progress func(float64), level hwLevel) error {
	ctx, cancel := context.WithTimeout(parent, 6*time.Hour)
	defer cancel()
	in, err := FFInputArgs(src)
	if err != nil {
		return err
	}
	pre, video := transcodeVideoArgs(tools, level)
	args := []string{"-nostdin", "-v", "error", "-y"}
	args = append(args, pre...)
	args = append(args, in...)
	args = append(args, "-i", src, "-map", "0:v:0", "-map", "0:a:0?", "-sn", "-dn")
	args = append(args, video...)
	args = append(args, "-c:a", "aac", "-b:a", "160k", "-ac", "2", "-movflags", "+faststart", "-progress", "pipe:1", "-nostats", out)
	cmd := command(ctx, tools.FFmpeg, args...)
	var stderr limitedBuffer
	stderr.max = 4096
	cmd.Stderr = &stderr
	stdout, err := cmd.StdoutPipe()
	if err != nil {
		return err
	}
	if err := cmd.Start(); err != nil {
		return err
	}
	sc := bufio.NewScanner(stdout)
	for sc.Scan() {
		line := sc.Text()
		if strings.HasPrefix(line, "out_time_us=") || strings.HasPrefix(line, "out_time_ms=") {
			v, err := strconv.ParseInt(line[strings.IndexByte(line, '=')+1:], 10, 64)
			if err == nil && durationMs > 0 && progress != nil {
				p := float64(v) / 1000.0 / float64(durationMs)
				if p > 0.99 {
					p = 0.99
				}
				if p < 0 {
					p = 0
				}
				progress(p)
			}
		}
	}
	if err := cmd.Wait(); err != nil {
		if msg := firstLine(stderr.buf.String()); msg != "" {
			return fmt.Errorf("%w: %s", err, msg)
		}
		return err
	}
	return nil
}

// Sweep removes transcodes whose fingerprint is no longer referenced.
func (t *Transcoder) Sweep(keep func(fp string) bool) {
	filepath.WalkDir(t.dir, func(p string, d os.DirEntry, err error) error {
		if err != nil || d.IsDir() {
			return nil
		}
		name := d.Name()
		if strings.HasSuffix(name, ".part.mp4") {
			if info, e := d.Info(); e == nil && time.Since(info.ModTime()) > 12*time.Hour {
				os.Remove(p)
			}
			return nil
		}
		fp := strings.TrimSuffix(name, ".mp4")
		if info, e := d.Info(); e == nil && time.Since(info.ModTime()) > 24*time.Hour && !keep(fp) {
			os.Remove(p)
		}
		return nil
	})
}

var _ = fmt.Sprintf
