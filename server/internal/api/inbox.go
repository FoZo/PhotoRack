package api

import (
	"context"
	"database/sql"
	"encoding/json"
	"net/http"
	"strings"
	"sync"
	"time"

	"photorack/internal/db"
	"photorack/internal/vfs"
)

// The bell: each user's own notifications. See migration 020_inbox.sql.

// Kinds of inbox items. data holds what the clients show (all optional strings/numbers).
const (
	inboxShare      = "share"         // a folder was shared with the user: by, name
	inboxAlbumShare = "album_share"   // an album was shared with the user: by, name, albumId
	inboxNewPeople  = "new_people"    // count = people found (unnamed)
	inboxSharedAdd  = "shared_add"    // by, name (folder), path (real); count = files
	inboxLinkOpened = "link_opened"   // name, linkId; count = times opened
	inboxBackup     = "backup_failed" // administrators: name (of the backup task); count = failures
)

// inboxKeep is how many items a user keeps; older ones go.
const inboxKeep = 200

// inboxAdd records one event for each user. A non-empty key joins the user's unread item of the
// same kind and key: its count grows by n and its data is replaced.
func (s *Server) inboxAdd(ctx context.Context, userIDs []int64, kind, key string, n int, data map[string]any) {
	if len(userIDs) == 0 || n <= 0 {
		return
	}
	raw, _ := json.Marshal(data)
	now := time.Now().Unix()
	var done []int64
	err := s.DB.Tx(ctx, func(tx *sql.Tx) error {
		for _, uid := range userIDs {
			if key != "" {
				res, err := tx.ExecContext(ctx, `UPDATE inbox SET count=count+?, data=?, updated_at=? WHERE user_id=? AND kind=? AND key=? AND read_at IS NULL`,
					n, string(raw), now, uid, kind, key)
				if err != nil {
					return err
				}
				if c, _ := res.RowsAffected(); c > 0 {
					done = append(done, uid)
					continue
				}
			}
			if _, err := tx.ExecContext(ctx, `INSERT INTO inbox(user_id,kind,key,data,count,created_at,updated_at) VALUES(?,?,?,?,?,?,?)`,
				uid, kind, key, string(raw), n, now, now); err != nil {
				return err
			}
			if _, err := tx.ExecContext(ctx, `DELETE FROM inbox WHERE user_id=? AND id NOT IN (SELECT id FROM inbox WHERE user_id=? ORDER BY updated_at DESC, id DESC LIMIT ?)`,
				uid, uid, inboxKeep); err != nil {
				return err
			}
			done = append(done, uid)
		}
		return nil
	})
	if err != nil {
		s.Log.Warn("inbox", "kind", kind, "err", err)
		return
	}
	for _, uid := range done {
		s.Hub.NotifyUser(uid, []string{"/inbox"})
	}
}

// groupUserIDs returns the active members of a group (every active user for the built-in
// Everyone), without except.
func (s *Server) groupUserIDs(ctx context.Context, groupID, except int64) []int64 {
	rows, err := s.DB.R.QueryContext(ctx, `SELECT u.id FROM users u WHERE u.disabled=0 AND u.id<>? AND (
		EXISTS (SELECT 1 FROM user_groups g WHERE g.id=? AND g.builtin=1)
		OR u.id IN (SELECT user_id FROM group_members WHERE group_id=?))`, except, groupID, groupID)
	if err != nil {
		return nil
	}
	defer rows.Close()
	var out []int64
	for rows.Next() {
		var id int64
		if rows.Scan(&id) == nil {
			out = append(out, id)
		}
	}
	return out
}

// displayName is the name shown for a user in notifications.
func displayName(username, display string) string {
	if strings.TrimSpace(display) != "" {
		return display
	}
	return username
}

// ---- photos added to the shared space ----

// sharedAdds collects the uploads into shared folders for a while, so that one notification says
// "Maria added 42 photos to Summer 2026" instead of 42 of them.
type sharedAdds struct {
	mu      sync.Mutex
	pending map[string]*sharedAdd // key: uploader id + "|" + folder
}

type sharedAdd struct {
	by    int64
	name  string
	dir   string
	count int
	timer *time.Timer
}

// sharedAddQuiet: a batch is announced once no file was added to it for this long.
var sharedAddQuiet = 45 * time.Second

// noteSharedAdd is called for every file a user stores in the shared space (dir is its real
// folder, below "shared").
func (s *Server) noteSharedAdd(byID int64, byName, dir string) {
	if dir != "shared" && !strings.HasPrefix(dir, "shared/") {
		return
	}
	s.adds.mu.Lock()
	defer s.adds.mu.Unlock()
	if s.adds.pending == nil {
		s.adds.pending = map[string]*sharedAdd{}
	}
	k := itoa64(byID) + "|" + dir
	p := s.adds.pending[k]
	if p == nil {
		p = &sharedAdd{by: byID, name: byName, dir: dir}
		s.adds.pending[k] = p
		p.timer = time.AfterFunc(sharedAddQuiet, func() { s.flushSharedAdd(k) })
	} else {
		p.timer.Reset(sharedAddQuiet)
	}
	p.count++
}

