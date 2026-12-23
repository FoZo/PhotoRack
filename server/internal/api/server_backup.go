package api

import (
	"context"
	"database/sql"
	"errors"
	"net/http"
	"strconv"
	"syscall"
	"time"

	"github.com/go-chi/chi/v5"

	"photorack/internal/backup"
	"photorack/internal/egress"
	"photorack/internal/notify"
)

// Backups of the server itself (Admin > Backups). /admin/backups, with an s, is about phones.

// backupTimeout bounds requests that talk to the destination.
const backupTimeout = 90 * time.Second

func (s *Server) initBackup() {
	b := s.Backup
	if b == nil {
		return
	}
	b.Merged = func() {
		s.invalidateACL()
		s.Hub.NotifyAll([]string{"/", "/shared", "/with-me", "/albums"})
	}
	b.Failed = func(task string) {
		s.notify.Send(notify.Event{Group: notify.GroupBackup, Action: "backup_failed", Target: task})
		s.inboxAdd(context.Background(), s.adminIDs(), inboxBackup, task, 1, map[string]any{"name": task})
	}
	b.Init()
}

func (s *Server) adminIDs() []int64 {
	rows, err := s.DB.R.Query(`SELECT id FROM users WHERE is_admin=1 AND disabled=0`)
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

func (s *Server) backupSvc() (*backup.Service, error) {
	if s.Backup == nil || s.Backup.Restic == "" {
		return nil, &apiError{Status: 503, Code: "unavailable", Msg: "restic is not installed on this server"}
	}
	return s.Backup, nil
}

// backupErr maps errors of the backup package. Anything unknown came from the destination and is
// shown to the administrator as it is.
func backupErr(err error) error {
	var inv *backup.InvalidError
	switch {
	case err == nil:
		return nil
	case errors.As(err, &inv):
		return &apiError{Status: 400, Code: "bad_request", Msg: inv.Error(), Extra: map[string]any{"field": inv.Field}}
	case errors.Is(err, sql.ErrNoRows):
		return errNotFound()
	case errors.Is(err, backup.ErrBusy):
		return &apiError{Status: 409, Code: "backup_busy", Msg: err.Error()}
	case errors.Is(err, backup.ErrWrongPassword):
		return &apiError{Status: 400, Code: "backup_wrong_password", Msg: err.Error()}
	case errors.Is(err, backup.ErrSSHAuth):
		return &apiError{Status: 400, Code: "backup_ssh_auth", Msg: err.Error()}
	case errors.Is(err, egress.ErrNotAllowed):
		return &apiError{Status: 502, Code: "backup_not_allowed", Msg: err.Error()}
	case errors.Is(err, context.DeadlineExceeded):
		return &apiError{Status: 502, Code: "backup_unreachable", Msg: "the destination does not answer"}
	}
	return &apiError{Status: 502, Code: "backup_unreachable", Msg: err.Error()}
}

type backupTaskOut struct {
	*backup.Task
	NextRunAt   *string     `json:"nextRunAt"`
	LastRun     *backup.Run `json:"lastRun"`     // newest run of any kind
	LastSuccess *string     `json:"lastSuccess"` // newest finished backup
}

func (s *Server) backupTaskJSON(ctx context.Context, t *backup.Task) backupTaskOut {
	o := backupTaskOut{Task: t}
	if n := s.Backup.Next(ctx, t); !n.IsZero() {
		v := rfc3339(n)
		o.NextRunAt = &v
	}
	if rs, err := s.Backup.Runs(ctx, t.ID, 1); err == nil && len(rs) > 0 {
		o.LastRun = &rs[0]
	}
	var at sql.NullInt64
	s.DB.R.QueryRowContext(ctx, `SELECT MAX(started_at) FROM backup_runs WHERE task_id=? AND kind='backup' AND status IN ('ok','warning')`, t.ID).Scan(&at)
	if at.Valid {
		v := rfc3339(time.Unix(at.Int64, 0))
		o.LastSuccess = &v
	}
	return o
}

func (s *Server) backupStatus(w http.ResponseWriter, r *http.Request) error {
	now := time.Now()
	zone, _ := now.Zone()
	out := map[string]any{"available": s.Backup != nil && s.Backup.Restic != "", "tasks": []any{}, "running": nil, "restarting": false, "runs": []any{},
		"serverTime": now.Format("15:04"), "timeZone": zone}
	if s.Backup == nil {
		writeJSON(w, 200, out)
		return nil
	}
	tasks, err := s.Backup.Tasks(r.Context())
	if err != nil {
		return err
	}
	list := make([]backupTaskOut, 0, len(tasks))
	for _, t := range tasks {
		list = append(list, s.backupTaskJSON(r.Context(), t))
	}
	runs, err := s.Backup.Runs(r.Context(), 0, 20)
	if err != nil {
		return err
	}
	folder := map[string]any{"path": s.Backup.FolderRoot, "ready": true, "error": nil, "freeBytes": 0, "totalBytes": 0}
	if err := s.Backup.CheckFolderRoot(); err != nil {
		folder["ready"], folder["error"] = false, err.Error()
	} else {
		var st syscall.Statfs_t
		if syscall.Statfs(s.Backup.FolderRoot, &st) == nil {
			folder["freeBytes"], folder["totalBytes"] = st.Bavail*uint64(st.Bsize), st.Blocks*uint64(st.Bsize)
		}
	}
	out["tasks"], out["runs"], out["running"], out["folder"] = list, runs, s.Backup.Running(), folder
	if k, err := s.Backup.PublicKey(); err == nil {
		out["sshKey"] = k
	}
	out["proxied"], out["restarting"] = s.Backup.Proxy != "", s.Backup.Restarting()
	writeJSON(w, 200, out)
	return nil
}

type backupTaskIn struct {
	backup.Task
	Password    string `json:"password"`
	SSHPassword string `json:"sshPassword"`
	SecretKey   string `json:"secretKey"`
}

func (s *Server) backupTaskCreate(w http.ResponseWriter, r *http.Request) error {
	b, err := s.backupSvc()
	if err != nil {
		return err
	}
	var in backupTaskIn
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	t := in.Task
	t.ID, t.Target.HostKey = 0, ""
	t.Secrets = backup.Secrets{Password: in.Password, SSHPassword: in.SSHPassword, SecretKey: in.SecretKey}
	ctx, cancel := context.WithTimeout(r.Context(), backupTimeout)
	defer cancel()
	existing, err := b.Create(ctx, &t)
	if err != nil {
		return backupErr(err)
	}
	s.auditBackup(r, "admin_backup_create", t.Name, t.Kind)
	writeJSON(w, 200, map[string]any{"task": s.backupTaskJSON(r.Context(), &t), "existing": existing})
	return nil
}

func (s *Server) auditBackup(r *http.Request, action, target, details string) {
	rq := getReq(r)
	s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, action, target, details)
}

