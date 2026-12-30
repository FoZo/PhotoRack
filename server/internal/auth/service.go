package auth

import (
	"bytes"
	"context"
	"crypto/rand"
	"database/sql"
	"encoding/base64"
	"encoding/json"
	"errors"
	"image/png"
	"regexp"
	"strings"
	"sync"
	"time"

	"github.com/pquerna/otp"
	"github.com/pquerna/otp/hotp"
	"github.com/pquerna/otp/totp"

	"photorack/internal/db"
)

// Errors.
var (
	ErrNotFound      = errors.New("not found")
	ErrInvalidCreds  = errors.New("invalid credentials")
	ErrUsernameTaken = errors.New("username already exists")
	ErrBadUsername   = errors.New("invalid username")
	ErrTOTPState     = errors.New("totp state does not allow this")

	ErrLastAdmin      = errors.New("cannot remove the last administrator")
	ErrLastFullAccess = errors.New("cannot remove the last full-access account")
)

var usernameRe = regexp.MustCompile(`^[a-z0-9][a-z0-9._-]{1,31}$`)

// ValidUsername validates a username.
func ValidUsername(u string) bool {
	if !usernameRe.MatchString(u) || strings.HasSuffix(u, ".") {
		return false
	}
	return true
}

// Settings are the per-user preferences.
type Settings struct {
	VisibleExtensions []string `json:"visibleExtensions"`
	HideRawDuplicates bool     `json:"hideRawDuplicates"` // kept for older apps: RawPairs == RawPairsJPEG
	RawPairs          string   `json:"rawPairs"`          // which file of a RAW+JPEG pair to show
	Language          string   `json:"language"`
	BackupFolder      string   `json:"backupFolder"`
	DefaultView       string   `json:"defaultView"`
	Theme             Theme    `json:"theme"`
}

// Theme is the look the user chose, the same in every browser and in the app. Empty values are the
// defaults. Colors are #rrggbb in lower case. Light or dark is a choice of each device, not kept here.
type Theme struct {
	Name    string `json:"name"`
	Accent  string `json:"accent"`  // own color instead of the one of the theme
	BgLight string `json:"bgLight"` // own page background in light mode
	BgDark  string `json:"bgDark"`  // and in dark mode
}

// RAW+JPEG pairs (same name in the same folder): which file is shown.
const (
	RawPairsJPEG = "jpeg" // the JPEG (or HEIC, ...); the RAW is a download of it
	RawPairsRAW  = "raw"  // the RAW
	RawPairsBoth = "both" // both files
)

// ValidRawPairs reports whether v is one of the RawPairs values.
func ValidRawPairs(v string) bool { return v == RawPairsJPEG || v == RawPairsRAW || v == RawPairsBoth }

// SetRawPairs sets RawPairs and the older HideRawDuplicates that follows it.
func (s *Settings) SetRawPairs(v string) {
	s.RawPairs = v
	s.HideRawDuplicates = v == RawPairsJPEG
}

// DecodeSettings reads stored settings; missing values get the defaults. Settings stored before
// RawPairs existed keep what HideRawDuplicates said.
func DecodeSettings(raw string) Settings {
	st := DefaultSettings()
	st.RawPairs = ""
	json.Unmarshal([]byte(raw), &st)
	if !ValidRawPairs(st.RawPairs) {
		st.RawPairs = map[bool]string{true: RawPairsJPEG, false: RawPairsBoth}[st.HideRawDuplicates]
	}
	st.SetRawPairs(st.RawPairs)
	return st
}

// DefaultSettings returns the settings of a new user.
func DefaultSettings() Settings {
	// Language stays empty until the first sign-in: the client then stores the language it shows,
	// which follows the browser or phone.
	return Settings{VisibleExtensions: nil, HideRawDuplicates: true, RawPairs: RawPairsJPEG, Language: "", BackupFolder: "MobileBackup", DefaultView: "timeline"}
}

// User is an account.
type User struct {
	ID           int64
	Username     string
	DisplayName  string
	PasswordHash string
	IsAdmin      bool
	Disabled     bool
	TOTPEnabled  bool
	HasPasskey   bool // at least one passkey is registered
	// ByPasskey: the session was made with a passkey. For a user that was not loaded through a
	// session it is HasPasskey: what the account can reach when its owner signs in that way.
	ByPasskey    bool
	MFAEmail     string // two-step verification by e-mail: the codes' address; "" = not used
	FullAccess   bool   // flag set by an administrator; see FullAccessActive
	QuotaBytes   *int64
	Settings     Settings
	AllowedIPs   []string // addresses the account may be used from; empty = everywhere
	CreatedAt    time.Time
	totpLastStep int64
	totpSecret   []byte
}

