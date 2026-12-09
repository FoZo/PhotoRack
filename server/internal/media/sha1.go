package media

import (
	"crypto/sha1"
	"hash"
)

func newSHA1() hash.Hash { return sha1.New() }