func backupID(r *http.Request) (int64, error) {
	id, err := strconv.ParseInt(chi.URLParam(r, "id"), 10, 64)
	if err != nil {
		return 0, errNotFound()
	}
	return id, nil
}

func (s *Server) backupTaskUpdate(w http.ResponseWriter, r *http.Request) error {
	b, err := s.backupSvc()
	if err != nil {
		return err
	}
	id, err := backupID(r)
	if err != nil {
		return err
	}
	var in backupTaskIn
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	t, err := b.Update(r.Context(), id, &in.Task)
	if err != nil {
		return backupErr(err)
	}
	s.auditBackup(r, "admin_backup_update", t.Name, "")
	writeJSON(w, 200, s.backupTaskJSON(r.Context(), t))
	return nil
}

func (s *Server) backupTaskDelete(w http.ResponseWriter, r *http.Request) error {
	b, err := s.backupSvc()
	if err != nil {
		return err
	}
	id, err := backupID(r)
	if err != nil {
		return err
	}
	t, err := b.Task(r.Context(), id)
	if err != nil {
		return backupErr(err)
	}
	if err := b.Delete(r.Context(), id); err != nil {
		return backupErr(err)
	}
	s.auditBackup(r, "admin_backup_delete", t.Name, "")
	w.WriteHeader(204)
	return nil
}

func (s *Server) backupTaskRun(w http.ResponseWriter, r *http.Request) error {
	b, err := s.backupSvc()
	if err != nil {
		return err
	}
	id, err := backupID(r)
	if err != nil {
		return err
	}
	run, err := b.StartBackup(r.Context(), id, false)
	if err != nil {
		return backupErr(err)
	}
	writeJSON(w, 202, run)
	return nil
}

func (s *Server) backupCancel(w http.ResponseWriter, r *http.Request) error {
	b, err := s.backupSvc()
	if err != nil {
		return err
	}
	if !b.Cancel() {
		return errConflict("nothing is running that can be stopped")
	}
	w.WriteHeader(204)
	return nil
}

func (s *Server) backupSnapshots(w http.ResponseWriter, r *http.Request) error {
	b, err := s.backupSvc()
	if err != nil {
		return err
	}
	id, err := backupID(r)
	if err != nil {
		return err
	}
	ctx, cancel := context.WithTimeout(r.Context(), backupTimeout)
	defer cancel()
	list, err := b.Snapshots(ctx, id)
	if err != nil {
		return backupErr(err)
	}
	writeJSON(w, 200, map[string]any{"snapshots": list})
	return nil
}

func (s *Server) backupRestore(w http.ResponseWriter, r *http.Request) error {
	b, err := s.backupSvc()
	if err != nil {
		return err
	}
	id, err := backupID(r)
	if err != nil {
		return err
	}
	var in struct {
		Snapshot, Mode                           string
		Files, Albums, Favorites, People, Shares bool
		Password                                 string // of the administrator
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	if in.Mode != "merge" && in.Mode != "replace" {
		return errBad("mode must be merge or replace")
	}
	if in.Snapshot == "" {
		return errBad("snapshot is required")
	}
	rq := getReq(r)
	// Both can bring old access back (a replaced database holds old passwords and administrators).
	if err := s.checkPassword(r, rq.User, in.Password); err != nil {
		return err
	}
	t, err := b.Task(r.Context(), id)
	if err != nil {
		return backupErr(err)
	}
	run, err := b.Restore(r.Context(), id, backup.RestoreOptions{Snapshot: in.Snapshot, Replace: in.Mode == "replace", Files: in.Files,
		Albums: in.Albums, Favorites: in.Favorites, People: in.People, Shares: in.Shares, UserID: rq.User.ID})
	if err != nil {
		return backupErr(err)
	}
	s.auditBackup(r, "admin_backup_restore", t.Name, in.Mode+" "+in.Snapshot[:min(8, len(in.Snapshot))])
	writeJSON(w, 202, run)
	return nil
}