// FullAccessActive reports whether the full-access flag is actually effective: the
// account must be enabled and have the authenticator app turned on, or be signed in with a
// passkey. A password alone or with e-mail codes does not count.
func (u *User) FullAccessActive() bool {
	return u.FullAccess && (u.TOTPEnabled || u.ByPasskey) && !u.Disabled
}

// HasMFA reports whether the account has two-step verification, by app or by e-mail.
func (u *User) HasMFA() bool { return u.TOTPEnabled || u.MFAEmail != "" }

// Service holds auth state.
type Service struct {
	DB         *db.DB
	Key        []byte
	Issuer     string
	mu         sync.Mutex
	mfa        map[string]*mfaEntry
	mailCodes  map[int64]*mailCode
	Require2FA bool
	// OnRevoke, if set, is called with the ids of sessions that were just revoked.
	OnRevoke func(ids ...string)
}

type mfaEntry struct {
	userID   int64
	client   string
	device   string
	expires  time.Time
	attempts int
}

// NewService creates the service.
func NewService(d *db.DB, key []byte, issuer string, require2FA bool) *Service {
	return &Service{DB: d, Key: key, Issuer: issuer, Require2FA: require2FA, mfa: map[string]*mfaEntry{}, mailCodes: map[int64]*mailCode{}}
}

const userCols = `id,username,display_name,password_hash,is_admin,disabled,totp_enabled,full_access,quota_bytes,settings,created_at,totp_last_step,totp_secret_enc,allowed_ips,mfa_email,EXISTS(SELECT 1 FROM passkeys WHERE passkeys.user_id=users.id)`

type rowScanner interface{ Scan(dest ...any) error }

func scanUser(r rowScanner) (*User, error) {
	var u User
	var admin, dis, tot, fa int
	var settings, ips string
	var created int64
	var enc []byte
	if err := r.Scan(&u.ID, &u.Username, &u.DisplayName, &u.PasswordHash, &admin, &dis, &tot, &fa, &u.QuotaBytes, &settings, &created, &u.totpLastStep, &enc, &ips, &u.MFAEmail, &u.HasPasskey); err != nil {
		if err == sql.ErrNoRows {
			return nil, ErrNotFound
		}
		return nil, err
	}
	u.IsAdmin, u.Disabled, u.TOTPEnabled, u.FullAccess = admin != 0, dis != 0, tot != 0, fa != 0
	u.ByPasskey = u.HasPasskey
	u.CreatedAt = time.Unix(created, 0).UTC()
	u.Settings = DecodeSettings(settings)
	u.totpSecret = enc
	if ips != "" {
		u.AllowedIPs = strings.Split(ips, ",")
	}
	return &u, nil
}

// GetUser loads a user by id.
func (s *Service) GetUser(ctx context.Context, id int64) (*User, error) {
	return scanUser(s.DB.R.QueryRowContext(ctx, `SELECT `+userCols+` FROM users WHERE id=?`, id))
}

// GetUserByName loads a user by username.
func (s *Service) GetUserByName(ctx context.Context, name string) (*User, error) {
	return scanUser(s.DB.R.QueryRowContext(ctx, `SELECT `+userCols+` FROM users WHERE username=?`, name))
}

// ListUsers returns all users.
func (s *Service) ListUsers(ctx context.Context) ([]*User, error) {
	rows, err := s.DB.R.QueryContext(ctx, `SELECT `+userCols+` FROM users ORDER BY username`)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	var out []*User
	for rows.Next() {
		u, err := scanUser(rows)
		if err != nil {
			return nil, err
		}
		out = append(out, u)
	}
	return out, rows.Err()
}

// CountUsers returns the number of users.
func (s *Service) CountUsers(ctx context.Context) (int, error) {
	var n int
	err := s.DB.R.QueryRowContext(ctx, `SELECT COUNT(*) FROM users`).Scan(&n)
	return n, err
}

