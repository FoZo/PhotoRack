//go:build unix

package vault

import "syscall"

// mlock pins key memory so it is not swapped out (best effort; failures are ignored).
func mlock(b []byte) {
	if len(b) > 0 {
		_ = syscall.Mlock(b)
	}
}

func munlock(b []byte) {
	if len(b) > 0 {
		_ = syscall.Munlock(b)
	}
}
