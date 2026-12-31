package api

import (
	"context"
	"database/sql"
	"encoding/json"
	"io"
	"net/http"
	"os"
	"path/filepath"
	"strconv"
	"strings"
	"sync"
	"time"

	"github.com/go-chi/chi/v5"

	"photorack/internal/auth"
	"photorack/internal/vault"
	"photorack/internal/vfs"
)

// Vault management (docs/ARCHITECTURE.md "Locked & encrypted folders (vaults)").

const (
	vaultAbsoluteTimeout = 2 * time.Hour
	vaultMinPassword     = 10
	vaultMaxPassword     = 1024
)

// vaultRec is the registry row of a vault.
type vaultRec struct {
	ID      int64
	UID     string
	OwnerID int64
	Path    string // real path users/<owner>/...
	KDF     vault.KDFParams
	// KDFPending is set while a password change is in flight (descriptor not yet confirmed).
	KDFPending *vault.KDFParams
	AutoLock   int // minutes
	Created    time.Time
	Updated    time.Time
}

func (r *vaultRec) name() string { return filepath.Base(r.Path) }

type unlockInfo struct {
	userID int64
	at     time.Time
	last   time.Time
}

type openVault struct {
	store *vault.Store
	sess  map[string]*unlockInfo
	holds int // background users (jobs, transcodes) that keep the store open
}

type vaultJob struct {
	Type     string
	Progress float64
	Err      string
	Done     bool
	DoneAt   time.Time
}

type vaultMgr struct {
	s      *Server
	mu     sync.Mutex
	recs   map[int64]*vaultRec
	loaded bool
	open   map[int64]*openVault
	jobs   map[int64]*vaultJob
	descMu map[int64]*sync.Mutex
	kdfSem chan struct{}

	rlIP, rlVault     *auth.Limiter
	lockIP, lockVault *auth.Lockout

	trans   map[string]*vaultTrans
	thumbMu sync.Map // "vid/item/size" -> *sync.Mutex
	uploads sync.Map // upload id -> *vaultUpload
}

func newVaultMgr(s *Server) *vaultMgr {
	m := &vaultMgr{s: s, recs: map[int64]*vaultRec{}, open: map[int64]*openVault{}, jobs: map[int64]*vaultJob{},
		descMu: map[int64]*sync.Mutex{}, kdfSem: make(chan struct{}, 2), trans: map[string]*vaultTrans{}}
	m.rlIP = auth.NewLimiter(0.5, 10)
	m.rlVault = auth.NewLimiter(0.2, 5)
	m.lockIP = auth.NewLockout()
	m.lockIP.MaxFailures = 20
	m.lockVault = auth.NewLockout()
	m.lockVault.MaxFailures = 5
	return m
}

func (m *vaultMgr) now() time.Time { return m.s.nowTime() }

// ---- registry ----

func (m *vaultMgr) reload() {
	rows, err := m.s.DB.R.QueryContext(context.Background(), `SELECT id,uid,owner_id,path,kdf,auto_lock_minutes,created_at,updated_at,kdf_pending FROM vaults`)
	if err != nil {
		return
	}
	defer rows.Close()
	recs := map[int64]*vaultRec{}
	for rows.Next() {
		var r vaultRec
		var kdf string
		var pend sql.NullString
		var c, u int64
		if rows.Scan(&r.ID, &r.UID, &r.OwnerID, &r.Path, &kdf, &r.AutoLock, &c, &u, &pend) != nil {
			continue
		}
		if json.Unmarshal([]byte(kdf), &r.KDF) != nil {
			continue
		}
		if pend.Valid && pend.String != "" {
			var pk vault.KDFParams
			if json.Unmarshal([]byte(pend.String), &pk) == nil {
				r.KDFPending = &pk
			}
		}
		r.Created, r.Updated = time.Unix(c, 0), time.Unix(u, 0)
		recs[r.ID] = &r
	}
	m.mu.Lock()
	m.recs, m.loaded = recs, true
	m.mu.Unlock()
}

func (m *vaultMgr) ensureLoaded() {
	m.mu.Lock()
	l := m.loaded
	m.mu.Unlock()
	if !l {
		m.reload()
	}
}