// LookupUsers finds enabled users by username/display name substring.
func (s *Service) LookupUsers(ctx context.Context, q string, exclude int64) ([]*User, error) {
	like := "%" + strings.NewReplacer("%", "", "_", "").Replace(strings.ToLower(q)) + "%"
	rows, err := s.DB.R.QueryContext(ctx, `SELECT `+userCols+` FROM users WHERE disabled=0 AND id<>? AND (lower(username) LIKE ? OR lower(display_name) LIKE ?) ORDER BY username LIMIT 20`, exclude, like, like)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	var out []*User
	for rows.Next() {
		u, err := scanUser(rows)
		if err != nil {
			return nil, err
		}
		out = append(out, u)
	}
	return out, rows.Err()
}

// CreateUser inserts a new user.
func (s *Service) CreateUser(ctx context.Context, username, password, displayName string, isAdmin bool, quota *int64) (*User, error) {
	if !ValidUsername(username) {
		return nil, ErrBadUsername
	}
	if err := ValidatePassword(password); err != nil {
		return nil, err
	}
	hash, err := HashPassword(password)
	if err != nil {
		return nil, err
	}
	if displayName == "" {
		displayName = username
	}
	set, _ := json.Marshal(DefaultSettings())
	var id int64
	err = s.DB.Tx(ctx, func(tx *sql.Tx) error {
		res, err := tx.ExecContext(ctx, `INSERT INTO users(username,display_name,password_hash,is_admin,quota_bytes,settings,created_at) VALUES(?,?,?,?,?,?,?)`,
			username, displayName, hash, b2i(isAdmin), quota, string(set), time.Now().Unix())
		if err != nil {
			if strings.Contains(err.Error(), "UNIQUE") {
				return ErrUsernameTaken
			}
			return err
		}
		id, _ = res.LastInsertId()
		return nil
	})
	if err != nil {
		return nil, err
	}
	return s.GetUser(ctx, id)
}

func b2i(b bool) int {
	if b {
		return 1
	}
	return 0
}

// SaveSettings persists user settings.
func (s *Service) SaveSettings(ctx context.Context, id int64, st Settings) error {
	b, _ := json.Marshal(st)
	_, err := s.DB.W.ExecContext(ctx, `UPDATE users SET settings=? WHERE id=?`, string(b), id)
	return err
}

// SetPassword changes the password hash.
func (s *Service) SetPassword(ctx context.Context, id int64, pw string) error {
	if err := ValidatePassword(pw); err != nil {
		return err
	}
	h, err := HashPassword(pw)
	if err != nil {
		return err
	}
	_, err = s.DB.W.ExecContext(ctx, `UPDATE users SET password_hash=? WHERE id=?`, h, id)
	return err
}

// UserPatch holds optional admin changes.
type UserPatch struct {
	DisplayName *string
	IsAdmin     *bool
	Disabled    *bool
	FullAccess  *bool
	QuotaSet    bool
	Quota       *int64
}

// checkLastTx verifies, inside the writer transaction, that removing the effective
// administrator / full-access role of user id (by demotion, flag removal, disabling or
// deletion) does not remove the last holder.
func checkLastTx(ctx context.Context, tx *sql.Tx, id int64, newAdmin, newFull, newDisabled *bool, deleting bool) error {
	var admin, full, dis int
	if err := tx.QueryRowContext(ctx, `SELECT is_admin, full_access, disabled FROM users WHERE id=?`, id).Scan(&admin, &full, &dis); err != nil {
		return ErrNotFound
	}
	after := func(cur int, n *bool) bool {
		if deleting {
			return false
		}
		if n != nil {
			return *n
		}
		return cur != 0
	}
	disabledAfter := dis != 0
	if newDisabled != nil {
		disabledAfter = *newDisabled
	}
	if deleting {
		disabledAfter = true
	}
	check := func(col string, cur int, n *bool, err error) error {
		if cur == 0 || dis != 0 { // not an effective holder now
			return nil
		}
		if after(cur, n) && !disabledAfter {
			return nil
		}
		var cnt int
		if e := tx.QueryRowContext(ctx, `SELECT COUNT(*) FROM users WHERE `+col+`=1 AND disabled=0`).Scan(&cnt); e != nil {
			return e
		}
		if cnt <= 1 {
			return err
		}
		return nil
	}
	if err := check("is_admin", admin, newAdmin, ErrLastAdmin); err != nil {
		return err
	}
	return check("full_access", full, newFull, ErrLastFullAccess)
}

