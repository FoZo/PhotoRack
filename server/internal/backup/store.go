package backup

import (
	"context"
	"database/sql"
	"encoding/json"
	"errors"
	"fmt"
	"net"
	"net/url"
	"path"
	"path/filepath"
	"regexp"
	"strconv"
	"strings"
	"time"
	"unicode/utf8"

	"photorack/internal/auth"
)

// Kinds of destinations.
const (
	KindFolder = "folder" // a directory below Service.FolderRoot
	KindSFTP   = "sftp"
	KindS3     = "s3"
)

// Target says where a task's repository is. Only the fields of its kind are used.
type Target struct {
	Path string `json:"path,omitempty"` // folder: relative to the backup directory; sftp: on the host; s3: prefix

	Host    string `json:"host,omitempty"`
	Port    int    `json:"port,omitempty"`
	User    string `json:"user,omitempty"`
	HostKey string `json:"hostKey,omitempty"` // seen when the task was created

	Endpoint  string `json:"endpoint,omitempty"`
	Bucket    string `json:"bucket,omitempty"`
	Region    string `json:"region,omitempty"`
	AccessKey string `json:"accessKey,omitempty"`
}

// Secrets are stored sealed with the server key and never leave the server.
type Secrets struct {
	Password    string `json:"password,omitempty"` // of the repository; "" = not encrypted
	SSHPassword string `json:"sshPassword,omitempty"`
	SecretKey   string `json:"secretKey,omitempty"`
}

// Task is one configured backup.
type Task struct {
	ID          int64   `json:"id"`
	Name        string  `json:"name"`
	Enabled     bool    `json:"enabled"`
	Kind        string  `json:"kind"`
	Target      Target  `json:"target"`
	Encrypted   bool    `json:"encrypted"`
	Photos      bool    `json:"photos"`
	Vaults      bool    `json:"vaults"`
	At          string  `json:"at"`
	Weekday     int     `json:"weekday"`
	KeepDaily   int     `json:"keepDaily"`
	KeepWeekly  int     `json:"keepWeekly"`
	KeepMonthly int     `json:"keepMonthly"`
	LimitMB     int     `json:"limitMB"` // MiB/s, 0 = none
	Secrets     Secrets `json:"-"`

	createdAt int64
	secretErr error
}

// Run is one execution of a task.
type Run struct {
	ID         int64            `json:"id"`
	TaskID     int64            `json:"taskId"`
	Kind       string           `json:"kind"`
	Scheduled  bool             `json:"scheduled"`
	Status     string           `json:"status"`
	Snapshot   string           `json:"snapshot"`
	Result     map[string]int64 `json:"result"`
	Error      string           `json:"error"`
	StartedAt  time.Time        `json:"startedAt"`
	FinishedAt *time.Time       `json:"finishedAt"`
}

// Kinds and states of runs.
const (
	RunBackup  = "backup"
	RunMerge   = "merge"
	RunReplace = "replace"

	StatusRunning   = "running"
	StatusOK        = "ok"
	StatusWarning   = "warning" // done, but something was left out (Error says what)
	StatusFailed    = "failed"
	StatusCancelled = "cancelled"
)

// InvalidError is a mistake in the settings of a task.
type InvalidError struct{ Field, Msg string }

func (e *InvalidError) Error() string { return e.Field + ": " + e.Msg }

var (
	clockRe  = regexp.MustCompile(`^([01][0-9]|2[0-3]):[0-5][0-9]$`)
	bucketRe = regexp.MustCompile(`^[A-Za-z0-9][A-Za-z0-9._-]{1,62}$`)
	userRe   = regexp.MustCompile(`^[A-Za-z0-9_][A-Za-z0-9._-]{0,63}$`)
)

func hasControl(s string) bool {
	return !utf8.ValidString(s) || strings.IndexFunc(s, func(r rune) bool { return r < 32 || r == 127 }) >= 0
}