func (m *vaultMgr) get(id int64) *vaultRec {
	m.ensureLoaded()
	m.mu.Lock()
	defer m.mu.Unlock()
	if r, ok := m.recs[id]; ok {
		c := *r
		return &c
	}
	return nil
}

func (m *vaultMgr) byOwner(owner int64) []*vaultRec {
	m.ensureLoaded()
	m.mu.Lock()
	defer m.mu.Unlock()
	var out []*vaultRec
	for _, r := range m.recs {
		if r.OwnerID == owner {
			c := *r
			out = append(out, &c)
		}
	}
	return out
}

// byPath returns the vault whose root is exactly rel.
func (m *vaultMgr) byPath(rel string) *vaultRec {
	m.ensureLoaded()
	m.mu.Lock()
	defer m.mu.Unlock()
	for _, r := range m.recs {
		if r.Path == rel {
			c := *r
			return &c
		}
	}
	return nil
}

// containing returns the vault whose root is a strict ancestor of rel.
func (m *vaultMgr) containing(rel string) *vaultRec {
	m.ensureLoaded()
	m.mu.Lock()
	defer m.mu.Unlock()
	for _, r := range m.recs {
		if strings.HasPrefix(rel, r.Path+"/") {
			c := *r
			return &c
		}
	}
	return nil
}

// below returns a vault whose root is a strict descendant of rel.
func (m *vaultMgr) below(rel string) *vaultRec {
	m.ensureLoaded()
	m.mu.Lock()
	defer m.mu.Unlock()
	for _, r := range m.recs {
		if strings.HasPrefix(r.Path, rel+"/") {
			c := *r
			return &c
		}
	}
	return nil
}

// isVaultDir reports whether an absolute directory is the root of a registered vault or
// carries the vault marker (used by zip/copy walks).
func (s *Server) isVaultDir(abs string) bool {
	if _, err := os.Lstat(filepath.Join(abs, vault.MarkerName)); err == nil {
		return true
	}
	return false
}

// ---- errors ----

func errVaultLocked(id int64) error {
	return &apiError{Status: 423, Code: "vault_locked", Msg: "vault is locked", Extra: map[string]any{"vaultId": id}}
}
func errVaultBusy() error {
	return &apiError{Status: 409, Code: "vault_busy", Msg: "an encrypt/decrypt job is running"}
}
func errUseVaultAPI(id int64) error {
	return &apiError{Status: 409, Code: "use_vault_api", Msg: "use the vault endpoints for this folder", Extra: map[string]any{"vaultId": id}}
}
func errBadSecret() error {
	return &apiError{Status: 400, Code: "vault_bad_secret", Msg: "wrong password or key"}
}

// vaultGuard is applied to every real path resolved for the normal filesystem API: non-owners
// get 404 for anything in or at a vault, owners are redirected to the vault API for content.
func (s *Server) vaultGuard(a *vfs.Access, rel string) error {
	if rec := s.vaults.byPath(rel); rec != nil {
		if rec.OwnerID != a.UserID {
			return errNotFound()
		}
		return nil
	}
	if rec := s.vaults.containing(rel); rec != nil {
		if rec.OwnerID != a.UserID {
			return errNotFound()
		}
		return errUseVaultAPI(rec.ID)
	}
	return nil
}

// vaultTouches reports whether rel is a vault, inside one, or contains one.
func (s *Server) vaultTouches(rel string) bool {
	return s.vaults.byPath(rel) != nil || s.vaults.containing(rel) != nil || s.vaults.below(rel) != nil
}

// ---- unlock state ----

// leaveLockIdle is the idle limit of a vault that locks when it is left (autoLockMinutes 0).
const leaveLockIdle = 5 * time.Minute

func (m *vaultMgr) expired(rec *vaultRec, u *unlockInfo, now time.Time) bool {
	idle := time.Duration(rec.AutoLock) * time.Minute
	if idle <= 0 {
		// 0 = the clients lock it whenever the vault is left; this is only the safety net when
		// a client could not say so (closed, crashed, offline).
		idle = leaveLockIdle
	}
	return now.Sub(u.last) > idle || now.Sub(u.at) > vaultAbsoluteTimeout
}