// DeleteUserGuarded deletes a user unless that would remove the last administrator or the
// last full-access account; the check and the delete run in one transaction.
func (s *Service) DeleteUserGuarded(ctx context.Context, id int64) error {
	return s.DB.Tx(ctx, func(tx *sql.Tx) error {
		if err := checkLastTx(ctx, tx, id, nil, nil, nil, true); err != nil {
			return err
		}
		_, err := tx.ExecContext(ctx, `DELETE FROM users WHERE id=?`, id)
		return err
	})
}

// PatchUser applies admin changes. The last-administrator and last-full-access guards are
// evaluated inside the same transaction as the update.
func (s *Service) PatchUser(ctx context.Context, id int64, p UserPatch) error {
	return s.DB.Tx(ctx, func(tx *sql.Tx) error {
		if err := checkLastTx(ctx, tx, id, p.IsAdmin, p.FullAccess, p.Disabled, false); err != nil {
			return err
		}
		if p.FullAccess != nil {
			if _, err := tx.ExecContext(ctx, `UPDATE users SET full_access=? WHERE id=?`, b2i(*p.FullAccess), id); err != nil {
				return err
			}
		}
		if p.DisplayName != nil {
			if _, err := tx.ExecContext(ctx, `UPDATE users SET display_name=? WHERE id=?`, *p.DisplayName, id); err != nil {
				return err
			}
		}
		if p.IsAdmin != nil {
			if _, err := tx.ExecContext(ctx, `UPDATE users SET is_admin=? WHERE id=?`, b2i(*p.IsAdmin), id); err != nil {
				return err
			}
		}
		if p.Disabled != nil {
			if _, err := tx.ExecContext(ctx, `UPDATE users SET disabled=? WHERE id=?`, b2i(*p.Disabled), id); err != nil {
				return err
			}
		}
		if p.QuotaSet {
			if _, err := tx.ExecContext(ctx, `UPDATE users SET quota_bytes=? WHERE id=?`, p.Quota, id); err != nil {
				return err
			}
		}
		return nil
	})
}

// SetFullAccess sets or clears the full-access flag of a user.
func (s *Service) SetFullAccess(ctx context.Context, id int64, on bool) error {
	_, err := s.DB.W.ExecContext(ctx, `UPDATE users SET full_access=? WHERE id=?`, b2i(on), id)
	return err
}

// CountFullAccess returns the number of enabled accounts that have the full-access flag.
func (s *Service) CountFullAccess(ctx context.Context) (int, error) {
	var n int
	err := s.DB.R.QueryRowContext(ctx, `SELECT COUNT(*) FROM users WHERE full_access=1 AND disabled=0`).Scan(&n)
	return n, err
}

// FullAccessUsers lists accounts that have the full-access flag (enabled ones only).
func (s *Service) FullAccessUsers(ctx context.Context) ([]*User, error) {
	rows, err := s.DB.R.QueryContext(ctx, `SELECT `+userCols+` FROM users WHERE full_access=1 AND disabled=0 ORDER BY id`)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	var out []*User
	for rows.Next() {
		u, err := scanUser(rows)
		if err != nil {
			return nil, err
		}
		out = append(out, u)
	}
	return out, rows.Err()
}

// CountAdmins returns the number of enabled admins.
func (s *Service) CountAdmins(ctx context.Context) (int, error) {
	var n int
	err := s.DB.R.QueryRowContext(ctx, `SELECT COUNT(*) FROM users WHERE is_admin=1 AND disabled=0`).Scan(&n)
	return n, err
}

// DeleteUser removes a user row (cascades to sessions, shares, favorites).
func (s *Service) DeleteUser(ctx context.Context, id int64) error {
	_, err := s.DB.W.ExecContext(ctx, `DELETE FROM users WHERE id=?`, id)
	return err
}

// Authenticate verifies username and password. It always spends hashing time.
func (s *Service) Authenticate(ctx context.Context, username, password string) (*User, error) {
	u, err := s.GetUserByName(ctx, strings.ToLower(username))
	if err != nil {
		DummyVerify(password)
		return nil, ErrInvalidCreds
	}
	if !VerifyPassword(password, u.PasswordHash) || u.Disabled {
		return nil, ErrInvalidCreds
	}
	return u, nil
}

// ---- sessions ----

// Session is a login session.
type Session struct {
	ID         string
	UserID     int64
	Client     string
	DeviceName string
	IP         string
	UserAgent  string
	CreatedAt  time.Time
	LastSeenAt time.Time
	// By is the administrator who signed in as the user of this session; nil = the user.
	By *User
}

