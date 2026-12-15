// Package dedupe places a file that already exists elsewhere in the library without a second
// copy on disk, and merges identical files so they share their blocks.
//
// Placing tries, in order: a reflink (a new, independent file that shares the blocks of the
// original: btrfs, XFS, bcachefs, ZFS 2.2+), a hard link (a second name for the same file; any
// local Linux filesystem), and, only when allowed, a plain copy. Which of them work is learned
// per pair of filesystems from the first attempt and remembered until restart.
package dedupe

import (
	"errors"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"sync"
	"time"
)

// Method is how a file was placed or merged.
type Method string

// Methods.
const (
	None     Method = ""
	Reflink  Method = "reflink"
	Hardlink Method = "hardlink"
	Copy     Method = "copy"
)

// Modes chosen by the admin.
const (
	ModeAuto    = "auto"    // reflink, else hard link
	ModeReflink = "reflink" // reflink only
	ModeOff     = "off"     // never place or merge
)

// Settings are the admin's choices.
type Settings struct {
	Mode string `json:"mode"`
	// AllowCopy places a real copy when neither a reflink nor a hard link is possible.
	AllowCopy bool `json:"allowCopy"`
	// MergeUploads merges every finished upload with an identical file anywhere in the
	// library (reflink sharing only: invisible to users, nothing else changes).
	MergeUploads bool `json:"mergeUploads"`
}

// Defaults: automatic placing, no copies, merging uploads on.
func Defaults() Settings { return Settings{Mode: ModeAuto, MergeUploads: true} }

// Validate checks the settings.
func (s Settings) Validate() error {
	switch s.Mode {
	case ModeAuto, ModeReflink, ModeOff:
		return nil
	}
	return errors.New("mode must be auto, reflink or off")
}

// ErrUnsupported means no allowed method works for the two locations.
var ErrUnsupported = errors.New("no way to place the file here")

// Caps is what works on one filesystem.
type Caps struct {
	FS       string `json:"fs"`
	Reflink  bool   `json:"reflink"`
	Hardlink bool   `json:"hardlink"`
	Dedupe   bool   `json:"dedupe"` // blocks of identical files can be shared afterwards
}

type pair struct{ src, dst uint64 }

type pairState struct {
	noReflink, noLink, noDedupe bool
}

// Placer places and merges files. The zero value is not usable: use New.
type Placer struct {
	mu       sync.RWMutex
	settings Settings
	pairs    map[pair]*pairState
}

// New returns a placer with the given settings.
func New(s Settings) *Placer {
	return &Placer{settings: s, pairs: map[pair]*pairState{}}
}

// Settings returns the current settings.
func (p *Placer) Settings() Settings {
	if p == nil {
		return Settings{Mode: ModeOff}
	}
	p.mu.RLock()
	defer p.mu.RUnlock()
	return p.settings
}

// Set replaces the settings.
func (p *Placer) Set(s Settings) {
	p.mu.Lock()
	p.settings = s
	p.mu.Unlock()
}

func (p *Placer) state(k pair) *pairState {
	p.mu.Lock()
	defer p.mu.Unlock()
	st := p.pairs[k]
	if st == nil {
		st = &pairState{}
		p.pairs[k] = st
	}
	return st
}

func (p *Placer) note(k pair, f func(*pairState)) {
	p.mu.Lock()
	f(p.pairs[k])
	p.mu.Unlock()
}

// Enabled reports whether placing is switched on.
func (p *Placer) Enabled() bool { return p != nil && p.Settings().Mode != ModeOff }

// Place makes dst (which must not exist; its directory must) hold the content of src. mtime,
// when not zero, becomes the modification time of a reflinked or copied file (a hard link
// shares the original's).
func (p *Placer) Place(src, dst string, mtime time.Time) (Method, error) {
	set := p.Settings()
	if set.Mode == ModeOff {
		return None, ErrUnsupported
	}
	k := pair{devOf(src), devOf(filepath.Dir(dst))}
	st := p.state(k)
	p.mu.RLock()
	noReflink, noLink := st.noReflink, st.noLink
	p.mu.RUnlock()

	if !noReflink {
		err := cloneFile(src, dst)
		if err == nil {
			setTime(dst, mtime)
			return Reflink, nil
		}
		if os.IsExist(err) {
			return None, err
		}
		if unsupported(err) {
			p.note(k, func(s *pairState) { s.noReflink = true })
		} else {
			return None, err
		}
	}
	if set.Mode == ModeAuto && !noLink {
		err := os.Link(src, dst)
		if err == nil {
			return Hardlink, nil
		}
		if os.IsExist(err) {
			return None, err
		}
		if unsupported(err) {
			p.note(k, func(s *pairState) { s.noLink = true })
		} else {
			return None, err
		}
	}
	if set.AllowCopy {
		if err := copyFile(src, dst); err != nil {
			return None, err
		}
		setTime(dst, mtime)
		return Copy, nil
	}
	return None, ErrUnsupported
}

func setTime(path string, t time.Time) {
	if !t.IsZero() {
		os.Chtimes(path, t, t)
	}
}