// storeFor returns the open store when sid has an unexpired unlock; it refreshes the idle timer.
func (m *vaultMgr) storeFor(rec *vaultRec, sid string, touch bool) *vault.Store {
	m.mu.Lock()
	defer m.mu.Unlock()
	ov := m.open[rec.ID]
	if ov == nil {
		return nil
	}
	u := ov.sess[sid]
	if u == nil {
		return nil
	}
	now := m.now()
	if m.expired(rec, u, now) {
		delete(ov.sess, sid)
		m.closeIfIdleLocked(rec.ID)
		return nil
	}
	if touch {
		u.last = now
	}
	return ov.store
}

func (m *vaultMgr) closeIfIdleLocked(id int64) {
	ov := m.open[id]
	if ov != nil && len(ov.sess) == 0 && ov.holds == 0 {
		ov.store.Close()
		delete(m.open, id)
	}
}

// addSession registers an unlock of the vault for a session, opening the store with dek (the
// manager takes ownership of dek) when no other session has it open.
func (m *vaultMgr) addSession(rec *vaultRec, sid string, uid int64, dek *vault.Key) error {
	m.mu.Lock()
	ov := m.open[rec.ID]
	if ov == nil {
		m.mu.Unlock()
		// Loading decrypts headers; do it without holding the manager lock.
		abs, aerr := m.s.vaultAbs(rec)
		if aerr != nil {
			dek.Zero()
			return aerr
		}
		st, err := vault.Open(abs, rec.UID, dek)
		if err != nil {
			dek.Zero()
			return err
		}
		m.mu.Lock()
		if ov = m.open[rec.ID]; ov == nil {
			ov = &openVault{store: st, sess: map[string]*unlockInfo{}}
			m.open[rec.ID] = ov
		} else {
			st.Close() // lost the race
		}
	} else {
		dek.Zero()
	}
	now := m.now()
	ov.sess[sid] = &unlockInfo{userID: uid, at: now, last: now}
	m.mu.Unlock()
	return nil
}

func (m *vaultMgr) lock(id int64, sid string) {
	m.mu.Lock()
	defer m.mu.Unlock()
	if ov := m.open[id]; ov != nil {
		delete(ov.sess, sid)
		m.closeIfIdleLocked(id)
	}
}

// lockOthers drops every unlock of a vault except the one of keep.
func (m *vaultMgr) lockOthers(id int64, keep string) {
	m.mu.Lock()
	defer m.mu.Unlock()
	if ov := m.open[id]; ov != nil {
		for sid := range ov.sess {
			if sid != keep {
				delete(ov.sess, sid)
			}
		}
		m.closeIfIdleLocked(id)
	}
}

// lockSessions locks everything unlocked by the given sessions.
func (m *vaultMgr) lockSessions(sids ...string) {
	m.mu.Lock()
	defer m.mu.Unlock()
	for id, ov := range m.open {
		for _, sid := range sids {
			delete(ov.sess, sid)
		}
		m.closeIfIdleLocked(id)
	}
}

// lockUser locks everything any session of the user has unlocked.
func (m *vaultMgr) lockUser(uid int64) {
	m.mu.Lock()
	defer m.mu.Unlock()
	for id, ov := range m.open {
		for sid, u := range ov.sess {
			if u.userID == uid {
				delete(ov.sess, sid)
			}
		}
		m.closeIfIdleLocked(id)
	}
}

// lockVaultAll forces a vault closed regardless of holds (delete/decrypt finalization).
func (m *vaultMgr) forceClose(id int64) {
	m.mu.Lock()
	defer m.mu.Unlock()
	if ov := m.open[id]; ov != nil {
		ov.store.Close()
		delete(m.open, id)
	}
}

// hold keeps a vault's store open for background work; the returned release must be called.
func (m *vaultMgr) hold(id int64) (*vault.Store, func()) {
	m.mu.Lock()
	defer m.mu.Unlock()
	ov := m.open[id]
	if ov == nil {
		return nil, func() {}
	}
	ov.holds++
	return ov.store, func() {
		m.mu.Lock()
		defer m.mu.Unlock()
		ov.holds--
		m.closeIfIdleLocked(id)
	}
}