// SessionOptions says how a session was made.
type SessionOptions struct {
	Passkey bool
	Parent  string // the administrator's own session, for signing in as another user
}

const (
	actingAbsolute = 8 * time.Hour
	webIdle        = 14 * 24 * time.Hour
	mobileIdle     = 180 * 24 * time.Hour
	webAbsolute    = 90 * 24 * time.Hour
	mobileAbsMax   = 400 * 24 * time.Hour
)

// CreateSession creates a session and returns the raw token (shown only once).
func (s *Service) CreateSession(ctx context.Context, userID int64, client, device, ip, ua string, opts ...SessionOptions) (token string, sess *Session, err error) {
	token = RandomToken(32)
	id := RandomHex(8)
	now := time.Now()
	abs := webAbsolute
	if client == "mobile" {
		abs = mobileAbsMax
	}
	var o SessionOptions
	if len(opts) > 0 {
		o = opts[0]
	}
	if o.Parent != "" {
		abs = actingAbsolute
	}
	if len(device) > 100 {
		device = device[:100]
	}
	if len(ua) > 300 {
		ua = ua[:300]
	}
	_, err = s.DB.W.ExecContext(ctx, `INSERT INTO sessions(id,user_id,token_hash,client,device_name,ip,user_agent,created_at,last_seen_at,expires_at,passkey,parent_id) VALUES(?,?,?,?,?,?,?,?,?,?,?,NULLIF(?,''))`,
		id, userID, HashToken(token), client, device, ip, ua, now.Unix(), now.Unix(), now.Add(abs).Unix(), b2i(o.Passkey), o.Parent)
	if err != nil {
		return "", nil, err
	}
	return token, &Session{ID: id, UserID: userID, Client: client, DeviceName: device, IP: ip, UserAgent: ua, CreatedAt: now, LastSeenAt: now}, nil
}

// Lookup resolves a session token to the session and user.
func (s *Service) Lookup(ctx context.Context, token string) (*Session, *User, error) {
	if len(token) < 20 || len(token) > 100 {
		return nil, nil, ErrNotFound
	}
	var sess Session
	var created, seen, exp int64
	var passkey bool
	var parent string
	err := s.DB.R.QueryRowContext(ctx, `SELECT id,user_id,client,device_name,ip,user_agent,created_at,last_seen_at,expires_at,passkey,COALESCE(parent_id,'') FROM sessions WHERE token_hash=?`, HashToken(token)).
		Scan(&sess.ID, &sess.UserID, &sess.Client, &sess.DeviceName, &sess.IP, &sess.UserAgent, &created, &seen, &exp, &passkey, &parent)
	if err != nil {
		return nil, nil, ErrNotFound
	}
	now := time.Now()
	idle := webIdle
	if sess.Client == "mobile" {
		idle = mobileIdle
	}
	if now.Unix() > exp || now.Sub(time.Unix(seen, 0)) > idle {
		s.DB.W.ExecContext(ctx, `DELETE FROM sessions WHERE id=?`, sess.ID)
		return nil, nil, ErrNotFound
	}
	u, err := s.GetUser(ctx, sess.UserID)
	if err != nil || u.Disabled {
		return nil, nil, ErrNotFound
	}
	u.ByPasskey = passkey
	if parent != "" {
		if sess.By, err = s.actingFor(ctx, parent, u); err != nil {
			s.DB.W.ExecContext(ctx, `DELETE FROM sessions WHERE id=?`, sess.ID)
			return nil, nil, ErrNotFound
		}
	}
	sess.CreatedAt, sess.LastSeenAt = time.Unix(created, 0).UTC(), time.Unix(seen, 0).UTC()
	if now.Unix()-seen > 60 {
		s.DB.W.ExecContext(ctx, `UPDATE sessions SET last_seen_at=? WHERE id=?`, now.Unix(), sess.ID)
		sess.LastSeenAt = now.UTC()
	}
	return &sess, u, nil
}

// CanActAs reports whether by may sign in as u: an administrator with effective full access, for
// an enabled account that has neither of these roles itself.
func CanActAs(by, u *User) bool {
	return by.IsAdmin && by.FullAccessActive() && u.ID != by.ID && !u.IsAdmin && !u.FullAccess && !u.Disabled
}