func (s *Server) flushSharedAdd(k string) {
	s.adds.mu.Lock()
	p := s.adds.pending[k]
	delete(s.adds.pending, k)
	s.adds.mu.Unlock()
	if p == nil {
		return
	}
	ctx, cancel := context.WithTimeout(context.Background(), time.Minute)
	defer cancel()
	// Everybody else who can read the folder.
	rows, err := s.DB.R.QueryContext(ctx, `SELECT id FROM users WHERE disabled=0 AND id<>?`, p.by)
	if err != nil {
		return
	}
	var ids []int64
	for rows.Next() {
		var id int64
		if rows.Scan(&id) == nil {
			ids = append(ids, id)
		}
	}
	rows.Close()
	var to []int64
	for _, id := range ids {
		u, err := s.Auth.GetUser(ctx, id)
		if err != nil {
			continue
		}
		a, err := s.accessFor(ctx, u)
		if err != nil {
			continue
		}
		if a.RightsFor(p.dir).Has(vfs.RRead) {
			to = append(to, id)
		}
	}
	name := p.dir[strings.LastIndex(p.dir, "/")+1:]
	s.inboxAdd(ctx, to, inboxSharedAdd, itoa64(p.by)+"|"+p.dir, p.count, map[string]any{"by": p.name, "name": name, "path": p.dir})
}

// ---- handlers ----

type inboxItem struct {
	ID        int64           `json:"id"`
	Kind      string          `json:"kind"`
	Data      json.RawMessage `json:"data"`
	Count     int             `json:"count"`
	CreatedAt string          `json:"createdAt"`
	UpdatedAt string          `json:"updatedAt"`
	Read      bool            `json:"read"`
}

func (s *Server) inboxUnread(ctx context.Context, userID int64) int {
	var n int
	s.DB.R.QueryRowContext(ctx, `SELECT COUNT(*) FROM inbox WHERE user_id=? AND read_at IS NULL`, userID).Scan(&n)
	return n
}

// GET /inbox?limit= : the newest items and the number of unread ones.
func (s *Server) inboxList(w http.ResponseWriter, r *http.Request) error {
	uid := getReq(r).User.ID
	lim := queryInt(r, "limit", 50, 1, inboxKeep)
	rows, err := s.DB.R.QueryContext(r.Context(), `SELECT id,kind,data,count,created_at,updated_at,read_at FROM inbox
		WHERE user_id=? ORDER BY updated_at DESC, id DESC LIMIT ?`, uid, lim)
	if err != nil {
		return err
	}
	defer rows.Close()
	items := []inboxItem{}
	for rows.Next() {
		var it inboxItem
		var data string
		var created, updated int64
		var read sql.NullInt64
		if err := rows.Scan(&it.ID, &it.Kind, &data, &it.Count, &created, &updated, &read); err != nil {
			return err
		}
		it.Data = json.RawMessage(data)
		it.CreatedAt, it.UpdatedAt, it.Read = rfc3339(time.Unix(created, 0)), rfc3339(time.Unix(updated, 0)), read.Valid
		items = append(items, it)
	}
	if err := rows.Err(); err != nil {
		return err
	}
	writeJSON(w, 200, map[string]any{"items": items, "unread": s.inboxUnread(r.Context(), uid)})
	return nil
}

// GET /inbox/unread : only the count (cheap, for polling).
func (s *Server) inboxCount(w http.ResponseWriter, r *http.Request) error {
	writeJSON(w, 200, map[string]any{"unread": s.inboxUnread(r.Context(), getReq(r).User.ID)})
	return nil
}

// POST /inbox/read {"ids":[...]} or {"all":true}
func (s *Server) inboxRead(w http.ResponseWriter, r *http.Request) error {
	var in struct {
		IDs []int64 `json:"ids"`
		All bool    `json:"all"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	if !in.All && len(in.IDs) == 0 {
		return errBad("ids or all is required")
	}
	if len(in.IDs) > 500 {
		return errBad("at most 500 ids")
	}
	uid := getReq(r).User.ID
	now := time.Now().Unix()
	var err error
	if in.All {
		_, err = s.DB.W.ExecContext(r.Context(), `UPDATE inbox SET read_at=? WHERE user_id=? AND read_at IS NULL`, now, uid)
	} else {
		args := []any{now, uid}
		for _, id := range in.IDs {
			args = append(args, id)
		}
		_, err = s.DB.W.ExecContext(r.Context(), `UPDATE inbox SET read_at=? WHERE user_id=? AND read_at IS NULL AND id IN (`+db.Placeholders(len(in.IDs))+`)`, args...)
	}
	if err != nil {
		return err
	}
	w.WriteHeader(204)
	return nil
}

// DELETE /inbox : removes all the user's items.
func (s *Server) inboxClear(w http.ResponseWriter, r *http.Request) error {
	if _, err := s.DB.W.ExecContext(r.Context(), `DELETE FROM inbox WHERE user_id=?`, getReq(r).User.ID); err != nil {
		return err
	}
	w.WriteHeader(204)
	return nil
}