// vaultWorking keeps the vault open for a request that may run longer than the idle limit: the unlock
// of sid does not run out meanwhile, and a vault locked in the middle closes only at the end
// instead of failing every remaining file. The returned release must be called.
func (s *Server) vaultWorking(r *http.Request, rec *vaultRec) (*vault.Store, func(), error) {
	sid := getReq(r).Session.ID
	st, release := s.vaults.hold(rec.ID)
	if st == nil {
		return nil, nil, errVaultLocked(rec.ID)
	}
	stop, stopped := make(chan struct{}), make(chan struct{})
	go func() {
		defer close(stopped)
		t := time.NewTicker(20 * time.Second)
		defer t.Stop()
		for {
			select {
			case <-stop:
				return
			case <-t.C:
				s.vaults.storeFor(rec, sid, true)
			}
		}
	}()
	return st, func() {
		close(stop)
		<-stopped
		s.vaults.storeFor(rec, sid, true)
		release()
	}, nil
}

// sweep locks expired unlocks and unlocks whose session no longer exists. Called by the janitor.
func (m *vaultMgr) sweep() {
	m.mu.Lock()
	ids := map[string]bool{}
	for _, ov := range m.open {
		for sid := range ov.sess {
			ids[sid] = true
		}
	}
	m.mu.Unlock()
	alive := map[string]bool{}
	if len(ids) > 0 {
		args := make([]any, 0, len(ids)+1)
		args = append(args, time.Now().Unix())
		ph := ""
		for sid := range ids {
			args = append(args, sid)
			ph += ",?"
		}
		rows, err := m.s.DB.R.QueryContext(context.Background(), `SELECT s.id FROM sessions s JOIN users u ON u.id=s.user_id WHERE u.disabled=0 AND s.expires_at > ? AND s.id IN (`+ph[1:]+`)`, args...)
		if err != nil {
			return // keep state on DB trouble; the next sweep retries
		}
		for rows.Next() {
			var id string
			if rows.Scan(&id) == nil {
				alive[id] = true
			}
		}
		rows.Close()
	}
	m.mu.Lock()
	defer m.mu.Unlock()
	now := m.now()
	for id, ov := range m.open {
		rec := m.recs[id]
		for sid, u := range ov.sess {
			if !alive[sid] || rec == nil || m.expired(rec, u, now) {
				delete(ov.sess, sid)
			}
		}
		m.closeIfIdleLocked(id)
	}
	for id, j := range m.jobs {
		if j.Done && now.Sub(j.DoneAt) > 10*time.Minute {
			delete(m.jobs, id)
		}
	}
}

func (m *vaultMgr) janitor() {
	t := time.NewTicker(5 * time.Second)
	defer t.Stop()
	for {
		select {
		case <-m.s.Quit:
			m.mu.Lock()
			for id, ov := range m.open {
				ov.store.Close()
				delete(m.open, id)
			}
			m.mu.Unlock()
			return
		case <-t.C:
			m.sweep()
		}
	}
}

// ---- jobs ----

func (m *vaultMgr) job(id int64) *vaultJob {
	m.mu.Lock()
	defer m.mu.Unlock()
	if j := m.jobs[id]; j != nil {
		c := *j
		return &c
	}
	return nil
}

func (m *vaultMgr) busy(id int64) bool {
	m.mu.Lock()
	defer m.mu.Unlock()
	j := m.jobs[id]
	return j != nil && !j.Done
}

// beginJob registers a running job; false when one is already running.
func (m *vaultMgr) beginJob(id int64, typ string) bool {
	m.mu.Lock()
	defer m.mu.Unlock()
	if j := m.jobs[id]; j != nil && !j.Done {
		return false
	}
	m.jobs[id] = &vaultJob{Type: typ}
	return true
}

func (m *vaultMgr) setProgress(id int64, p float64) {
	m.mu.Lock()
	defer m.mu.Unlock()
	if j := m.jobs[id]; j != nil {
		j.Progress = p
	}
}

func (m *vaultMgr) endJob(id int64, errMsg string) {
	m.mu.Lock()
	defer m.mu.Unlock()
	if j := m.jobs[id]; j != nil {
		j.Done, j.Err, j.DoneAt = true, errMsg, m.now()
		if errMsg == "" {
			j.Progress = 1
		}
	}
}

func (m *vaultMgr) descLock(id int64) *sync.Mutex {
	m.mu.Lock()
	defer m.mu.Unlock()
	l := m.descMu[id]
	if l == nil {
		l = &sync.Mutex{}
		m.descMu[id] = l
	}
	return l
}

