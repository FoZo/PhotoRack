//go:build !linux

package dedupe

import (
	"errors"
	"os"
)

var errNotLinux = errors.New("only on Linux")

func devOf(path string) uint64 { return 0 }

func cloneFile(src, dst string) error { return errNotLinux }

func dedupeRange(orig, dup string) (int64, error) { return 0, errNotLinux }

func unsupported(err error) bool {
	return errors.Is(err, errNotLinux) || errors.Is(err, os.ErrPermission)
}

func fsName(path string) string { return "" }

func sharesBlocks(a, b string) bool { return false }
