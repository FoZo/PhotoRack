package api

import (
	"context"
	"database/sql"
	"encoding/json"
	"errors"
	"net/http"
	"os"
	"sort"
	"strconv"
	"strings"
	"time"
	"unicode/utf8"

	"github.com/go-chi/chi/v5"

	"photorack/internal/vault"
	"photorack/internal/vfs"
)

type vaultDeviceJSON struct {
	ID         string  `json:"id"`
	Name       string  `json:"name"`
	CreatedAt  string  `json:"createdAt"`
	LastUsedAt *string `json:"lastUsedAt"`
	PIN        bool    `json:"pin"` // unlocks with a PIN or pattern on that device
}

type vaultJobJSON struct {
	Type     string  `json:"type"`
	Progress float64 `json:"progress"`
	Error    *string `json:"error"`
}

type vaultJSON struct {
	ID              int64             `json:"id"`
	Path            string            `json:"path"`
	Name            string            `json:"name"`
	Locked          bool              `json:"locked"`
	AutoLockMinutes int               `json:"autoLockMinutes"`
	CreatedAt       string            `json:"createdAt"`
	ItemCount       *int              `json:"itemCount"`
	Job             *vaultJobJSON     `json:"job"`
	PlaintextFound  int               `json:"plaintextFound"`
	Devices         []vaultDeviceJSON `json:"devices"`
}

func (s *Server) vaultDevices(r *http.Request, rec *vaultRec) []vaultDeviceJSON {
	out := []vaultDeviceJSON{}
	rows, err := s.DB.R.QueryContext(r.Context(), `SELECT id,name,created_at,last_used_at,pin FROM vault_devices WHERE vault_id=? ORDER BY created_at, id`, rec.ID)
	if err != nil {
		return out
	}
	defer rows.Close()
	for rows.Next() {
		var d vaultDeviceJSON
		var c int64
		var l sql.NullInt64
		if rows.Scan(&d.ID, &d.Name, &c, &l, &d.PIN) != nil {
			continue
		}
		d.CreatedAt = rfc3339(time.Unix(c, 0))
		if l.Valid {
			v := rfc3339(time.Unix(l.Int64, 0))
			d.LastUsedAt = &v
		}
		out = append(out, d)
	}
	return out
}

// vaultOut renders a vault for its owner; the unlocked state is that of the caller's session.
func (s *Server) vaultOut(r *http.Request, rec *vaultRec) vaultJSON {
	rq := getReq(r)
	v := vaultJSON{ID: rec.ID, Path: s.vaultVirtualPath(rq.User, rec), Name: rec.name(), Locked: true, AutoLockMinutes: rec.AutoLock,
		CreatedAt: rfc3339(rec.Created), Devices: s.vaultDevices(r, rec)}
	if st := s.vaults.storeFor(rec, rq.Session.ID, false); st != nil {
		if !s.vaults.busy(rec.ID) {
			st.Refresh(10 * time.Second)
		}
		v.Locked = false
		n := st.ItemCount()
		v.ItemCount = &n
		v.PlaintextFound = len(st.Plain().Files)
	}
	if j := s.vaults.job(rec.ID); j != nil && (!j.Done || j.Err != "") {
		jj := &vaultJobJSON{Type: j.Type, Progress: j.Progress}
		if j.Err != "" {
			e := j.Err
			jj.Error = &e
		}
		v.Job = jj
	}
	return v
}

func (s *Server) vaultsList(w http.ResponseWriter, r *http.Request) error {
	recs := s.vaults.byOwner(getReq(r).User.ID)
	sort.Slice(recs, func(i, j int) bool { return recs[i].ID < recs[j].ID })
	out := make([]vaultJSON, 0, len(recs))
	for _, rec := range recs {
		out = append(out, s.vaultOut(r, rec))
	}
	writeJSON(w, 200, out)
	return nil
}

func (s *Server) vaultGet(w http.ResponseWriter, r *http.Request) error {
	rec, err := s.vaultFor(r)
	if err != nil {
		return err
	}
	writeJSON(w, 200, s.vaultOut(r, rec))
	return nil
}