// ---- request helpers ----

// vaultFor loads a vault of the caller; anyone else (including admins) gets 404.
func (s *Server) vaultFor(r *http.Request) (*vaultRec, error) {
	id, err := strconv.ParseInt(chi.URLParam(r, "id"), 10, 64)
	if err != nil || id <= 0 {
		return nil, errNotFound()
	}
	rec := s.vaults.get(id)
	if rec == nil || rec.OwnerID != getReq(r).User.ID {
		return nil, errNotFound()
	}
	return rec, nil
}

// vaultOpen returns the store of a vault unlocked by the caller's session (423 otherwise).
func (s *Server) vaultOpen(r *http.Request, rec *vaultRec) (*vault.Store, error) {
	st := s.vaults.storeFor(rec, getReq(r).Session.ID, true)
	if st == nil {
		return nil, errVaultLocked(rec.ID)
	}
	return st, nil
}

// vaultOpenW is vaultOpen for mutating requests (409 while a job runs).
func (s *Server) vaultOpenW(r *http.Request, rec *vaultRec) (*vault.Store, error) {
	st, err := s.vaultOpen(r, rec)
	if err != nil {
		return nil, err
	}
	if s.vaults.busy(rec.ID) {
		return nil, errVaultBusy()
	}
	return st, nil
}

// vaultVirtualPath is the caller-visible path of the vault root.
func (s *Server) vaultVirtualPath(u *auth.User, rec *vaultRec) string {
	pr := "users/" + u.Username
	return "/personal" + strings.TrimPrefix(rec.Path, pr)
}

// Secret kinds with independent lockout counters: failed password guesses must not lock
// out the (high entropy) device key or recovery key of the same vault, and vice versa.
const (
	secretPassword = "password"
	secretRecovery = "recovery"
	secretDevice   = "device"
)

// secretKind classifies the secret supplied in a request.
func secretKind(in vaultSecret) string {
	switch {
	case in.Password != "":
		return secretPassword
	case in.RecoveryKey != "":
		return secretRecovery
	case in.DeviceID != "" && in.DeviceKey != "":
		return secretDevice
	}
	return secretPassword
}

// vaultSecretGate enforces rate limits and lockout for operations that check a secret of the
// given kind. The returned function must be called with the outcome of the check.
func (s *Server) vaultSecretGate(r *http.Request, rec *vaultRec, kind string) (func(ok bool), error) {
	m := s.vaults
	rq := getReq(r)
	vkey := "v:" + strconv.FormatInt(rec.ID, 10) + ":" + kind
	ikey := kind + "|" + ipKey(rq.IP)
	if l, d := m.lockIP.Locked(ikey); l {
		return nil, errTooMany(d)
	}
	if l, d := m.lockVault.Locked(vkey); l {
		return nil, errTooMany(d)
	}
	if ok, d := m.rlIP.Allow(ikey); !ok {
		return nil, errTooMany(d)
	}
	if ok, d := m.rlVault.Allow(vkey); !ok {
		return nil, errTooMany(d)
	}
	return func(ok bool) {
		if ok {
			m.lockVault.Reset(vkey)
			return
		}
		m.lockIP.Fail(ikey)
		if m.lockVault.Fail(vkey) {
			s.Log.Warn("vault unlock locked out", "vault", rec.ID, "kind", kind)
		}
		s.Audit.Log(rq.User.ID, rq.actor(), rq.IP, "vault_unlock_failed", "vault:"+strconv.FormatInt(rec.ID, 10), kind)
	}, nil
}

// derive limits concurrent Argon2id runs (each uses a lot of memory).
func (m *vaultMgr) derive(ctx context.Context, fn func()) error {
	select {
	case m.kdfSem <- struct{}{}:
		defer func() { <-m.kdfSem }()
		fn()
		return nil
	case <-ctx.Done():
		return ctx.Err()
	}
}

