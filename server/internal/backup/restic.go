// Package backup makes scheduled backups of the server (database, keys and, if wanted, the photo
// library) with restic and brings them back, merged into what is there or in place of it.
//
// A snapshot holds two trees: the stage directory (<state>/backup/stage: a consistent database copy,
// the server key and a manifest) and the library. restic runs as a subprocess without a shell;
// secrets reach it through its environment only.
package backup

import (
	"bufio"
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"os"
	"os/exec"
	"regexp"
	"strconv"
	"strings"
	"time"
)

// Errors an administrator can act on; the API maps them to codes.
var (
	ErrWrongPassword = errors.New("the backup exists but the password is wrong")
	ErrNoRepo        = errors.New("there is no backup at this place yet")
	ErrLocked        = errors.New("another program is using this backup")
	ErrBusy          = errors.New("a backup or restore is already running")
	ErrNoRestic      = errors.New("restic is not installed")
	ErrSSHAuth       = errors.New("the SSH server refused the sign-in: check the user, the password or the key")
)

// restic exit codes (0.17 and newer).
const (
	exitIncomplete    = 3 // backup: some files could not be read
	exitNoRepo        = 10
	exitLocked        = 11
	exitWrongPassword = 12
)

const (
	hostName = "photorack"
	tagName  = "photorack"
)

// repo is where a task's snapshots are and how to open them.
type repo struct {
	bin      string
	url      string
	password string // "" = not encrypted
	env      []string
	opts     []string // extra global options
	cache    string
	tmp      string
	limit    int  // MiB/s, 0 = none
	hasty    bool // someone is waiting for the answer: give up when restic starts repeating itself
}

func (r *repo) command(ctx context.Context, args ...string) *exec.Cmd {
	global := append([]string{"--repo", r.url, "--retry-lock", "2m"}, r.opts...)
	if r.limit > 0 {
		kib := strconv.Itoa(r.limit * 1024)
		global = append(global, "--limit-upload", kib, "--limit-download", kib)
	}
	if r.password == "" {
		global = append(global, "--insecure-no-password")
	}
	cmd := exec.CommandContext(ctx, r.bin, append(global, args...)...)
	// Only what restic needs: the server's own environment holds passwords and tokens.
	cmd.Env = append([]string{"PATH=" + os.Getenv("PATH"), "HOME=" + r.tmp, "TMPDIR=" + r.tmp, "RESTIC_CACHE_DIR=" + r.cache,
		"RESTIC_PROGRESS_FPS=1", "GOGC=20"}, r.env...)
	if r.password != "" {
		cmd.Env = append(cmd.Env, "RESTIC_PASSWORD="+r.password)
	}
	// Let restic remove its lock when a run is cancelled.
	cmd.Cancel = func() error { return cmd.Process.Signal(os.Interrupt) }
	cmd.WaitDelay = 20 * time.Second
	return cmd
}

// run executes restic and hands every line of its output to line (nil = ignore).
func (r *repo) run(ctx context.Context, line func([]byte), args ...string) error {
	outer := ctx
	ctx, cancel := context.WithCancel(ctx)
	defer cancel()
	cmd := r.command(ctx, args...)
	var stderr tail
	if r.hasty {
		stderr.giveUp = cancel
	}
	cmd.Stderr = &stderr
	out, err := cmd.StdoutPipe()
	if err != nil {
		return err
	}
	if err := cmd.Start(); err != nil {
		if errors.Is(err, exec.ErrNotFound) || errors.Is(err, os.ErrNotExist) {
			return ErrNoRestic
		}
		return err
	}
	rd := bufio.NewReaderSize(out, 64<<10)
	for {
		b, rerr := rd.ReadBytes('\n')
		if b = bytes.TrimSpace(b); len(b) > 0 && line != nil {
			line(b)
		}
		if rerr != nil {
			break
		}
	}
	io.Copy(io.Discard, rd)
	err = cmd.Wait()
	if err == nil {
		return nil
	}
	if stderr.reason != "" && ctx.Err() != nil && !errors.Is(outer.Err(), context.Canceled) {
		return &resticError{msg: stderr.reason}
	}
	if outer.Err() != nil {
		return outer.Err()
	}
	var ee *exec.ExitError
	if errors.As(err, &ee) {
		switch ee.ExitCode() {
		case exitNoRepo:
			return ErrNoRepo
		case exitLocked:
			return ErrLocked
		case exitWrongPassword:
			return ErrWrongPassword
		}
		return &resticError{code: ee.ExitCode(), msg: message(stderr.String())}
	}
	return err
}