func validVaultPassword(pw string) error {
	if utf8.RuneCountInString(pw) < vaultMinPassword {
		return errBad("password must be at least 10 characters")
	}
	if len(pw) > vaultMaxPassword {
		return errBad("password too long")
	}
	return nil
}

// sharesOrLinksNear reports a share or link on rel, below it or on one of its ancestors.
func (s *Server) sharesOrLinksNear(r *http.Request, rel string) (bool, error) {
	anc := []any{}
	for p := rel; ; {
		anc = append(anc, p)
		i := strings.LastIndexByte(p, '/')
		if i < 0 || !strings.Contains(p[:i], "/") {
			break
		}
		p = p[:i]
	}
	ph := strings.TrimRight(strings.Repeat("?,", len(anc)), ",")
	for _, tbl := range []string{"shares", "links"} {
		args := append([]any{rel + "/", rel + "0"}, anc...)
		var n int
		if err := s.DB.R.QueryRowContext(r.Context(), `SELECT COUNT(*) FROM `+tbl+` WHERE path IS NOT NULL AND ((path >= ? AND path < ?) OR path IN (`+ph+`))`, args...).Scan(&n); err != nil {
			return false, err
		}
		if n > 0 {
			return true, nil
		}
	}
	return false, nil
}

func (s *Server) vaultsCreate(w http.ResponseWriter, r *http.Request) error {
	var in struct {
		Path            string `json:"path"`
		Password        string `json:"password"`
		AutoLockMinutes *int   `json:"autoLockMinutes"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	if err := validVaultPassword(in.Password); err != nil {
		return err
	}
	auto := 5
	if in.AutoLockMinutes != nil {
		auto = *in.AutoLockMinutes
	}
	if auto < 0 || auto > 60 {
		return errBad("autoLockMinutes must be 0..60")
	}
	rq := getReq(r)
	a, err := s.access(r)
	if err != nil {
		return err
	}
	t, abs, err := s.resolve(a, in.Path)
	if err != nil {
		return err
	}
	if t.Kind != vfs.KindPersonal || t.Rel == t.Root {
		return errBad("a vault must be a folder inside /personal")
	}
	if s.vaults.byPath(t.Rel) != nil {
		return errConflict("this folder is already a vault")
	}
	if s.vaults.below(t.Rel) != nil {
		return errConflict("this folder contains a vault")
	}
	if bad, err := s.sharesOrLinksNear(r, t.Rel); err != nil {
		return err
	} else if bad {
		return errConflict("remove shares and links on this folder, its sub-folders and its parents first")
	}
	st, err := os.Stat(abs)
	existing := err == nil
	if existing && !st.IsDir() {
		return errBad("path is not a folder")
	}
	if !existing {
		if err := vfs.ValidName(baseName(t.Virtual)); err != nil {
			return errBad("invalid folder name")
		}
		if ps, err := os.Stat(parentAbs(abs)); err != nil || !ps.IsDir() {
			return errBad("parent folder does not exist")
		}
	}
	if existing {
		if _, err := os.Lstat(abs + "/" + vault.MarkerName); err == nil {
			return errConflict("this folder already contains a vault descriptor")
		}
	}
	// Derive and wrap before touching the disk.
	var desc *vault.Descriptor
	var dek *vault.Key
	var recovery string
	kdf := vault.DefaultKDF(s.Cfg.VaultKDFMemoryMiB)
	var cerr error
	if e := s.vaults.derive(r.Context(), func() { desc, dek, recovery, cerr = vault.Create(in.Password, kdf) }); e != nil {
		return e
	}
	if cerr != nil {
		return cerr
	}
	if !existing {
		if err := os.Mkdir(abs, 0o755); err != nil {
			dek.Zero()
			return err
		}
	}
	hasContent := false
	if ents, err := os.ReadDir(abs); err == nil {
		for _, e := range ents {
			if !strings.HasPrefix(e.Name(), ".") {
				hasContent = true
			}
		}
	}
	if err := desc.Write(abs); err != nil {
		dek.Zero()
		if !existing {
			os.Remove(abs)
		}
		return err
	}
	kj, _ := json.Marshal(desc.KDF)
	now := time.Now().Unix()
	res, err := s.DB.W.ExecContext(r.Context(), `INSERT INTO vaults(uid,owner_id,path,kdf,auto_lock_minutes,created_at,updated_at) VALUES(?,?,?,?,?,?,?)`,
		desc.ID, rq.User.ID, t.Rel, string(kj), auto, now, now)
	if err != nil {
		dek.Zero()
		os.Remove(abs + "/" + vault.MarkerName)
		if !existing {
			os.Remove(abs)
		}
		return err
	}
	id, _ := res.LastInsertId()
	s.vaults.reload()
	rec := s.vaults.get(id)
	if rec == nil {
		dek.Zero()
		return errors.New("vault registry out of sync")
	}
	if existing {
		s.purgeIndexedPlain(r.Context(), t.Rel) // the library must forget the plaintext
	}
	if err := s.vaults.addSession(rec, rq.Session.ID, rq.User.ID, dek); err != nil {
		return err
	}
	s.Hub.Publish([]string{parentRel(t.Rel)})
	s.vaultAudit(r, "vault_created", rec)
	if hasContent {
		s.startEncryptJob(rec, "encrypt")
	}
	writeJSON(w, 201, map[string]any{"vault": s.vaultOut(r, rec), "recoveryKey": recovery})
	return nil
}

func baseName(p string) string {
	if i := strings.LastIndexByte(p, '/'); i >= 0 {
		return p[i+1:]
	}
	return p
}

func parentAbs(p string) string {
	if i := strings.LastIndexByte(p, '/'); i > 0 {
		return p[:i]
	}
	return p
}

// secretFailed reports whether err is a wrong-secret error (counts towards lockout).
func secretFailed(err error) bool {
	var ae *apiError
	return errors.As(err, &ae) && ae.Code == "vault_bad_secret"
}

func (s *Server) vaultUnlock(w http.ResponseWriter, r *http.Request) error {
	rec, err := s.vaultFor(r)
	if err != nil {
		return err
	}
	var in vaultSecret
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	rq := getReq(r)
	kind := secretKind(in)
	done, err := s.vaultSecretGate(r, rec, kind)
	if err != nil {
		return err
	}
	var dek *vault.Key
	how := ""
	err = s.withDescriptor(rec, kind == secretPassword, func(d *vault.Descriptor) error {
		var e error
		dek, how, e = s.unwrapSecret(r.Context(), d, in)
		return e
	})
	if err != nil {
		if secretFailed(err) {
			done(false)
			if kind == secretDevice {
				return s.vaultPINFailed(r, rec, in.DeviceID, err)
			}
		}
		return err
	}
	done(true)
	if err := s.vaults.addSession(rec, rq.Session.ID, rq.User.ID, dek); err != nil {
		return err
	}
	if how == "device" {
		s.DB.W.ExecContext(r.Context(), `UPDATE vault_devices SET last_used_at=?, pin_failures=0 WHERE vault_id=? AND id=?`, time.Now().Unix(), rec.ID, in.DeviceID)
	}
	s.vaultAudit(r, "vault_unlocked", rec)
	writeJSON(w, 200, s.vaultOut(r, rec))
	return nil
}

func (s *Server) vaultLock(w http.ResponseWriter, r *http.Request) error {
	rec, err := s.vaultFor(r)
	if err != nil {
		return err
	}
	s.vaults.lock(rec.ID, getReq(r).Session.ID)
	s.vaultAudit(r, "vault_locked", rec)
	writeJSON(w, 200, s.vaultOut(r, rec))
	return nil
}

func (s *Server) vaultPatch(w http.ResponseWriter, r *http.Request) error {
	rec, err := s.vaultFor(r)
	if err != nil {
		return err
	}
	if _, err := s.vaultOpen(r, rec); err != nil {
		return err
	}
	var in struct {
		AutoLockMinutes *int `json:"autoLockMinutes"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	if in.AutoLockMinutes == nil || *in.AutoLockMinutes < 0 || *in.AutoLockMinutes > 60 {
		return errBad("autoLockMinutes must be 0..60")
	}
	if _, err := s.DB.W.ExecContext(r.Context(), `UPDATE vaults SET auto_lock_minutes=?, updated_at=? WHERE id=?`, *in.AutoLockMinutes, time.Now().Unix(), rec.ID); err != nil {
		return err
	}
	s.vaults.reload()
	rec = s.vaults.get(rec.ID)
	writeJSON(w, 200, s.vaultOut(r, rec))
	return nil
}

// withDescriptor reads the descriptor (checked against the registry) under the vault's lock.
func (s *Server) withDescriptor(rec *vaultRec, strict bool, fn func(d *vault.Descriptor) error) error {
	l := s.vaults.descLock(rec.ID)
	l.Lock()
	defer l.Unlock()
	d, err := s.readDescriptor(rec, strict)
	if err != nil {
		return err
	}
	return fn(d)
}

// editDescriptor runs fn on the descriptor and persists the result atomically (file first,
// then the registry copy of the KDF parameters).
func (s *Server) editDescriptor(rec *vaultRec, strict bool, fn func(d *vault.Descriptor) error) error {
	l := s.vaults.descLock(rec.ID)
	l.Lock()
	defer l.Unlock()
	d, err := s.readDescriptor(rec, strict)
	if err != nil {
		return err
	}
	if err := fn(d); err != nil {
		return err
	}
	abs, err := s.vaultAbs(rec)
	if err != nil {
		return err
	}
	// Crash safety for KDF changes: pending record in the DB first, then the descriptor file,
	// then the commit. An interruption leaves a state readDescriptor/"vault resync" can repair.
	if cur := s.vaults.get(rec.ID); cur == nil || !d.KDF.Same(cur.KDF) {
		kj, _ := json.Marshal(d.KDF)
		if _, err := s.DB.W.ExecContext(context.Background(), `UPDATE vaults SET kdf_pending=? WHERE id=?`, string(kj), rec.ID); err != nil {
			return err
		}
	}
	if err := d.Write(abs); err != nil {
		return err
	}
	return s.commitKDF(rec.ID, d.KDF)
}

func (s *Server) vaultPassword(w http.ResponseWriter, r *http.Request) error {
	rec, err := s.vaultFor(r)
	if err != nil {
		return err
	}
	var in struct {
		CurrentPassword string `json:"currentPassword"`
		RecoveryKey     string `json:"recoveryKey"`
		NewPassword     string `json:"newPassword"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	if err := validVaultPassword(in.NewPassword); err != nil {
		return err
	}
	pwSecret := vaultSecret{Password: in.CurrentPassword, RecoveryKey: in.RecoveryKey}
	kind := secretKind(pwSecret)
	done, err := s.vaultSecretGate(r, rec, kind)
	if err != nil {
		return err
	}
	err = s.editDescriptor(rec, kind == secretPassword, func(d *vault.Descriptor) error {
		dek, _, e := s.unwrapSecret(r.Context(), d, pwSecret)
		if e != nil {
			return e
		}
		defer dek.Zero()
		var serr error
		if e := s.vaults.derive(r.Context(), func() { serr = d.SetPassword(dek, in.NewPassword, vault.DefaultKDF(s.Cfg.VaultKDFMemoryMiB)) }); e != nil {
			return e
		}
		return serr
	})
	if err != nil {
		if secretFailed(err) {
			done(false)
		}
		return err
	}
	done(true)
	s.vaults.lockOthers(rec.ID, getReq(r).Session.ID)
	s.vaultAudit(r, "vault_password_changed", rec)
	w.WriteHeader(204)
	return nil
}

func (s *Server) vaultRecoveryKey(w http.ResponseWriter, r *http.Request) error {
	rec, err := s.vaultFor(r)
	if err != nil {
		return err
	}
	var in struct {
		Password string `json:"password"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	done, err := s.vaultSecretGate(r, rec, secretPassword)
	if err != nil {
		return err
	}
	var rk string
	err = s.editDescriptor(rec, true, func(d *vault.Descriptor) error {
		dek, _, e := s.unwrapSecret(r.Context(), d, vaultSecret{Password: in.Password})
		if e != nil {
			return e
		}
		defer dek.Zero()
		var rerr error
		rk, rerr = d.RotateRecovery(dek)
		return rerr
	})
	if err != nil {
		if secretFailed(err) {
			done(false)
		}
		return err
	}
	done(true)
	s.vaultAudit(r, "vault_recovery_rotated", rec)
	writeJSON(w, 200, map[string]string{"recoveryKey": rk})
	return nil
}

// vaultDeviceAdd enrolls a device key. It needs the vault password (an unlocked session alone
// is not enough: a hijacked session must not be able to mint a permanent unlock key).
func (s *Server) vaultDeviceAdd(w http.ResponseWriter, r *http.Request) error {
	rec, err := s.vaultFor(r)
	if err != nil {
		return err
	}
	if _, err := s.vaultOpen(r, rec); err != nil {
		return err
	}
	var in struct {
		Name     string `json:"name"`
		Password string `json:"password"`
		PIN      string `json:"pin"` // optional: the device also needs this PIN or pattern
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	if in.PIN != "" && (len(in.PIN) < vaultMinPIN || len(in.PIN) > 64) {
		return errBad("the PIN or pattern is too short")
	}
	in.Name = strings.TrimSpace(in.Name)
	if in.Name == "" || utf8.RuneCountInString(in.Name) > 100 {
		return errBad("name must be 1..100 characters")
	}
	if in.Password == "" {
		return errBad("password required")
	}
	done, err := s.vaultSecretGate(r, rec, secretPassword)
	if err != nil {
		return err
	}
	var id, key string
	err = s.editDescriptor(rec, true, func(d *vault.Descriptor) error {
		dek, _, e := s.unwrapSecret(r.Context(), d, vaultSecret{Password: in.Password})
		if e != nil {
			return e
		}
		defer dek.Zero()
		id, key, e = d.AddDevice(dek, in.Name, in.PIN)
		return e
	})
	if err != nil {
		if secretFailed(err) {
			done(false)
		}
		return err
	}
	done(true)
	s.DB.W.ExecContext(r.Context(), `INSERT INTO vault_devices(id,vault_id,name,created_at,pin) VALUES(?,?,?,?,?)`, id, rec.ID, in.Name, time.Now().Unix(), in.PIN != "")
	s.vaultAudit(r, "vault_device_added", rec)
	writeJSON(w, 201, map[string]string{"deviceId": id, "deviceKey": key})
	return nil
}

func (s *Server) vaultDeviceRemove(w http.ResponseWriter, r *http.Request) error {
	rec, err := s.vaultFor(r)
	if err != nil {
		return err
	}
	did := chi.URLParam(r, "deviceId")
	// Removing a device needs a currently unlocked session or the vault password.
	if _, uerr := s.vaultOpen(r, rec); uerr != nil {
		var in struct {
			Password string `json:"password"`
		}
		if r.ContentLength != 0 {
			if err := decodeJSON(w, r, &in); err != nil {
				return err
			}
		}
		if in.Password == "" {
			return uerr
		}
		if err := s.checkVaultPassword(r, rec, in.Password); err != nil {
			return err
		}
	}
	found := false
	err = s.editDescriptor(rec, false, func(d *vault.Descriptor) error {
		found = d.RemoveDevice(did)
		if !found {
			return errNotFound()
		}
		return nil
	})
	if err != nil {
		return err
	}
	s.DB.W.ExecContext(r.Context(), `DELETE FROM vault_devices WHERE vault_id=? AND id=?`, rec.ID, did)
	s.vaultAudit(r, "vault_device_removed", rec)
	w.WriteHeader(204)
	return nil
}

// vaultMinPIN is the shortest PIN (digits) or pattern (one character per dot) a device may use.
const vaultMinPIN = 4

// vaultMaxPINFailures is the number of wrong PINs after which a PIN device is removed.
const vaultMaxPINFailures = 5

// vaultPINFailed counts a wrong PIN of a PIN device; after vaultMaxPINFailures the device is
// removed (409 vault_pin_removed: the password or the recovery key is needed again). Otherwise
// the error carries the tries left.
func (s *Server) vaultPINFailed(r *http.Request, rec *vaultRec, deviceID string, err error) error {
	var n int
	if s.DB.W.QueryRowContext(r.Context(), `UPDATE vault_devices SET pin_failures=pin_failures+1 WHERE vault_id=? AND id=? AND pin=1 RETURNING pin_failures`, rec.ID, deviceID).Scan(&n) != nil {
		return err // not a PIN device
	}
	if n < vaultMaxPINFailures {
		ae := errBadSecret().(*apiError)
		ae.Extra = map[string]any{"attemptsLeft": vaultMaxPINFailures - n}
		return ae
	}
	if e := s.editDescriptor(rec, false, func(d *vault.Descriptor) error {
		d.RemoveDevice(deviceID)
		return nil
	}); e != nil {
		return e
	}
	s.DB.W.ExecContext(r.Context(), `DELETE FROM vault_devices WHERE vault_id=? AND id=?`, rec.ID, deviceID)
	s.vaultAudit(r, "vault_device_removed", rec)
	return &apiError{Status: 409, Code: "vault_pin_removed", Msg: "too many wrong PINs: unlock with the password"}
}

// checkVaultPassword verifies the password of a vault (rate limited, lockout accounted).
func (s *Server) checkVaultPassword(r *http.Request, rec *vaultRec, pw string) error {
	done, err := s.vaultSecretGate(r, rec, secretPassword)
	if err != nil {
		return err
	}
	if pw == "" {
		done(true) // a missing field is a client error, not a guess
		return errBad("password required")
	}
	err = s.withDescriptor(rec, true, func(d *vault.Descriptor) error {
		k, _, e := s.unwrapSecret(r.Context(), d, vaultSecret{Password: pw})
		if e != nil {
			return e
		}
		k.Zero()
		return nil
	})
	if err != nil {
		if secretFailed(err) {
			done(false)
		}
		return err
	}
	done(true)
	return nil
}

func (s *Server) vaultDecrypt(w http.ResponseWriter, r *http.Request) error {
	rec, err := s.vaultFor(r)
	if err != nil {
		return err
	}
	if _, err := s.vaultOpen(r, rec); err != nil {
		return err
	}
	var in struct {
		Password string `json:"password"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	if s.vaults.busy(rec.ID) {
		return errVaultBusy()
	}
	if err := s.checkVaultPassword(r, rec, in.Password); err != nil {
		return err
	}
	rq := getReq(r)
	if !s.startDecryptJob(rec, actor{rq.User.ID, rq.User.Username, rq.IP}) {
		return errVaultBusy()
	}
	writeJSON(w, 200, s.vaultOut(r, rec))
	return nil
}

func (s *Server) vaultEncryptPlaintext(w http.ResponseWriter, r *http.Request) error {
	rec, err := s.vaultFor(r)
	if err != nil {
		return err
	}
	if _, err := s.vaultOpenW(r, rec); err != nil {
		return err
	}
	if !s.startEncryptJob(rec, "encrypt") {
		return errVaultBusy()
	}
	writeJSON(w, 200, s.vaultOut(r, rec))
	return nil
}

func (s *Server) vaultDelete(w http.ResponseWriter, r *http.Request) error {
	rec, err := s.vaultFor(r)
	if err != nil {
		return err
	}
	var in struct {
		Password string `json:"password"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	if s.vaults.busy(rec.ID) {
		return errVaultBusy()
	}
	if err := s.checkVaultPassword(r, rec, in.Password); err != nil {
		return err
	}
	abs, err := s.vaultAbs(rec)
	if err != nil {
		return err
	}
	s.vaults.forceClose(rec.ID)
	if err := os.RemoveAll(abs); err != nil {
		return err
	}
	if _, err := s.DB.W.ExecContext(r.Context(), `DELETE FROM vaults WHERE id=?`, rec.ID); err != nil {
		return err
	}
	s.vaults.reload()
	s.Hub.Publish([]string{parentRel(rec.Path)})
	s.vaultAudit(r, "vault_deleted", rec)
	w.WriteHeader(204)
	return nil
}

var _ = strconv.Itoa