// copyFile writes a new file dst with the bytes of src (O_EXCL: never replaces a file).
func copyFile(src, dst string) error {
	in, err := os.Open(src)
	if err != nil {
		return err
	}
	defer in.Close()
	out, err := os.OpenFile(dst, os.O_WRONLY|os.O_CREATE|os.O_EXCL, 0o644)
	if err != nil {
		return err
	}
	if _, err := io.Copy(out, in); err != nil {
		out.Close()
		os.Remove(dst)
		return err
	}
	if err := out.Close(); err != nil {
		os.Remove(dst)
		return err
	}
	return nil
}

// MergeResult says what Merge did.
type MergeResult struct {
	Method Method
	Bytes  int64 // bytes that now share blocks (reflink) or the file size (hard link)
}

// Merge makes dup share its blocks with orig. Both must have the same content; the kernel
// compares the bytes itself for a reflink merge, a hard link merge compares them first.
// allowLink permits replacing dup by a hard link to orig when sharing blocks is not supported
// (only for two files of the same owner: a hard link is one file under two names).
func (p *Placer) Merge(orig, dup string, allowLink bool) (MergeResult, error) {
	set := p.Settings()
	if set.Mode == ModeOff {
		return MergeResult{}, ErrUnsupported
	}
	k := pair{devOf(orig), devOf(dup)}
	st := p.state(k)
	p.mu.RLock()
	noDedupe, noLink := st.noDedupe, st.noLink
	p.mu.RUnlock()
	if same, _ := sameFile(orig, dup); same || sharesBlocks(orig, dup) {
		return MergeResult{}, nil // merged before
	}
	if !noDedupe && k.src == k.dst {
		n, err := dedupeRange(orig, dup)
		if err == nil {
			return MergeResult{Method: Reflink, Bytes: n}, nil
		}
		if errors.Is(err, errDiffers) {
			return MergeResult{}, err
		}
		if unsupported(err) {
			p.note(k, func(s *pairState) { s.noDedupe = true })
		} else {
			return MergeResult{}, err
		}
	}
	if !allowLink || set.Mode != ModeAuto || noLink || k.src != k.dst {
		return MergeResult{}, ErrUnsupported
	}
	eq, err := equalFiles(orig, dup)
	if err != nil {
		return MergeResult{}, err
	}
	if !eq {
		return MergeResult{}, errDiffers
	}
	st2, err := os.Stat(dup)
	if err != nil {
		return MergeResult{}, err
	}
	tmp := filepath.Join(filepath.Dir(dup), fmt.Sprintf(".photorack-merge-%d", time.Now().UnixNano()))
	if err := os.Link(orig, tmp); err != nil {
		if unsupported(err) {
			p.note(k, func(s *pairState) { s.noLink = true })
			return MergeResult{}, ErrUnsupported
		}
		return MergeResult{}, err
	}
	if err := os.Rename(tmp, dup); err != nil {
		os.Remove(tmp)
		return MergeResult{}, err
	}
	return MergeResult{Method: Hardlink, Bytes: st2.Size()}, nil
}

var errDiffers = errors.New("the files differ")

// IsDiffers reports that two files have different content.
func IsDiffers(err error) bool { return errors.Is(err, errDiffers) }

func equalFiles(a, b string) (bool, error) {
	fa, err := os.Open(a)
	if err != nil {
		return false, err
	}
	defer fa.Close()
	fb, err := os.Open(b)
	if err != nil {
		return false, err
	}
	defer fb.Close()
	sa, _ := fa.Stat()
	sb, _ := fb.Stat()
	if sa == nil || sb == nil || sa.Size() != sb.Size() {
		return false, nil
	}
	ba, bb := make([]byte, 1<<20), make([]byte, 1<<20)
	for {
		na, ea := io.ReadFull(fa, ba)
		nb, eb := io.ReadFull(fb, bb)
		if na != nb || string(ba[:na]) != string(bb[:nb]) {
			return false, nil
		}
		if ea == io.EOF || ea == io.ErrUnexpectedEOF {
			return eb == io.EOF || eb == io.ErrUnexpectedEOF, nil
		}
		if ea != nil {
			return false, ea
		}
		if eb != nil {
			return false, eb
		}
	}
}

// SameFile reports whether a and b are one file (hard links).
func SameFile(a, b string) bool { s, _ := sameFile(a, b); return s }

func sameFile(a, b string) (bool, error) {
	sa, err := os.Stat(a)
	if err != nil {
		return false, err
	}
	sb, err := os.Stat(b)
	if err != nil {
		return false, err
	}
	return os.SameFile(sa, sb), nil
}

// Probe tests in dir (writable, inside the library) what works there and cleans up.
func Probe(dir string) Caps {
	c := Caps{FS: fsName(dir)}
	a := filepath.Join(dir, fmt.Sprintf(".photorack-probe-%d-a", time.Now().UnixNano()))
	if err := os.WriteFile(a, make([]byte, 8192), 0o600); err != nil {
		return c
	}
	defer os.Remove(a)
	b := a[:len(a)-1] + "b"
	if cloneFile(a, b) == nil {
		c.Reflink = true
		os.Remove(b)
	}
	if os.Link(a, b) == nil {
		c.Hardlink = true
		os.Remove(b)
	}
	if os.WriteFile(b, make([]byte, 8192), 0o600) == nil {
		if _, err := dedupeRange(a, b); err == nil {
			c.Dedupe = true
		}
		os.Remove(b)
	}
	return c
}
