//go:build !unix

package vault

func mlock(b []byte)   {}
func munlock(b []byte) {}