type resticError struct {
	code int
	msg  string
}

func (e *resticError) Error() string {
	if e.msg == "" {
		return fmt.Sprintf("restic failed (exit code %d)", e.code)
	}
	return e.msg
}

// message is the useful part of restic's error output: its last line, taken out of JSON.
func message(s string) string {
	lines := strings.Split(strings.TrimSpace(s), "\n")
	for _, l := range lines { // sftp-pipe says why; restic then only sees a closed connection
		if _, why, ok := strings.Cut(l, ": error: "); ok && strings.HasPrefix(l, "subprocess ") {
			return strings.ToValidUTF8(why, "")
		}
	}
	for i := len(lines) - 1; i >= 0; i-- {
		l := strings.TrimSpace(lines[i])
		var m struct {
			Message string `json:"message"`
			Error   struct {
				Message string `json:"message"`
			} `json:"error"`
		}
		if json.Unmarshal([]byte(l), &m) == nil {
			if l = m.Message; l == "" {
				l = m.Error.Message
			}
		}
		if l = strings.TrimPrefix(l, "Fatal: "); l != "" {
			if len(l) > 500 {
				l = l[:500]
			}
			return strings.ToValidUTF8(l, "")
		}
	}
	return ""
}

// retrying is what restic prints when it repeats a request, which it does for up to 15 minutes even
// when the bucket does not exist or the key is wrong. The reason comes after it.
var retrying = regexp.MustCompile(`retrying after [^:]+: (.+)`)

// tail keeps the end of a stream.
type tail struct {
	b      []byte
	giveUp func() // called at the second repeated request
	tries  int
	reason string // why the last request was repeated
}

func (t *tail) Write(p []byte) (int, error) {
	if m := retrying.FindSubmatch(p); m != nil {
		t.reason = strings.ToValidUTF8(string(m[1]), "")
		if t.tries++; t.tries == 2 && t.giveUp != nil {
			t.giveUp()
		}
	}
	t.b = append(t.b, p...)
	if len(t.b) > 16<<10 {
		t.b = append([]byte(nil), t.b[len(t.b)-8<<10:]...)
	}
	return len(p), nil
}
func (t *tail) String() string { return string(t.b) }

// open checks that the repository can be used.
func (r *repo) open(ctx context.Context) error { return r.run(ctx, nil, "cat", "config") }

func (r *repo) init(ctx context.Context) error { return r.run(ctx, nil, "init") }

// progress is a status line of `restic backup` and `restic restore`.
type progress struct {
	Type       string  `json:"message_type"`
	Percent    float64 `json:"percent_done"`
	Total      int64   `json:"total_bytes"`
	Done       int64   `json:"bytes_done"`     // backup
	Written    int64   `json:"bytes_restored"` // restore
	Skipped    int64   `json:"bytes_skipped"`
	SnapshotID string  `json:"snapshot_id"`
	FilesNew   int64   `json:"files_new"`
	FilesChg   int64   `json:"files_changed"`
	DataAdded  int64   `json:"data_added_packed"`
	TotalBytes int64   `json:"total_bytes_processed"`
	TotalFiles int64   `json:"total_files_processed"`
	// Per file, with -vv.
	Action string `json:"action"`
	Size   int64  `json:"size"`

	Restored int64 `json:"-"` // files written; restic's own number counts folders too
}

// backup writes a snapshot. incomplete reports that some files could not be read.
func (r *repo) backup(ctx context.Context, paths, excludes []string, on func(progress)) (sum progress, incomplete bool, err error) {
	args := []string{"backup", "--json", "--host", hostName, "--tag", tagName}
	for _, e := range excludes {
		args = append(args, "--exclude", escapePattern(e))
	}
	args = append(append(args, "--"), paths...)
	err = r.run(ctx, func(b []byte) {
		var p progress
		if json.Unmarshal(b, &p) != nil {
			return
		}
		switch p.Type {
		case "status":
			on(p)
		case "summary":
			sum = p
		}
	}, args...)
	var re *resticError
	if errors.As(err, &re) && re.code == exitIncomplete && sum.SnapshotID != "" {
		return sum, true, nil
	}
	return sum, false, err
}

