package api

import (
	"encoding/json"

	"photorack/internal/vfs"
)

func jsonUnmarshal(b json.RawMessage, v any) error { return json.Unmarshal(b, v) }

func validName(n string) error { return vfs.ValidName(n) }
