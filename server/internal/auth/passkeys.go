package auth

import (
	"context"
	"database/sql"
	"encoding/json"
	"errors"
	"strconv"
	"strings"
	"time"

	"github.com/go-webauthn/webauthn/webauthn"
)

// Passkeys (WebAuthn): a sign-in with the device's screen lock that replaces the password and the
// second step. The credentials are kept here; the ceremonies are in the api package.

// MaxPasskeys bounds the passkeys of one account.
const MaxPasskeys = 20

// ErrTooManyPasskeys is returned when an account already has MaxPasskeys.
var ErrTooManyPasskeys = errors.New("too many passkeys")

// Passkey is one stored passkey.
type Passkey struct {
	ID         int64
	UserID     int64
	Name       string
	CreatedAt  time.Time
	LastUsedAt *time.Time
	Cred       webauthn.Credential
}

// PasskeyHandle is the user handle of an account in its passkeys: opaque, stable, and not the
// database id (authenticators show and may sync it).
func (s *Service) PasskeyHandle(userID int64) []byte {
	return []byte(MAC(s.Key, "passkey-user:"+strconv.FormatInt(userID, 10))[:32])
}

func scanPasskey(r rowScanner) (*Passkey, error) {
	var p Passkey
	var data string
	var created int64
	var used sql.NullInt64
	if err := r.Scan(&p.ID, &p.UserID, &p.Name, &data, &created, &used); err != nil {
		if err == sql.ErrNoRows {
			return nil, ErrNotFound
		}
		return nil, err
	}
	if err := json.Unmarshal([]byte(data), &p.Cred); err != nil {
		return nil, err
	}
	p.CreatedAt = time.Unix(created, 0).UTC()
	if used.Valid {
		t := time.Unix(used.Int64, 0).UTC()
		p.LastUsedAt = &t
	}
	return &p, nil
}

const passkeyCols = `id,user_id,name,data,created_at,last_used_at`

// ListPasskeys returns the passkeys of an account, oldest first.
func (s *Service) ListPasskeys(ctx context.Context, userID int64) ([]*Passkey, error) {
	rows, err := s.DB.R.QueryContext(ctx, `SELECT `+passkeyCols+` FROM passkeys WHERE user_id=? ORDER BY id`, userID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	var out []*Passkey
	for rows.Next() {
		p, err := scanPasskey(rows)
		if err != nil {
			return nil, err
		}
		out = append(out, p)
	}
	return out, rows.Err()
}

// PasskeyByCredential finds a passkey by its credential id.
func (s *Service) PasskeyByCredential(ctx context.Context, credID []byte) (*Passkey, error) {
	return scanPasskey(s.DB.R.QueryRowContext(ctx, `SELECT `+passkeyCols+` FROM passkeys WHERE cred_id=?`, credID))
}

// CleanPasskeyName trims a passkey's name to one line of at most 60 characters.
func CleanPasskeyName(name string) string {
	name = strings.Join(strings.Fields(name), " ")
	if r := []rune(name); len(r) > 60 {
		name = string(r[:60])
	}
	return name
}

// AddPasskey stores a new passkey of an account.
func (s *Service) AddPasskey(ctx context.Context, userID int64, name string, c *webauthn.Credential) (*Passkey, error) {
	data, err := json.Marshal(c)
	if err != nil {
		return nil, err
	}
	now := time.Now()
	var id int64
	err = s.DB.Tx(ctx, func(tx *sql.Tx) error {
		var n int
		if err := tx.QueryRowContext(ctx, `SELECT COUNT(*) FROM passkeys WHERE user_id=?`, userID).Scan(&n); err != nil {
			return err
		}
		if n >= MaxPasskeys {
			return ErrTooManyPasskeys
		}
		res, err := tx.ExecContext(ctx, `INSERT INTO passkeys(user_id,cred_id,name,data,created_at) VALUES(?,?,?,?,?)`,
			userID, c.ID, CleanPasskeyName(name), string(data), now.Unix())
		if err != nil {
			return err
		}
		id, err = res.LastInsertId()
		return err
	})
	if err != nil {
		return nil, err
	}
	return &Passkey{ID: id, UserID: userID, Name: CleanPasskeyName(name), CreatedAt: now.UTC(), Cred: *c}, nil
}

// UsedPasskey stores the credential after a sign-in (its counter and flags) and the time.
func (s *Service) UsedPasskey(ctx context.Context, id int64, c *webauthn.Credential) error {
	data, err := json.Marshal(c)
	if err != nil {
		return err
	}
	_, err = s.DB.W.ExecContext(ctx, `UPDATE passkeys SET data=?, last_used_at=? WHERE id=?`, string(data), time.Now().Unix(), id)
	return err
}

// RenamePasskey changes the name of one of the account's passkeys.
func (s *Service) RenamePasskey(ctx context.Context, userID, id int64, name string) (bool, error) {
	res, err := s.DB.W.ExecContext(ctx, `UPDATE passkeys SET name=? WHERE id=? AND user_id=?`, CleanPasskeyName(name), id, userID)
	if err != nil {
		return false, err
	}
	n, _ := res.RowsAffected()
	return n == 1, nil
}

// DeletePasskey removes one of the account's passkeys.
func (s *Service) DeletePasskey(ctx context.Context, userID, id int64) (bool, error) {
	res, err := s.DB.W.ExecContext(ctx, `DELETE FROM passkeys WHERE id=? AND user_id=?`, id, userID)
	if err != nil {
		return false, err
	}
	n, _ := res.RowsAffected()
	return n == 1, nil
}

// DeleteAllPasskeys removes every passkey of an account.
func (s *Service) DeleteAllPasskeys(ctx context.Context, userID int64) error {
	_, err := s.DB.W.ExecContext(ctx, `DELETE FROM passkeys WHERE user_id=?`, userID)
	return err
}

// PasskeyUser is an account as the WebAuthn library sees it.
type PasskeyUser struct {
	U      *User
	Handle []byte
	Keys   []*Passkey
}

func (p *PasskeyUser) WebAuthnID() []byte   { return p.Handle }
func (p *PasskeyUser) WebAuthnName() string { return p.U.Username }
func (p *PasskeyUser) WebAuthnDisplayName() string {
	if p.U.DisplayName != "" {
		return p.U.DisplayName
	}
	return p.U.Username
}
func (p *PasskeyUser) WebAuthnCredentials() []webauthn.Credential {
	out := make([]webauthn.Credential, len(p.Keys))
	for i, k := range p.Keys {
		out[i] = k.Cred
	}
	return out
}

// PasskeyUserOf loads an account with its passkeys.
func (s *Service) PasskeyUserOf(ctx context.Context, u *User) (*PasskeyUser, error) {
	keys, err := s.ListPasskeys(ctx, u.ID)
	if err != nil {
		return nil, err
	}
	return &PasskeyUser{U: u, Handle: s.PasskeyHandle(u.ID), Keys: keys}, nil
}