// restore writes the tree below path (absolute, as in the snapshot) into target. excludes are
// relative to path.
func (r *repo) restore(ctx context.Context, snapshot, path, target, overwrite string, excludes []string, on func(progress)) (sum progress, err error) {
	args := []string{"restore", snapshot + ":" + path, "--json", "-vv", "--target", target, "--overwrite", overwrite}
	written := int64(0)
	for _, e := range excludes {
		args = append(args, "--exclude", escapePattern("/"+e))
	}
	err = r.run(ctx, func(b []byte) {
		var p progress
		if json.Unmarshal(b, &p) != nil {
			return
		}
		switch p.Type {
		case "status":
			on(p)
		case "verbose_status":
			if (p.Action == "restored" || p.Action == "updated") && p.Size > 0 { // folders have no size
				written++
			}
		case "summary":
			sum = p
		}
	}, args...)
	sum.Restored = written
	return sum, err
}

// Snapshot is one restorable point in time.
type Snapshot struct {
	ID    string    `json:"id"`
	Time  time.Time `json:"time"`
	Bytes int64     `json:"bytes"`
	Files int64     `json:"files"`
	// Photos: the library is in it, not only the database.
	Photos bool `json:"photos"`

	stage, library string
}

func (r *repo) snapshots(ctx context.Context) ([]Snapshot, error) {
	var buf bytes.Buffer
	if err := r.run(ctx, func(b []byte) { buf.Write(b) }, "snapshots", "--json", "--tag", tagName); err != nil {
		return nil, err
	}
	var raw []struct {
		ID      string    `json:"id"`
		Time    time.Time `json:"time"`
		Paths   []string  `json:"paths"`
		Summary *progress `json:"summary"`
	}
	if err := json.Unmarshal(buf.Bytes(), &raw); err != nil {
		return nil, fmt.Errorf("unexpected answer from restic: %w", err)
	}
	out := []Snapshot{}
	for i := len(raw) - 1; i >= 0; i-- { // newest first
		s := Snapshot{ID: raw[i].ID, Time: raw[i].Time}
		for _, p := range raw[i].Paths {
			if strings.HasSuffix(p, stageSuffix) {
				s.stage = p
			} else {
				s.library, s.Photos = p, true
			}
		}
		if s.stage == "" {
			continue // not made by PhotoRack
		}
		if raw[i].Summary != nil {
			s.Bytes, s.Files = raw[i].Summary.TotalBytes, raw[i].Summary.TotalFiles
		}
		out = append(out, s)
	}
	return out, nil
}

// list returns the entries below path in the snapshot, relative to it; true = directory.
func (r *repo) list(ctx context.Context, snapshot, path string) (map[string]bool, error) {
	out := map[string]bool{}
	prefix := strings.TrimSuffix(path, "/") + "/"
	err := r.run(ctx, func(b []byte) {
		var n struct {
			Path   string `json:"path"`
			Type   string `json:"type"`
			Struct string `json:"struct_type"`
		}
		if json.Unmarshal(b, &n) == nil && n.Struct == "node" && strings.HasPrefix(n.Path, prefix) {
			out[n.Path[len(prefix):]] = n.Type == "dir"
		}
	}, "ls", "--json", "--recursive", snapshot, path)
	return out, err
}

func (r *repo) forget(ctx context.Context, daily, weekly, monthly int) error {
	args := []string{"forget", "--tag", tagName, "--group-by", "host", "--keep-within", "2d", "--prune"}
	for _, k := range []struct {
		flag string
		n    int
	}{{"--keep-daily", daily}, {"--keep-weekly", weekly}, {"--keep-monthly", monthly}} {
		if k.n > 0 {
			args = append(args, k.flag, fmt.Sprint(k.n))
		}
	}
	return r.run(ctx, nil, args...)
}

// escapePattern makes a path a literal restic exclude pattern.
func escapePattern(p string) string {
	return strings.NewReplacer(`\`, `\\`, `*`, `\*`, `?`, `\?`, `[`, `\[`).Replace(p)
}
