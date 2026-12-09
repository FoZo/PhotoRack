// Package zipstream streams ZIP archives (store method, no compression) without temp files.
package zipstream

import (
	"archive/zip"
	"context"
	"io"
	"io/fs"
	"os"
	"path/filepath"
	"strings"
	"time"
)

// Entry is a file or directory to include.
type Entry struct {
	Name string // path inside the archive, "/" separated; directories end with "/"
	Abs  string // absolute path on disk
}

// Filter decides whether a regular file name is included.
type Filter func(name string) bool

// IsHidden reports names that are never archived.
func IsHidden(name string) bool {
	if strings.HasPrefix(name, ".") {
		return true
	}
	switch strings.ToLower(name) {
	case "@eadir", "#recycle", "$recycle.bin", "lost+found", "thumbs.db", "desktop.ini":
		return true
	}
	return false
}

// UniqueName returns name, or "name (n)" before the extension, if already used.
func UniqueName(used map[string]bool, name string) string {
	if !used[strings.ToLower(name)] {
		used[strings.ToLower(name)] = true
		return name
	}
	ext := filepath.Ext(name)
	base := strings.TrimSuffix(name, ext)
	for i := 1; ; i++ {
		c := base + " (" + itoa(i) + ")" + ext
		if !used[strings.ToLower(c)] {
			used[strings.ToLower(c)] = true
			return c
		}
	}
}

func itoa(i int) string {
	if i == 0 {
		return "0"
	}
	var b [12]byte
	p := len(b)
	for i > 0 {
		p--
		b[p] = byte('0' + i%10)
		i /= 10
	}
	return string(b[p:])
}

// ExpandDir walks a directory (never following symlinks) and appends entries under prefix.
func ExpandDir(entries *[]Entry, prefix, abs string, keep Filter) error {
	return ExpandDirFiltered(entries, prefix, abs, keep, nil)
}

// ExpandDirFiltered is ExpandDir with an extra predicate on directories (absolute
// path); subtrees for which it returns false are skipped entirely.
func ExpandDirFiltered(entries *[]Entry, prefix, abs string, keep Filter, allowDir func(abs string) bool) error {
	*entries = append(*entries, Entry{Name: prefix + "/", Abs: abs})
	return filepath.WalkDir(abs, func(p string, d fs.DirEntry, err error) error {
		if err != nil {
			return nil // unreadable entries are skipped
		}
		if p == abs {
			return nil
		}
		if IsHidden(d.Name()) {
			if d.IsDir() {
				return filepath.SkipDir
			}
			return nil
		}
		if d.Type()&fs.ModeSymlink != 0 {
			return nil
		}
		rel, err := filepath.Rel(abs, p)
		if err != nil {
			return nil
		}
		name := prefix + "/" + filepath.ToSlash(rel)
		if d.IsDir() {
			if allowDir != nil && !allowDir(p) {
				return filepath.SkipDir
			}
			*entries = append(*entries, Entry{Name: name + "/", Abs: p})
			return nil
		}
		if d.Type().IsRegular() && (keep == nil || keep(d.Name())) {
			*entries = append(*entries, Entry{Name: name, Abs: p})
		}
		return nil
	})
}

// Write streams entries as a ZIP archive to w.
func Write(ctx context.Context, w io.Writer, entries []Entry) error {
	zw := zip.NewWriter(w)
	for _, e := range entries {
		if err := ctx.Err(); err != nil {
			return err
		}
		if strings.HasSuffix(e.Name, "/") {
			st, err := os.Stat(e.Abs)
			mod := time.Now()
			if err == nil {
				mod = st.ModTime()
			}
			if _, err := zw.CreateHeader(&zip.FileHeader{Name: e.Name, Method: zip.Store, Modified: mod}); err != nil {
				return err
			}
			continue
		}
		f, err := os.Open(e.Abs)
		if err != nil {
			continue // vanished or unreadable: skip
		}
		st, err := f.Stat()
		if err != nil || !st.Mode().IsRegular() {
			f.Close()
			continue
		}
		hw, err := zw.CreateHeader(&zip.FileHeader{Name: e.Name, Method: zip.Store, Modified: st.ModTime()})
		if err != nil {
			f.Close()
			return err
		}
		_, err = io.Copy(hw, &ctxReader{ctx, f})
		f.Close()
		if err != nil {
			return err
		}
	}
	return zw.Close()
}

type ctxReader struct {
	ctx context.Context
	r   io.Reader
}

func (c *ctxReader) Read(p []byte) (int, error) {
	if err := c.ctx.Err(); err != nil {
		return 0, err
	}
	return c.r.Read(p)
}
