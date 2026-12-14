// Package audit writes security-relevant events to the audit table.
package audit

import (
	"context"
	"log/slog"
	"time"

	"photorack/internal/db"
)

// Logger persists audit entries.
type Logger struct {
	db *db.DB
	// OnEvent, if set, is called after every entry; it must not block.
	OnEvent func(userID int64, username, ip, action, target string)
}

// New creates a Logger.
func New(d *db.DB) *Logger { return &Logger{db: d} }

// Log records an event. Details must never contain secrets.
func (l *Logger) Log(userID int64, username, ip, action, target, details string) {
	var uid any
	if userID != 0 {
		uid = userID
	}
	if len(details) > 500 {
		details = details[:500]
	}
	if len(target) > 500 {
		target = target[:500]
	}
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	_, err := l.db.W.ExecContext(ctx, `INSERT INTO audit(time,user_id,username,ip,action,target,details) VALUES(?,?,?,?,?,?,?)`,
		time.Now().Unix(), uid, username, ip, action, target, details)
	if err != nil {
		slog.Warn("audit write failed", "err", err)
	}
	if l.OnEvent != nil {
		l.OnEvent(userID, username, ip, action, target)
	}
}

// Entry is a stored audit row.
type Entry struct {
	ID       int64  `json:"id"`
	Time     string `json:"time"`
	UserID   *int64 `json:"userId"`
	Username string `json:"username"`
	IP       string `json:"ip"`
	Action   string `json:"action"`
	Target   string `json:"target"`
	Details  string `json:"details"`
}

// List returns entries newest first.
func (l *Logger) List(ctx context.Context, userID int64, offset, limit int) ([]Entry, int, error) {
	where := ""
	var args []any
	if userID != 0 {
		where = " WHERE user_id=?"
		args = append(args, userID)
	}
	var total int
	if err := l.db.R.QueryRowContext(ctx, `SELECT COUNT(*) FROM audit`+where, args...).Scan(&total); err != nil {
		return nil, 0, err
	}
	rows, err := l.db.R.QueryContext(ctx, `SELECT id,time,user_id,username,ip,action,target,details FROM audit`+where+` ORDER BY id DESC LIMIT ? OFFSET ?`, append(args, limit, offset)...)
	if err != nil {
		return nil, 0, err
	}
	defer rows.Close()
	out := []Entry{}
	for rows.Next() {
		var e Entry
		var t int64
		if err := rows.Scan(&e.ID, &t, &e.UserID, &e.Username, &e.IP, &e.Action, &e.Target, &e.Details); err != nil {
			return nil, 0, err
		}
		e.Time = time.Unix(t, 0).UTC().Format(time.RFC3339)
		out = append(out, e)
	}
	return out, total, rows.Err()
}
