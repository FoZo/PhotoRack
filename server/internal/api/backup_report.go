package api

import (
	"encoding/json"
	"net/http"
	"os"
	"strings"
	"time"
	"unicode/utf8"
)

type backupError struct {
	Name  string `json:"name"`
	Error string `json:"error"`
}

type backupReportIn struct {
	Device     string        `json:"device"`
	Folder     string        `json:"folder"`
	AppVersion string        `json:"appVersion"`
	Status     string        `json:"status"`
	Message    string        `json:"message"`
	OnDevice   int           `json:"onDevice"`
	BackedUp   int           `json:"backedUp"`
	Uploaded   int           `json:"uploaded"`
	Already    int           `json:"already"`
	Placed     int           `json:"placed"`
	Failed     int           `json:"failed"`
	Errors     []backupError `json:"errors"`
	StartedAt  string        `json:"startedAt"`
	FinishedAt string        `json:"finishedAt"`
}

func clip(s string, n int) string {
	s = strings.TrimSpace(s)
	for utf8.RuneCountInString(s) > n {
		_, sz := utf8.DecodeLastRuneInString(s)
		s = s[:len(s)-sz]
	}
	return s
}

func unixOrNil(s string) any {
	if t, err := time.Parse(time.RFC3339, s); err == nil {
		return t.Unix()
	}
	return nil
}

// backupReport stores the summary of a backup run sent by the app.
func (s *Server) backupReport(w http.ResponseWriter, r *http.Request) error {
	var in backupReportIn
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	in.Device = clip(in.Device, 80)
	if in.Device == "" {
		return errBad("device required")
	}
	switch in.Status {
	case "finished", "failed", "cancelled":
	default:
		return errBad("status must be finished, failed or cancelled")
	}
	for _, n := range []int{in.OnDevice, in.BackedUp, in.Uploaded, in.Already, in.Placed, in.Failed} {
		if n < 0 || n > 10_000_000 {
			return errBad("invalid count")
		}
	}
	if len(in.Errors) > 20 {
		in.Errors = in.Errors[:20]
	}
	for i := range in.Errors {
		in.Errors[i].Name = clip(in.Errors[i].Name, 200)
		in.Errors[i].Error = clip(in.Errors[i].Error, 300)
	}
	if in.Errors == nil {
		in.Errors = []backupError{}
	}
	errs, _ := json.Marshal(in.Errors)
	rq := getReq(r)
	_, err := s.DB.W.ExecContext(r.Context(), `INSERT INTO backup_devices(user_id,device,folder,app_version,status,message,on_device,backed_up,uploaded,already,placed,failed,errors,started_at,finished_at,updated_at)
		VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)
		ON CONFLICT(user_id,device) DO UPDATE SET folder=excluded.folder, app_version=excluded.app_version, status=excluded.status, message=excluded.message,
		on_device=excluded.on_device, backed_up=excluded.backed_up, uploaded=excluded.uploaded, already=excluded.already, placed=excluded.placed,
		failed=excluded.failed, errors=excluded.errors, started_at=excluded.started_at, finished_at=excluded.finished_at, updated_at=excluded.updated_at`,
		rq.User.ID, in.Device, clip(in.Folder, 300), clip(in.AppVersion, 40), in.Status, clip(in.Message, 300), in.OnDevice, in.BackedUp,
		in.Uploaded, in.Already, in.Placed, in.Failed, string(errs), unixOrNil(in.StartedAt), unixOrNil(in.FinishedAt), time.Now().Unix())
	if err != nil {
		return err
	}
	w.WriteHeader(204)
	return nil
}

// adminBackups lists the last backup run of every phone of every user.
func (s *Server) adminBackups(w http.ResponseWriter, r *http.Request) error {
	rows, err := s.DB.R.QueryContext(r.Context(), `SELECT b.user_id, u.username, u.display_name, b.device, b.folder, b.app_version, b.status, b.message,
		b.on_device, b.backed_up, b.uploaded, b.already, b.placed, b.failed, b.errors, b.started_at, b.finished_at, b.updated_at
		FROM backup_devices b JOIN users u ON u.id=b.user_id ORDER BY b.updated_at DESC`)
	if err != nil {
		return err
	}
	defer rows.Close()
	out := []map[string]any{}
	for rows.Next() {
		var uid, onDev, backed, up, already, placed, failed, updated int64
		var user, name, dev, folder, ver, status, msg, errs string
		var started, finished *int64
		if err := rows.Scan(&uid, &user, &name, &dev, &folder, &ver, &status, &msg, &onDev, &backed, &up, &already, &placed, &failed, &errs, &started, &finished, &updated); err != nil {
			return err
		}
		var el []backupError
		if json.Unmarshal([]byte(errs), &el) != nil || el == nil {
			el = []backupError{}
		}
		ts := func(p *int64) any {
			if p == nil {
				return nil
			}
			return rfc3339(time.Unix(*p, 0))
		}
		out = append(out, map[string]any{
			"userId": uid, "username": user, "displayName": name, "device": dev, "folder": folder, "appVersion": ver,
			"status": status, "message": msg, "onDevice": onDev, "backedUp": backed, "uploaded": up, "already": already,
			"placed": placed, "failed": failed, "errors": el, "startedAt": ts(started), "finishedAt": ts(finished),
			"updatedAt": rfc3339(time.Unix(updated, 0)),
		})
	}
	writeJSON(w, 200, map[string]any{"devices": out})
	return rows.Err()
}

// ensureBackupFolder creates the backup folder (relative to the caller's personal space, with
// its parents) when it does not exist yet, so a folder typed in Settings is there at once.
// A folder inside a vault is refused: backups must never be encrypted by accident.
func (s *Server) ensureBackupFolder(r *http.Request, folder string) error {
	rq := getReq(r)
	a, err := s.access(r)
	if err != nil {
		return err
	}
	root := a.PersonalRoot()
	rel := root
	created := ""
	for _, seg := range strings.Split(folder, "/") {
		rel += "/" + seg
		if s.vaults.byPath(rel) != nil || s.vaults.containing(rel) != nil {
			return &apiError{Status: 400, Code: "vault_backup", Msg: "the backup folder cannot be a vault or inside one"}
		}
		abs, err := s.Res.Abs(rel, root)
		if err != nil {
			return err
		}
		if fi, err := os.Stat(abs); err == nil {
			if !fi.IsDir() {
				return errConflict("a file with this name exists")
			}
			continue
		}
		if err := os.Mkdir(abs, 0o755); err != nil && !os.IsExist(err) {
			return err
		}
		if created == "" {
			created = rel
		}
	}
	if created != "" {
		s.Scan.WatchTree(created)
		s.Hub.Publish([]string{parentRel(created)})
		s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "mkdir", created, "")
	}
	return nil
}