// actingFor returns the administrator behind a session made for u from the session parent, as
// long as both still allow it.
func (s *Service) actingFor(ctx context.Context, parent string, u *User) (*User, error) {
	var id int64
	var passkey bool
	if err := s.DB.R.QueryRowContext(ctx, `SELECT user_id, passkey FROM sessions WHERE id=? AND expires_at > ?`, parent, time.Now().Unix()).Scan(&id, &passkey); err != nil {
		return nil, err
	}
	by, err := s.GetUser(ctx, id)
	if err != nil {
		return nil, err
	}
	by.ByPasskey = passkey
	if !CanActAs(by, u) {
		return nil, ErrNotFound
	}
	return by, nil
}

// ListSessions returns a user's sessions.
func (s *Service) ListSessions(ctx context.Context, userID int64) ([]Session, error) {
	rows, err := s.DB.R.QueryContext(ctx, `SELECT id,user_id,client,device_name,ip,user_agent,created_at,last_seen_at FROM sessions WHERE user_id=? AND expires_at > ? AND ((client='mobile' AND last_seen_at > ?) OR (client<>'mobile' AND last_seen_at > ?)) ORDER BY last_seen_at DESC`,
		userID, time.Now().Unix(), time.Now().Add(-mobileIdle).Unix(), time.Now().Add(-webIdle).Unix())
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []Session{}
	for rows.Next() {
		var x Session
		var c, l int64
		if err := rows.Scan(&x.ID, &x.UserID, &x.Client, &x.DeviceName, &x.IP, &x.UserAgent, &c, &l); err != nil {
			return nil, err
		}
		x.CreatedAt, x.LastSeenAt = time.Unix(c, 0).UTC(), time.Unix(l, 0).UTC()
		out = append(out, x)
	}
	return out, rows.Err()
}

// SessionAlive reports whether the session still exists for the user and has not expired.
func (s *Service) SessionAlive(ctx context.Context, userID int64, id string) bool {
	var one int
	err := s.DB.R.QueryRowContext(ctx, `SELECT 1 FROM sessions WHERE id=? AND user_id=? AND expires_at > ?`, id, userID, time.Now().Unix()).Scan(&one)
	return err == nil
}

// RevokeSession deletes one session of a user.
func (s *Service) RevokeSession(ctx context.Context, userID int64, id string) (bool, error) {
	res, err := s.DB.W.ExecContext(ctx, `DELETE FROM sessions WHERE id=? AND user_id=?`, id, userID)
	if err != nil {
		return false, err
	}
	n, _ := res.RowsAffected()
	if n > 0 && s.OnRevoke != nil {
		s.OnRevoke(id)
	}
	return n > 0, nil
}

// RevokeOthers deletes all sessions of a user except keepID (empty = all).
func (s *Service) RevokeOthers(ctx context.Context, userID int64, keepID string) error {
	_, err := s.RevokeOthersCount(ctx, userID, keepID)
	return err
}

// RevokeOthersCount is RevokeOthers returning the number of revoked sessions.
func (s *Service) RevokeOthersCount(ctx context.Context, userID int64, keepID string) (int, error) {
	var ids []string
	if rows, err := s.DB.R.QueryContext(ctx, `SELECT id FROM sessions WHERE user_id=? AND id<>?`, userID, keepID); err == nil {
		for rows.Next() {
			var id string
			if rows.Scan(&id) == nil {
				ids = append(ids, id)
			}
		}
		rows.Close()
	}
	res, err := s.DB.W.ExecContext(ctx, `DELETE FROM sessions WHERE user_id=? AND id<>?`, userID, keepID)
	if err != nil {
		return 0, err
	}
	if s.OnRevoke != nil && len(ids) > 0 {
		s.OnRevoke(ids...)
	}
	n, _ := res.RowsAffected()
	return int(n), nil
}

// ---- MFA login tokens ----

// NewMFAToken issues a 5 minute token for the second login step.
func (s *Service) NewMFAToken(userID int64, client, device string) string {
	tok := RandomToken(24)
	s.mu.Lock()
	defer s.mu.Unlock()
	now := time.Now()
	for k, e := range s.mfa {
		if now.After(e.expires) {
			delete(s.mfa, k)
		}
	}
	if len(s.mfa) > 20000 {
		return ""
	}
	s.mfa[HashToken(tok)] = &mfaEntry{userID: userID, client: client, device: device, expires: now.Add(5 * time.Minute)}
	return tok
}

// MFAResult is the outcome of looking up an MFA token.
type MFAResult struct {
	UserID int64
	Client string
	Device string
}