// readDescriptor loads the descriptor. The vault id must match the registry. When strict is
// set (password based operations) the KDF parameters must also match the registry copy, so a
// weakened or swapped descriptor is refused; recovery key and device key operations never
// depend on that copy. A descriptor that already carries the pending parameters of an
// interrupted password change is accepted and the change is committed.
func (s *Server) readDescriptor(rec *vaultRec, strict bool) (*vault.Descriptor, error) {
	abs, aerr := s.vaultAbs(rec)
	if aerr != nil {
		return nil, &apiError{Status: 500, Code: "vault_unavailable", Msg: "vault directory unavailable"}
	}
	d, err := vault.ReadDescriptor(abs)
	if err != nil {
		return nil, &apiError{Status: 500, Code: "vault_unavailable", Msg: "vault descriptor missing or unreadable"}
	}
	if d.ID != rec.UID {
		s.Log.Error("vault descriptor does not match the registry", "vault", rec.ID)
		return nil, &apiError{Status: 500, Code: "vault_unavailable", Msg: "vault descriptor does not match its registry entry"}
	}
	if !d.KDF.Same(rec.KDF) {
		if rec.KDFPending != nil && d.KDF.Same(*rec.KDFPending) {
			s.commitKDF(rec.ID, d.KDF) // the interrupted password change did reach the descriptor
		} else if strict {
			s.Log.Error("vault KDF parameters do not match the registry (run: vault resync)", "vault", rec.ID)
			return nil, &apiError{Status: 500, Code: "vault_unavailable", Msg: "vault descriptor does not match its registry entry"}
		}
	}
	return d, nil
}

// commitKDF stores confirmed KDF parameters and clears any pending record.
func (s *Server) commitKDF(id int64, k vault.KDFParams) error {
	kj, _ := json.Marshal(k)
	_, err := s.DB.W.ExecContext(context.Background(), `UPDATE vaults SET kdf=?, kdf_pending=NULL, updated_at=? WHERE id=?`, string(kj), time.Now().Unix(), id)
	s.vaults.reload()
	return err
}

// unwrapSecret derives the DEK from a password, recovery key or device key of the request.
type vaultSecret struct {
	Password    string `json:"password"`
	RecoveryKey string `json:"recoveryKey"`
	DeviceID    string `json:"deviceId"`
	DeviceKey   string `json:"deviceKey"`
	PIN         string `json:"pin"` // of a PIN device
}

func (s *Server) unwrapSecret(ctx context.Context, d *vault.Descriptor, in vaultSecret) (*vault.Key, string, error) {
	var (
		k   *vault.Key
		err error
		how string
	)
	run := func(fn func()) error { return s.vaults.derive(ctx, fn) }
	switch {
	case in.Password != "":
		if len(in.Password) > vaultMaxPassword {
			return nil, "", errBadSecret()
		}
		how = "password"
		if e := run(func() { k, err = d.UnlockPassword(in.Password) }); e != nil {
			return nil, "", e
		}
	case in.RecoveryKey != "":
		how = "recovery"
		k, err = d.UnlockRecovery(in.RecoveryKey)
	case in.DeviceID != "" && in.DeviceKey != "":
		how = "device"
		k, err = d.UnlockDevice(in.DeviceID, in.DeviceKey, in.PIN)
	default:
		return nil, "", errBad("password, recoveryKey or deviceId+deviceKey required")
	}
	if err != nil || k == nil {
		return nil, how, errBadSecret()
	}
	return k, how, nil
}

func (s *Server) vaultAudit(r *http.Request, action string, rec *vaultRec) {
	rq := getReq(r)
	s.Audit.Log(rq.User.ID, rq.actor(), rq.IP, action, "vault:"+strconv.FormatInt(rec.ID, 10), "")
}

// vaultAbs resolves the verified absolute directory of a vault.
func (s *Server) vaultAbs(rec *vaultRec) (string, error) {
	root, ok := vfs.RootOfReal(rec.Path)
	if !ok {
		return "", errNotFound()
	}
	return s.Res.Abs(rec.Path, root)
}

// copyCtx copies with cancellation checks between buffers.
func copyCtx(ctx context.Context, dst io.Writer, src io.Reader) (int64, error) {
	buf := make([]byte, 256<<10)
	var n int64
	for {
		if err := ctx.Err(); err != nil {
			return n, err
		}
		k, err := src.Read(buf)
		if k > 0 {
			if _, werr := dst.Write(buf[:k]); werr != nil {
				return n, werr
			}
			n += int64(k)
		}
		if err == io.EOF {
			return n, nil
		}
		if err != nil {
			return n, err
		}
	}
}
