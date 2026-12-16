package api

import (
	"context"
	"crypto/rand"
	"encoding/hex"
	"sync"
)

// kvServerID holds the random id that tells apps two addresses lead to the same server: an app
// asked to use a new address checks it before sending its session there.
const kvServerID = "server_id"

// serverIDState caches the id (Server.sid).
type serverIDState struct {
	mu sync.Mutex
	id string
}

// serverID returns this server's id, creating it on first use. "" without a database.
func (s *Server) serverID(ctx context.Context) string {
	if s.DB == nil {
		return ""
	}
	s.sid.mu.Lock()
	defer s.sid.mu.Unlock()
	if s.sid.id != "" {
		return s.sid.id
	}
	var id string
	if s.DB.R.QueryRowContext(ctx, `SELECT value FROM kv WHERE key=?`, kvServerID).Scan(&id) != nil || id == "" {
		b := make([]byte, 16)
		rand.Read(b)
		// INSERT OR IGNORE: of two first requests at once, the first id written wins for both.
		if _, err := s.DB.W.ExecContext(ctx, `INSERT OR IGNORE INTO kv(key,value) VALUES(?,?)`, kvServerID, hex.EncodeToString(b)); err != nil {
			return ""
		}
		if s.DB.R.QueryRowContext(ctx, `SELECT value FROM kv WHERE key=?`, kvServerID).Scan(&id) != nil || id == "" {
			return ""
		}
	}
	s.sid.id = id
	return id
}
