// Package vfs implements virtual path validation/resolution and permission checks.
// The API never exposes real disk paths; every path from a client goes through here.
package vfs

import (
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"strings"
	"unicode/utf8"
)

// Errors returned by path handling.
var (
	ErrInvalidPath = errors.New("invalid path")
	ErrNotFound    = errors.New("not found")
	ErrForbidden   = errors.New("forbidden")
)

// InternalDir is the app-private directory inside the data dir.
const InternalDir = ".photorack"

// LegacyInternalDir is the pre-rename name; it is migrated at startup and must stay invisible
// and inaccessible if a migration was only partial.
const LegacyInternalDir = ".photofolder"

var ignoredNames = map[string]bool{
	"@eadir": true, "#recycle": true, "$recycle.bin": true, "lost+found": true,
	"thumbs.db": true, "desktop.ini": true,
}

// IsIgnoredName reports whether a directory entry must be invisible to the app.
func IsIgnoredName(name string) bool {
	if name == "" || strings.HasPrefix(name, ".") {
		return true
	}
	return ignoredNames[strings.ToLower(name)]
}

// HasBadChars reports whether s contains characters that are never allowed in names
// (invalid UTF-8, control characters, backslash, line separators, bidi overrides).
func HasBadChars(s string) bool { return hasBadChars(s) }

func hasBadChars(s string) bool {
	if !utf8.ValidString(s) {
		return true
	}
	for _, r := range s {
		if r < 0x20 || r == 0x7f || r == '\\' || r == 0 {
			return true
		}
		// Unicode line/paragraph separators and bidi overrides are rejected too.
		if r == 0x2028 || r == 0x2029 || (r >= 0x202a && r <= 0x202e) || (r >= 0x2066 && r <= 0x2069) {
			return true
		}
	}
	return false
}

// ValidName validates a single new file/folder name.
func ValidName(n string) error {
	if n == "" || len(n) > 255 {
		return fmt.Errorf("%w: bad name length", ErrInvalidPath)
	}
	if strings.ContainsRune(n, '/') || hasBadChars(n) {
		return fmt.Errorf("%w: bad character in name", ErrInvalidPath)
	}
	if n == "." || n == ".." || strings.HasPrefix(n, ".") || IsIgnoredName(n) {
		return fmt.Errorf("%w: reserved name", ErrInvalidPath)
	}
	if strings.HasSuffix(n, " ") || strings.HasSuffix(n, ".") {
		return fmt.Errorf("%w: name must not end with space or dot", ErrInvalidPath)
	}
	return nil
}

// CleanVirtual validates a virtual path and returns its canonical form
// ("/" for root, no trailing slash). It rejects "..", ".", NUL, control
// characters, backslashes, hidden or reserved components.
func CleanVirtual(p string) (string, error) {
	if p == "" || p[0] != '/' || len(p) > 4096 || hasBadChars(p) {
		return "", ErrInvalidPath
	}
	parts := strings.Split(p[1:], "/")
	out := make([]string, 0, len(parts))
	for i, c := range parts {
		if c == "" {
			if i == len(parts)-1 {
				continue // single trailing slash tolerated
			}
			return "", ErrInvalidPath
		}
		if c == "." || c == ".." || len(c) > 255 || IsIgnoredName(c) {
			return "", ErrInvalidPath
		}
		out = append(out, c)
	}
	if len(out) == 0 {
		return "/", nil
	}
	return "/" + strings.Join(out, "/"), nil
}

// Resolver turns relative real paths into verified absolute paths.
type Resolver struct {
	Root string // absolute, symlink-resolved data directory
}

// NewResolver creates a resolver for dataDir.
func NewResolver(dataDir string) (*Resolver, error) {
	abs, err := filepath.Abs(dataDir)
	if err != nil {
		return nil, err
	}
	res, err := filepath.EvalSymlinks(abs)
	if err != nil {
		return nil, err
	}
	return &Resolver{Root: res}, nil
}

func within(base, p string) bool {
	if p == base {
		return true
	}
	return strings.HasPrefix(p, strings.TrimRight(base, string(filepath.Separator))+string(filepath.Separator))
}

// Abs returns the absolute path for the real relative path rel and verifies,
// after resolving symlinks, that it stays inside the permission root `root`
// (also a real relative path, e.g. "users/alice"). The last component may not
// exist yet (for creation); then its parent is verified.
func (r *Resolver) Abs(rel, root string) (string, error) {
	if rel == "" || strings.ContainsRune(rel, 0) || filepath.IsAbs(rel) {
		return "", ErrInvalidPath
	}
	for _, c := range strings.Split(rel, "/") {
		if c == "" || c == "." || c == ".." {
			return "", ErrInvalidPath
		}
	}
	for _, d := range []string{InternalDir, LegacyInternalDir} {
		if rel == d || strings.HasPrefix(rel, d+"/") {
			return "", ErrForbidden
		}
	}
	rootAbs, err := filepath.EvalSymlinks(filepath.Join(r.Root, filepath.FromSlash(root)))
	if err != nil {
		return "", ErrNotFound
	}
	if !within(r.Root, rootAbs) {
		return "", ErrForbidden
	}
	full := filepath.Join(r.Root, filepath.FromSlash(rel))
	res, err := filepath.EvalSymlinks(full)
	if err != nil {
		if !errors.Is(err, os.ErrNotExist) {
			return "", ErrNotFound
		}
		// Creation case: verify the parent and re-attach the final name.
		parent, perr := filepath.EvalSymlinks(filepath.Dir(full))
		if perr != nil {
			return "", ErrNotFound
		}
		if !within(rootAbs, parent) {
			return "", ErrForbidden
		}
		return filepath.Join(parent, filepath.Base(full)), nil
	}
	if !within(rootAbs, res) {
		return "", ErrForbidden
	}
	return res, nil
}

// RelOf converts an absolute path (inside the resolved root) to a real relative path.
func (r *Resolver) RelOf(abs string) (string, bool) {
	rel, err := filepath.Rel(r.Root, abs)
	if err != nil || rel == "." || rel == ".." || strings.HasPrefix(rel, ".."+string(filepath.Separator)) {
		return "", false
	}
	return filepath.ToSlash(rel), true
}