// UseMFAAttempt registers one attempt on the token (max 5) and returns its data.
func (s *Service) UseMFAAttempt(tok string) (*MFAResult, bool) {
	s.mu.Lock()
	defer s.mu.Unlock()
	k := HashToken(tok)
	e, ok := s.mfa[k]
	if !ok || time.Now().After(e.expires) {
		delete(s.mfa, k)
		return nil, false
	}
	e.attempts++
	if e.attempts > 5 {
		delete(s.mfa, k)
		return nil, false
	}
	return &MFAResult{e.userID, e.client, e.device}, true
}

// PeekMFA returns the data of a valid token without counting an attempt.
func (s *Service) PeekMFA(tok string) (*MFAResult, bool) {
	s.mu.Lock()
	defer s.mu.Unlock()
	e, ok := s.mfa[HashToken(tok)]
	if !ok || time.Now().After(e.expires) || e.attempts >= 5 {
		return nil, false
	}
	return &MFAResult{e.userID, e.client, e.device}, true
}

// FinishMFA invalidates the token after success.
func (s *Service) FinishMFA(tok string) {
	s.mu.Lock()
	delete(s.mfa, HashToken(tok))
	s.mu.Unlock()
}

// ---- TOTP ----

func (s *Service) decryptSecret(enc []byte) (string, error) {
	b, err := Decrypt(s.Key, enc)
	return string(b), err
}

// BeginTOTPSetup generates a pending secret and returns it with the otpauth URL and QR PNG data URI.
func (s *Service) BeginTOTPSetup(ctx context.Context, u *User) (secret, url, qr string, err error) {
	if u.HasMFA() {
		return "", "", "", ErrTOTPState
	}
	key, err := totp.Generate(totp.GenerateOpts{Issuer: s.Issuer, AccountName: u.Username, Period: 30, Digits: otp.DigitsSix, Algorithm: otp.AlgorithmSHA1, SecretSize: 20})
	if err != nil {
		return "", "", "", err
	}
	enc, err := Encrypt(s.Key, []byte(key.Secret()))
	if err != nil {
		return "", "", "", err
	}
	if _, err := s.DB.W.ExecContext(ctx, `UPDATE users SET totp_pending_enc=? WHERE id=?`, enc, u.ID); err != nil {
		return "", "", "", err
	}
	img, err := key.Image(256, 256)
	if err != nil {
		return "", "", "", err
	}
	var buf bytes.Buffer
	if err := png.Encode(&buf, img); err != nil {
		return "", "", "", err
	}
	return key.Secret(), key.URL(), "data:image/png;base64," + base64.StdEncoding.EncodeToString(buf.Bytes()), nil
}

// matchTOTP returns the matching time step for code (current +-1), or -1.
func matchTOTP(secret, code string, now time.Time) int64 {
	if len(code) != 6 {
		return -1
	}
	cur := now.Unix() / 30
	for _, st := range []int64{cur - 1, cur, cur + 1} {
		c, err := hotp.GenerateCodeCustom(secret, uint64(st), hotp.ValidateOpts{Digits: otp.DigitsSix, Algorithm: otp.AlgorithmSHA1})
		if err == nil && EqualStrings(c, code) {
			return st
		}
	}
	return -1
}

// MatchTOTPForTest exposes matching for tests.
func MatchTOTPForTest(secret, code string, now time.Time) int64 { return matchTOTP(secret, code, now) }

// VerifyTOTP checks a code against the user's active secret with replay protection.
func (s *Service) VerifyTOTP(ctx context.Context, u *User, code string) bool {
	if !u.TOTPEnabled || len(u.totpSecret) == 0 {
		return false
	}
	secret, err := s.decryptSecret(u.totpSecret)
	if err != nil {
		return false
	}
	st := matchTOTP(secret, strings.TrimSpace(code), time.Now())
	if st < 0 {
		return false
	}
	// Atomic replay protection: only accept a step greater than the last used one.
	res, err := s.DB.W.ExecContext(ctx, `UPDATE users SET totp_last_step=? WHERE id=? AND totp_last_step<?`, st, u.ID, st)
	if err != nil {
		return false
	}
	n, _ := res.RowsAffected()
	return n == 1
}

const recoveryAlphabet = "abcdefghijkmnpqrstuvwxyz23456789"

func newRecoveryCode() string {
	raw := make([]byte, 10)
	if _, err := rand.Read(raw); err != nil {
		panic(err)
	}
	b := make([]byte, 10)
	for i, v := range raw {
		b[i] = recoveryAlphabet[int(v)%32] // 256 is a multiple of 32: no modulo bias
	}
	return string(b[:5]) + "-" + string(b[5:])
}