// validate cleans t and reports the first mistake.
func (t *Task) validate() error {
	bad := func(f, m string) error { return &InvalidError{f, m} }
	t.Name = strings.TrimSpace(t.Name)
	if t.Name == "" || utf8.RuneCountInString(t.Name) > 100 || hasControl(t.Name) {
		return bad("name", "1 to 100 characters")
	}
	if !clockRe.MatchString(t.At) {
		return bad("at", "must be HH:MM")
	}
	if t.Weekday < -1 || t.Weekday > 6 {
		return bad("weekday", "must be -1 (every day) to 6")
	}
	for _, k := range []int{t.KeepDaily, t.KeepWeekly, t.KeepMonthly} {
		if k < 0 || k > 1000 {
			return bad("keep", "0 to 1000")
		}
	}
	if t.LimitMB < 0 || t.LimitMB > 100000 {
		return bad("limitMB", "must be 0 (no limit) to 100000")
	}
	if t.KeepDaily+t.KeepWeekly+t.KeepMonthly == 0 {
		return bad("keep", "at least one version must be kept")
	}
	g := &t.Target
	g.Path = strings.TrimSpace(g.Path)
	if hasControl(g.Path) || len(g.Path) > 1000 {
		return bad("path", "invalid path")
	}
	switch t.Kind {
	case KindFolder:
		p := path.Clean("/" + g.Path)
		if p == "/" || strings.Contains("/"+g.Path+"/", "/../") {
			return bad("path", "a folder name is required")
		}
		*g = Target{Path: p[1:]}
	case KindSFTP:
		g.Host, g.User = strings.TrimSpace(g.Host), strings.TrimSpace(g.User)
		if g.Port == 0 {
			g.Port = 22
		}
		if g.Host == "" || len(g.Host) > 253 || strings.ContainsAny(g.Host, " /@\\\"'") || hasControl(g.Host) {
			return bad("host", "invalid host")
		}
		if g.Port < 1 || g.Port > 65535 {
			return bad("port", "invalid port")
		}
		if !userRe.MatchString(g.User) {
			return bad("user", "invalid user name")
		}
		if g.Path == "" {
			return bad("path", "a folder is required")
		}
		*g = Target{Path: path.Clean(g.Path), Host: g.Host, Port: g.Port, User: g.User, HostKey: g.HostKey}
	case KindS3:
		g.Endpoint = strings.TrimRight(strings.TrimSpace(g.Endpoint), "/")
		if !strings.Contains(g.Endpoint, "://") {
			g.Endpoint = "https://" + g.Endpoint
		}
		u, err := url.Parse(g.Endpoint)
		if err != nil || (u.Scheme != "https" && u.Scheme != "http") || u.Host == "" || u.User != nil || u.Path != "" || u.RawQuery != "" {
			return bad("endpoint", "must be an address such as https://s3.example.com")
		}
		g.Bucket, g.Region, g.AccessKey = strings.TrimSpace(g.Bucket), strings.TrimSpace(g.Region), strings.TrimSpace(g.AccessKey)
		if !bucketRe.MatchString(g.Bucket) {
			return bad("bucket", "invalid bucket name")
		}
		if g.AccessKey == "" || hasControl(g.AccessKey) || hasControl(g.Region) {
			return bad("accessKey", "required")
		}
		*g = Target{Path: strings.Trim(path.Clean("/"+g.Path), "/"), Endpoint: g.Endpoint, Bucket: g.Bucket, Region: g.Region, AccessKey: g.AccessKey}
	default:
		return bad("kind", "unknown kind of destination")
	}
	for _, v := range []string{t.Secrets.Password, t.Secrets.SSHPassword, t.Secrets.SecretKey} {
		if hasControl(v) || len(v) > 1000 {
			return bad("password", "invalid characters")
		}
	}
	if t.Encrypted && utf8.RuneCountInString(t.Secrets.Password) < 8 {
		return bad("password", "at least 8 characters")
	}
	if !t.Encrypted {
		t.Secrets.Password = ""
	}
	if t.Kind == KindS3 && t.Secrets.SecretKey == "" {
		return bad("secretKey", "required")
	}
	return nil
}

