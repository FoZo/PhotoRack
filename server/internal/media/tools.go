package media

import (
	"bytes"
	"context"
	"errors"
	"fmt"
	"os"
	"os/exec"
	"regexp"
	"strconv"
	"strings"
	"sync"
	"time"

	"photorack/internal/load"
)

// Tools holds the detected external programs.
type Tools struct {
	FFmpeg    string
	FFprobe   string
	Magick    string   // "magick" or "convert"
	MagickPre []string // extra leading args (none for both currently)
	Exiftool  string

	// Hardware video encoding for transcodes (HWAccelOff = software); set by EnableHWAccel.
	HWAccel  string
	HWDevice string

	Versions map[string]string
}

var verRe = regexp.MustCompile(`\d+(\.\d+)+`)

// Detect locates external tools. Missing tools are left empty (features degrade).
func Detect() *Tools {
	t := &Tools{Versions: map[string]string{}}
	t.FFmpeg, _ = exec.LookPath("ffmpeg")
	t.FFprobe, _ = exec.LookPath("ffprobe")
	t.Exiftool, _ = exec.LookPath("exiftool")
	if p, err := exec.LookPath("magick"); err == nil {
		t.Magick = p
	} else if p, err := exec.LookPath("convert"); err == nil {
		t.Magick = p
	}
	ctx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
	defer cancel()
	if t.FFmpeg != "" {
		if out, _, err := Run(ctx, 5*time.Second, t.FFmpeg, "-version"); err == nil {
			t.Versions["ffmpeg"] = verRe.FindString(strings.SplitN(string(out), "\n", 2)[0])
		}
	}
	if t.Exiftool != "" {
		if out, _, err := Run(ctx, 5*time.Second, t.Exiftool, "-ver"); err == nil {
			t.Versions["exiftool"] = strings.TrimSpace(string(out))
		}
	}
	if t.Magick != "" {
		args := []string{"-version"}
		if out, _, err := Run(ctx, 5*time.Second, t.Magick, args...); err == nil {
			t.Versions["imagemagick"] = verRe.FindString(strings.SplitN(string(out), "\n", 2)[0])
		}
	}
	return t
}

// ErrToolMissing is returned when a required external program is unavailable.
var ErrToolMissing = errors.New("required tool not installed")

type limitedBuffer struct {
	buf bytes.Buffer
	max int
}

func (l *limitedBuffer) Write(p []byte) (int, error) {
	if l.buf.Len() < l.max {
		room := l.max - l.buf.Len()
		if len(p) > room {
			l.buf.Write(p[:room])
		} else {
			l.buf.Write(p)
		}
	}
	return len(p), nil
}

// Run executes a program without a shell, with a timeout, returning stdout and stderr.
// nicePath is the nice program, used to start background work at low priority ("" = none).
var nicePath = sync.OnceValue(func() string { p, _ := exec.LookPath("nice"); return p })

// command builds a command for name, at low priority when ctx is background work (see load).
func command(ctx context.Context, name string, args ...string) *exec.Cmd {
	if n := load.NiceFor(ctx); n > 0 && nicePath() != "" {
		// nice replaces itself with the program, so ctx still stops the program itself.
		return exec.CommandContext(ctx, nicePath(), append([]string{"-n", strconv.Itoa(n), name}, args...)...)
	}
	return exec.CommandContext(ctx, name, args...)
}

// Stdout is capped at 256 MiB, stderr at 64 KiB.
func Run(ctx context.Context, timeout time.Duration, name string, args ...string) ([]byte, []byte, error) {
	return RunIn(ctx, timeout, "", name, args...)
}

// RunIn is Run with a working directory.
func RunIn(ctx context.Context, timeout time.Duration, dir, name string, args ...string) ([]byte, []byte, error) {
	if name == "" {
		return nil, nil, ErrToolMissing
	}
	cctx, cancel := context.WithTimeout(ctx, timeout)
	defer cancel()
	cmd := command(cctx, name, args...)
	cmd.Dir = dir
	cmd.Env = append(os.Environ(), "LC_ALL=C.UTF-8")
	so := &limitedBuffer{max: 256 << 20}
	se := &limitedBuffer{max: 64 << 10}
	cmd.Stdout, cmd.Stderr = so, se
	cmd.WaitDelay = 5 * time.Second
	err := cmd.Run()
	if err != nil {
		if cctx.Err() != nil {
			err = fmt.Errorf("%s: %w", name, cctx.Err())
		} else {
			err = fmt.Errorf("%s: %w: %s", name, err, firstLine(se.buf.String()))
		}
	}
	return so.buf.Bytes(), se.buf.Bytes(), err
}

func firstLine(s string) string {
	s = strings.TrimSpace(s)
	if i := strings.IndexByte(s, '\n'); i >= 0 {
		s = s[:i]
	}
	if len(s) > 300 {
		s = s[:300]
	}
	return s
}