func (s *Service) recoveryHash(code string) string {
	return MAC(s.Key, "recovery:"+strings.ToLower(strings.TrimSpace(code)))
}

func (s *Service) regenRecovery(ctx context.Context, tx *sql.Tx, userID int64) ([]string, error) {
	if _, err := tx.ExecContext(ctx, `DELETE FROM recovery_codes WHERE user_id=?`, userID); err != nil {
		return nil, err
	}
	codes := make([]string, 10)
	for i := range codes {
		codes[i] = newRecoveryCode()
		if _, err := tx.ExecContext(ctx, `INSERT INTO recovery_codes(user_id,code_hash) VALUES(?,?)`, userID, s.recoveryHash(codes[i])); err != nil {
			return nil, err
		}
	}
	return codes, nil
}

// EnableTOTP verifies the code against the pending secret, activates 2FA and returns recovery codes.
func (s *Service) EnableTOTP(ctx context.Context, u *User, code string) ([]string, error) {
	var enc []byte
	if err := s.DB.R.QueryRowContext(ctx, `SELECT totp_pending_enc FROM users WHERE id=?`, u.ID).Scan(&enc); err != nil || len(enc) == 0 || u.HasMFA() {
		return nil, ErrTOTPState
	}
	secret, err := s.decryptSecret(enc)
	if err != nil {
		return nil, ErrTOTPState
	}
	st := matchTOTP(secret, strings.TrimSpace(code), time.Now())
	if st < 0 {
		return nil, ErrInvalidCreds
	}
	var codes []string
	err = s.DB.Tx(ctx, func(tx *sql.Tx) error {
		if _, err := tx.ExecContext(ctx, `UPDATE users SET totp_secret_enc=?, totp_pending_enc=NULL, totp_enabled=1, totp_last_step=? WHERE id=? AND mfa_email=''`, enc, st, u.ID); err != nil {
			return err
		}
		var e error
		codes, e = s.regenRecovery(ctx, tx, u.ID)
		return e
	})
	return codes, err
}

// DisableTOTP turns two-step verification off (app or e-mail) and drops secrets and recovery codes.
func (s *Service) DisableTOTP(ctx context.Context, userID int64) error {
	s.forgetMailCodes(userID)
	return s.DB.Tx(ctx, func(tx *sql.Tx) error {
		if _, err := tx.ExecContext(ctx, `UPDATE users SET totp_secret_enc=NULL, totp_pending_enc=NULL, totp_enabled=0, totp_last_step=0, mfa_email='' WHERE id=?`, userID); err != nil {
			return err
		}
		_, err := tx.ExecContext(ctx, `DELETE FROM recovery_codes WHERE user_id=?`, userID)
		return err
	})
}

// RegenerateRecovery creates a new set of recovery codes.
func (s *Service) RegenerateRecovery(ctx context.Context, userID int64) ([]string, error) {
	var codes []string
	err := s.DB.Tx(ctx, func(tx *sql.Tx) error {
		var e error
		codes, e = s.regenRecovery(ctx, tx, userID)
		return e
	})
	return codes, err
}

// UseRecoveryCode consumes a recovery code if valid.
func (s *Service) UseRecoveryCode(ctx context.Context, userID int64, code string) bool {
	res, err := s.DB.W.ExecContext(ctx, `UPDATE recovery_codes SET used_at=? WHERE user_id=? AND code_hash=? AND used_at IS NULL`, time.Now().Unix(), userID, s.recoveryHash(code))
	if err != nil {
		return false
	}
	n, _ := res.RowsAffected()
	return n == 1
}

// LooksLikeRecovery reports whether the input has the recovery code shape.
func LooksLikeRecovery(code string) bool {
	code = strings.TrimSpace(code)
	return len(code) == 11 && code[5] == '-'
}

// VerifySecondFactor accepts a TOTP code (or, with e-mail verification, the last code sent by
// e-mail) or a recovery code.
func (s *Service) VerifySecondFactor(ctx context.Context, u *User, code string) bool {
	if LooksLikeRecovery(code) {
		return s.UseRecoveryCode(ctx, u.ID, code)
	}
	if u.MFAEmail != "" {
		_, ok := s.CheckMailCode(u.ID, PurposeSignIn, code)
		return ok
	}
	return s.VerifyTOTP(ctx, u, code)
}