// repo builds the restic repository of t.
func (s *Service) repo(t *Task) (*repo, error) {
	if t.secretErr != nil {
		return nil, t.secretErr
	}
	r := &repo{bin: s.Restic, password: t.Secrets.Password, limit: t.LimitMB, cache: filepath.Join(s.dir(), "cache"), tmp: filepath.Join(s.dir(), "tmp")}
	g := t.Target
	switch t.Kind {
	case KindFolder:
		r.url = filepath.Join(s.FolderRoot, filepath.FromSlash(g.Path))
	case KindSFTP:
		key, _, err := s.sshKey()
		if err != nil {
			return nil, err
		}
		// The address in the URL is for restic's messages only: the pipe connects to envSFTPAddr.
		r.url = "sftp:" + g.User + "@" + strings.Trim(g.Host, "[]") + ":" + g.Path
		if strings.Contains(g.Host, ":") {
			r.url = "sftp:" + g.User + "@host:" + g.Path
		}
		r.opts = []string{"-o", "sftp.command='" + s.Self + "' sftp-pipe"}
		r.env = []string{envSFTPProxy + "=" + s.Proxy, envSFTPAddr + "=" + net.JoinHostPort(strings.Trim(g.Host, "[]"), strconv.Itoa(g.Port)), envSFTPUser + "=" + g.User,
			envSFTPPass + "=" + t.Secrets.SSHPassword, envSFTPKey + "=" + key, envSFTPHostKey + "=" + g.HostKey}
	case KindS3:
		r.url = "s3:" + g.Endpoint + "/" + g.Bucket
		if g.Path != "" {
			r.url += "/" + g.Path
		}
		r.env = []string{"AWS_ACCESS_KEY_ID=" + g.AccessKey, "AWS_SECRET_ACCESS_KEY=" + t.Secrets.SecretKey}
		if s.Proxy != "" {
			r.env = append(r.env, "HTTPS_PROXY="+s.Proxy, "HTTP_PROXY="+s.Proxy)
		}
		if g.Region != "" {
			r.env = append(r.env, "AWS_DEFAULT_REGION="+g.Region)
		}
	}
	return r, nil
}

const taskCols = `id,name,enabled,kind,config,secrets_enc,encrypted,photos,vaults,at,weekday,keep_daily,keep_weekly,keep_monthly,limit_mb,created_at`

func (s *Service) scanTask(row interface{ Scan(...any) error }) (*Task, error) {
	t := &Task{}
	var cfg string
	var sec []byte
	if err := row.Scan(&t.ID, &t.Name, &t.Enabled, &t.Kind, &cfg, &sec, &t.Encrypted, &t.Photos, &t.Vaults, &t.At, &t.Weekday,
		&t.KeepDaily, &t.KeepWeekly, &t.KeepMonthly, &t.LimitMB, &t.createdAt); err != nil {
		return nil, err
	}
	if err := json.Unmarshal([]byte(cfg), &t.Target); err != nil {
		return nil, err
	}
	b, err := auth.Decrypt(s.Key, sec)
	if err == nil {
		err = json.Unmarshal(b, &t.Secrets)
	}
	if err != nil {
		t.secretErr = errors.New("the stored passwords of this task cannot be read (the server key changed); create the task again")
	}
	return t, nil
}

// Tasks lists all tasks.
func (s *Service) Tasks(ctx context.Context) ([]*Task, error) {
	rows, err := s.DB.R.QueryContext(ctx, `SELECT `+taskCols+` FROM backup_tasks ORDER BY id`)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []*Task{}
	for rows.Next() {
		t, err := s.scanTask(rows)
		if err != nil {
			return nil, err
		}
		out = append(out, t)
	}
	return out, rows.Err()
}

// Task returns one task; sql.ErrNoRows when there is none.
func (s *Service) Task(ctx context.Context, id int64) (*Task, error) {
	return s.scanTask(s.DB.R.QueryRowContext(ctx, `SELECT `+taskCols+` FROM backup_tasks WHERE id=?`, id))
}

// MaxTasks bounds the number of tasks.
const MaxTasks = 20

// Create checks that the destination can be used, sets it up when it is new and stores the task.
// existing reports that backups were found there.
func (s *Service) Create(ctx context.Context, t *Task) (existing bool, err error) {
	if s.Restic == "" {
		return false, ErrNoRestic
	}
	if err := t.validate(); err != nil {
		return false, err
	}
	all, err := s.Tasks(ctx)
	if err != nil {
		return false, err
	}
	if len(all) >= MaxTasks {
		return false, &InvalidError{"name", fmt.Sprintf("at most %d tasks", MaxTasks)}
	}
	for _, o := range all {
		a, b := o.Target, t.Target
		a.HostKey, b.HostKey = "", ""
		if o.Kind == t.Kind && a == b {
			return false, &InvalidError{"path", "another task already uses this place"}
		}
	}
	existing, err = s.prepare(ctx, t)
	if err != nil {
		return false, err
	}
	cfg, _ := json.Marshal(t.Target)
	sec, err := s.seal(s.Key, t.Secrets)
	if err != nil {
		return false, err
	}
	t.createdAt = s.now().Unix()
	res, err := s.DB.W.ExecContext(ctx, `INSERT INTO backup_tasks(name,enabled,kind,config,secrets_enc,encrypted,photos,vaults,at,weekday,keep_daily,keep_weekly,keep_monthly,limit_mb,created_at)
		VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)`, t.Name, t.Enabled, t.Kind, string(cfg), sec, t.Encrypted, t.Photos, t.Vaults, t.At, t.Weekday, t.KeepDaily, t.KeepWeekly, t.KeepMonthly, t.LimitMB, t.createdAt)
	if err != nil {
		return false, err
	}
	t.ID, _ = res.LastInsertId()
	return existing, nil
}

func (s *Service) seal(key []byte, sec Secrets) ([]byte, error) {
	b, _ := json.Marshal(sec)
	return auth.Encrypt(key, b)
}

// Update changes everything except the destination and the encryption of a task: those belong to
// the snapshots already made.
func (s *Service) Update(ctx context.Context, id int64, in *Task) (*Task, error) {
	t, err := s.Task(ctx, id)
	if err != nil {
		return nil, err
	}
	serr := t.secretErr
	t.Name, t.Enabled, t.Photos, t.Vaults, t.At, t.Weekday = in.Name, in.Enabled, in.Photos, in.Vaults, in.At, in.Weekday
	t.KeepDaily, t.KeepWeekly, t.KeepMonthly = in.KeepDaily, in.KeepWeekly, in.KeepMonthly
	t.LimitMB = in.LimitMB
	if err := t.validate(); err != nil && serr == nil {
		return nil, err
	}
	_, err = s.DB.W.ExecContext(ctx, `UPDATE backup_tasks SET name=?,enabled=?,photos=?,vaults=?,at=?,weekday=?,keep_daily=?,keep_weekly=?,keep_monthly=?,limit_mb=? WHERE id=?`,
		t.Name, t.Enabled, t.Photos, t.Vaults, t.At, t.Weekday, t.KeepDaily, t.KeepWeekly, t.KeepMonthly, t.LimitMB, id)
	return t, err
}

// Delete forgets a task. Its snapshots stay where they are.
func (s *Service) Delete(ctx context.Context, id int64) error {
	if r := s.Running(); r != nil && r.TaskID == id {
		return ErrBusy
	}
	res, err := s.DB.W.ExecContext(ctx, `DELETE FROM backup_tasks WHERE id=?`, id)
	if err != nil {
		return err
	}
	if n, _ := res.RowsAffected(); n == 0 {
		return sql.ErrNoRows
	}
	return nil
}

// Runs lists the newest runs of a task (0 = all).
func (s *Service) Runs(ctx context.Context, task int64, limit int) ([]Run, error) {
	rows, err := s.DB.R.QueryContext(ctx, `SELECT id,task_id,kind,scheduled,status,snapshot,result,error,started_at,finished_at FROM backup_runs
		WHERE ?=0 OR task_id=? ORDER BY id DESC LIMIT ?`, task, task, limit)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []Run{}
	for rows.Next() {
		var r Run
		var res string
		var st int64
		var fin *int64
		if err := rows.Scan(&r.ID, &r.TaskID, &r.Kind, &r.Scheduled, &r.Status, &r.Snapshot, &res, &r.Error, &st, &fin); err != nil {
			return nil, err
		}
		json.Unmarshal([]byte(res), &r.Result)
		r.StartedAt = time.Unix(st, 0).UTC()
		if fin != nil {
			f := time.Unix(*fin, 0).UTC()
			r.FinishedAt = &f
		}
		out = append(out, r)
	}
	return out, rows.Err()
}

// NextRun is when an enabled task is due after t.
func (t *Task) NextRun(after time.Time) time.Time {
	h, _ := strconv.Atoi(t.At[:2])
	m, _ := strconv.Atoi(t.At[3:])
	for d := 0; ; d++ {
		n := time.Date(after.Year(), after.Month(), after.Day()+d, h, m, 0, 0, after.Location())
		if n.After(after) && (t.Weekday < 0 || int(n.Weekday()) == t.Weekday) {
			return n
		}
	}
}
