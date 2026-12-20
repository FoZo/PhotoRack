package faces

import (
	"context"
	"crypto/sha1"
	"database/sql"
	"encoding/hex"
	"errors"
	"fmt"
	"io"
	"log/slog"
	"math"
	"os"
	"sort"
	"strings"
	"sync"
	"sync/atomic"
	"time"

	"photorack/internal/db"
	"photorack/internal/load"
)

// ErrNotFound is returned for unknown or unusable ids.
var ErrNotFound = errors.New("not found")

// MinScore is the lowest detector confidence of a face that is grouped automatically.
const MinScore = 0.85

// MediaRef is what the detection job needs to know about a media row.
type MediaRef struct {
	ID         int64
	FP         string
	Path       string // real path relative to the data directory
	Ext        string
	Category   string
	DurationMs int64
}

// Service is the faces feature. A nil *Service means the feature is disabled.
type Service struct {
	DB         *db.DB
	Client     *Client
	Log        *slog.Logger
	StateDir   string
	Threshold  float32
	MinCluster int
	// MinPx is the smallest face (pixels, square root of the area) that is grouped automatically.
	MinPx   float32
	Workers int
	// Load limits detection like the other background work (nil = Workers, always).
	Load *load.Governor

	// Thumb returns the path of a thumbnail ("md") of the media item, generating it if needed.
	Thumb func(ctx context.Context, m MediaRef, size string) (string, error)
	// Frame writes the frame at atMs of a video to out (WebP, thumbnail "md" size). Videos are
	// searched for faces only with it set and the admin setting on (see KVVideos).
	Frame func(ctx context.Context, m MediaRef, atMs int64, out string) error
	// Magick is the ImageMagick binary used for face crops.
	Magick string
	// Access returns the SQL condition (alias m, over the media table) selecting the media
	// the user can access, plus its args. It is the single hook into the permission system.
	Access func(ctx context.Context, userID int64) (string, []any, error)

	wake      chan struct{}
	userMu    sync.Map // userID -> *sync.Mutex
	bgCluster sync.Map // userID -> struct{}: a background pass of ClusterForRequest runs
	manualGen sync.Map // userID -> *atomic.Int64, see manualCount

	// OnNewPeople is told how many new people a clustering pass found for the user (not on the
	// first pass, nor when everything is grouped again for a new model). May be nil.
	OnNewPeople func(userID int64, n int)

	reachMu   sync.Mutex
	reachAt   time.Time
	reachable bool
	model     string // recognition model of the ML service, "" = not known yet
	cropSem   chan struct{}

	protoCache map[int64]protoCache // userID -> prototypes of the people (see similar.go), guarded by protoMu
}

// Init prepares internal channels; call before Run.
func (s *Service) Init() {
	s.wake = make(chan struct{}, 1)
	s.cropSem = make(chan struct{}, 2)
	os.RemoveAll(s.frameDir()) // frames left over by a stop in the middle of a video
	if s.Workers < 1 {
		s.Workers = 1
	}
}

// Wake nudges the detection loop (new media may be pending).
func (s *Service) Wake() {
	if s == nil || s.wake == nil {
		return
	}
	select {
	case s.wake <- struct{}{}:
	default:
	}
}

func (s *Service) sleep(ctx context.Context, d time.Duration) bool {
	t := time.NewTimer(d)
	defer t.Stop()
	select {
	case <-ctx.Done():
		return false
	case <-t.C:
	case <-s.wake:
	}
	return true
}

// ---- detection job ----

// pendingWhere selects the images (alias m, scans s) to detect: new or changed ones, and, once the
// ML service's model is known, the images with faces that were recognized with another model.
// With videos set the videos count as well.
func pendingWhere(model string, videos bool) (string, []any) {
	vid := ""
	if videos {
		vid = ` OR m.category='video'`
	}
	w := `m.meta_state<>0 AND (m.category='image' OR (m.category='raw' AND NOT EXISTS
	(SELECT 1 FROM media j WHERE j.dir=m.dir AND j.stem=m.stem AND j.category='image'))` + vid + `)
	AND (s.media_id IS NULL OR s.fp<>m.fp`
	if model == "" {
		return w + `)`, nil
	}
	return w + ` OR (s.state=1 AND s.face_count>0 AND s.model<>?))`, []any{model}
}

// pendingWhere selects the media to detect, the videos included while the admin setting is on.
func (s *Service) pendingWhere(ctx context.Context, model string) (string, []any) {
	return pendingWhere(model, s.Frame != nil && s.VideosOn(ctx))
}

// Queue returns the number of images waiting for detection.
func (s *Service) Queue(ctx context.Context) int {
	var n int
	w, args := s.pendingWhere(ctx, s.Model(ctx))
	s.DB.R.QueryRowContext(ctx, `SELECT COUNT(*) FROM media m LEFT JOIN face_scans s ON s.media_id=m.id WHERE `+w, args...).Scan(&n)
	return n
}

// health asks the ML service (at most every 10 seconds) whether it answers and which model it uses.
func (s *Service) health(ctx context.Context) (bool, string) {
	s.reachMu.Lock()
	defer s.reachMu.Unlock()
	if s.Client != nil && time.Since(s.reachAt) > 10*time.Second {
		ok, model := s.Client.Health(ctx)
		s.reachable, s.reachAt = ok, time.Now()
		if model != "" {
			s.model = model
		}
	}
	return s.reachable, s.model
}

// Model returns the ML service's recognition model as last seen by the detection loop ("" while
// it has not answered yet). It never waits for the service.
func (s *Service) Model(ctx context.Context) string {
	s.reachMu.Lock()
	defer s.reachMu.Unlock()
	return s.model
}

func (s *Service) setModel(m string) {
	s.reachMu.Lock()
	s.model = m
	s.reachMu.Unlock()
}

// Status returns the numbers for /admin/status.
func (s *Service) Status(ctx context.Context) (reachable bool, model string, detected, queue int) {
	reachable, model = s.health(ctx)
	s.DB.R.QueryRowContext(ctx, `SELECT COUNT(*) FROM face_scans WHERE state=1`).Scan(&detected)
	return reachable, model, detected, s.Queue(ctx)
}

// Reindex queues every image for re-detection. Existing faces are kept until the new
// detection replaces them (matching boxes keep their ids and manual assignments).
func (s *Service) Reindex(ctx context.Context) error {
	if _, err := s.DB.W.ExecContext(ctx, `DELETE FROM face_scans`); err != nil {
		return err
	}
	s.Wake()
	return nil
}

// Run executes the detection loop and the lazy clustering loop until ctx is cancelled.
func (s *Service) Run(ctx context.Context) {
	var wg sync.WaitGroup
	wg.Add(2)
	go func() { defer wg.Done(); s.detectLoop(ctx) }()
	go func() { defer wg.Done(); s.clusterLoop(ctx) }()
	wg.Wait()
}

func (s *Service) detectLoop(ctx context.Context) {
	ctx = load.Background(ctx)
	lastSweep := time.Now()
	for ctx.Err() == nil {
		if !s.Load.Wait(ctx) {
			return
		}
		if time.Since(lastSweep) > time.Hour {
			s.SweepCrops(ctx)
			lastSweep = time.Now()
		}
		if s.Client.Open() {
			if !s.sleep(ctx, 15*time.Second) {
				return
			}
			continue
		}
		s.health(ctx) // notices a changed model (the images with faces are then scanned again)
		batch := s.pending(ctx, 16)
		if len(batch) == 0 {
			if !s.sleep(ctx, 20*time.Second) {
				return
			}
			continue
		}
		var wg sync.WaitGroup
		workers := s.Workers
		if s.Load != nil {
			workers = max(1, min(2, s.Load.Workers())) // the ML service has its own worker count
		}
		sem := make(chan struct{}, workers)
		var failed bool
		var mu sync.Mutex
		for _, ref := range batch {
			sem <- struct{}{}
			wg.Add(1)
			go func(ref MediaRef) {
				defer wg.Done()
				defer func() { <-sem }()
				if err := s.processOne(ctx, ref); err != nil && ctx.Err() == nil {
					s.Log.Warn("face detection failed", "media", ref.ID, "err", err)
					mu.Lock()
					failed = true
					mu.Unlock()
				}
			}(ref)
		}
		wg.Wait()
		if failed {
			// Transient problem (ML service down or busy): back off instead of spinning.
			if !s.sleep(ctx, 10*time.Second) {
				return
			}
			continue
		}
		// Low priority: breathe between batches so thumbnails and scans are not starved.
		select {
		case <-ctx.Done():
			return
		case <-time.After(200 * time.Millisecond):
		}
	}
}

func (s *Service) pending(ctx context.Context, n int) []MediaRef {
	w, args := s.pendingWhere(ctx, s.Model(ctx))
	rows, err := s.DB.R.QueryContext(ctx, `SELECT m.id,m.fp,m.path,m.ext,m.category,COALESCE(m.duration_ms,0) FROM media m
		LEFT JOIN face_scans s ON s.media_id=m.id WHERE `+w+` ORDER BY m.id LIMIT ?`, append(args, n)...)
	if err != nil {
		return nil
	}
	defer rows.Close()
	var out []MediaRef
	for rows.Next() {
		var r MediaRef
		if rows.Scan(&r.ID, &r.FP, &r.Path, &r.Ext, &r.Category, &r.DurationMs) == nil {
			out = append(out, r)
		}
	}
	return out
}

const maxImageBytes = 20 << 20

// processOne detects the faces of one media item. A returned error means "try again later".
func (s *Service) processOne(ctx context.Context, ref MediaRef) error {
	if ref.Category == "video" {
		return s.processVideo(ctx, ref)
	}
	thumb, err := s.Thumb(ctx, ref, "md")
	if err != nil {
		if ctx.Err() != nil {
			return ctx.Err()
		}
		// No thumbnail can be made: this file has no usable image. Do not retry until it changes.
		return s.markScan(ctx, ref, 2, 0)
	}
	f, err := os.Open(thumb)
	if err != nil {
		return err
	}
	data, err := io.ReadAll(io.LimitReader(f, maxImageBytes+1))
	f.Close()
	if err != nil {
		return err
	}
	if len(data) > maxImageBytes {
		return s.markScan(ctx, ref, 2, 0)
	}
	found, model, err := s.Client.Detect(ctx, data)
	if err != nil {
		var perm *PermanentError
		if errors.As(err, &perm) {
			s.Log.Debug("image rejected by ml service", "media", ref.ID, "err", err)
			return s.markScan(ctx, ref, 2, 0)
		}
		return err
	}
	s.setModel(model)
	return s.storeFaces(ctx, ref, found, nil, model)
}

func (s *Service) markScan(ctx context.Context, ref MediaRef, state, n int) error {
	_, err := s.DB.W.ExecContext(ctx, `INSERT INTO face_scans(media_id,fp,state,face_count,scanned_at)
		SELECT id,?,?,?,? FROM media WHERE id=? AND fp=?
		ON CONFLICT(media_id) DO UPDATE SET fp=excluded.fp,state=excluded.state,face_count=excluded.face_count,scanned_at=excluded.scanned_at`,
		ref.FP, state, n, time.Now().Unix(), ref.ID, ref.FP)
	return err
}

func iou(ax, ay, aw, ah, bx, by, bw, bh float64) float64 {
	x0, y0 := max(ax, bx), max(ay, by)
	x1, y1 := min(ax+aw, bx+bw), min(ay+ah, by+bh)
	if x1 <= x0 || y1 <= y0 {
		return 0
	}
	inter := (x1 - x0) * (y1 - y0)
	return inter / (aw*ah + bw*bh - inter)
}

func encodeLandmarks(l []float64) any {
	if len(l) != 10 {
		return nil
	}
	f := make([]float32, 10)
	for i, v := range l {
		f[i] = float32(v)
	}
	return EncodeVec(f)
}

// storeFaces replaces the faces of a media item, keeping the id (and so the assignment) of a face
// found again at the same place. frames holds the moment of each face's frame for a video (nil
// for photos): a face is the same again only in the same frame.
func (s *Service) storeFaces(ctx context.Context, ref MediaRef, found []DetectedFace, frames []int64, model string) error {
	return s.DB.Tx(ctx, func(tx *sql.Tx) error {
		var cur string
		if err := tx.QueryRowContext(ctx, `SELECT fp FROM media WHERE id=?`, ref.ID).Scan(&cur); err != nil || cur != ref.FP {
			return nil // vanished or changed meanwhile; the next pass handles it
		}
		type old struct {
			id         int64
			x, y, w, h float64
			frame      sql.NullInt64
			used       bool
		}
		var olds []*old
		rows, err := tx.QueryContext(ctx, `SELECT id,x,y,w,h,frame_ms FROM faces WHERE media_id=?`, ref.ID)
		if err != nil {
			return err
		}
		for rows.Next() {
			o := &old{}
			if err := rows.Scan(&o.id, &o.x, &o.y, &o.w, &o.h, &o.frame); err != nil {
				rows.Close()
				return err
			}
			olds = append(olds, o)
		}
		rows.Close()
		changed := len(olds) > 0 || len(found) > 0
		for i, d := range found {
			var frame sql.NullInt64
			if frames != nil {
				frame = sql.NullInt64{Int64: frames[i], Valid: true}
			}
			var match *old
			best := 0.5
			for _, o := range olds {
				if o.used || o.frame != frame {
					continue
				}
				if v := iou(o.x, o.y, o.w, o.h, d.Box[0], d.Box[1], d.Box[2], d.Box[3]); v >= best {
					match, best = o, v
				}
			}
			if match != nil {
				match.used = true
				if _, err := tx.ExecContext(ctx, `UPDATE faces SET fp=?,x=?,y=?,w=?,h=?,score=?,landmarks=?,embedding=?,model=?,frame_ms=? WHERE id=?`,
					ref.FP, d.Box[0], d.Box[1], d.Box[2], d.Box[3], d.Score, encodeLandmarks(d.Landmarks), EncodeVec(d.Embedding), model, frame, match.id); err != nil {
					return err
				}
				continue
			}
			if _, err := tx.ExecContext(ctx, `INSERT INTO faces(media_id,fp,x,y,w,h,score,landmarks,embedding,model,frame_ms) VALUES(?,?,?,?,?,?,?,?,?,?,?)`,
				ref.ID, ref.FP, d.Box[0], d.Box[1], d.Box[2], d.Box[3], d.Score, encodeLandmarks(d.Landmarks), EncodeVec(d.Embedding), model, frame); err != nil {
				return err
			}
		}
		for _, o := range olds {
			if !o.used {
				if _, err := tx.ExecContext(ctx, `DELETE FROM faces WHERE id=?`, o.id); err != nil {
					return err
				}
			}
		}
		if _, err := tx.ExecContext(ctx, `INSERT INTO face_scans(media_id,fp,state,face_count,scanned_at,model) VALUES(?,?,1,?,?,?)
			ON CONFLICT(media_id) DO UPDATE SET fp=excluded.fp,state=1,face_count=excluded.face_count,scanned_at=excluded.scanned_at,model=excluded.model`,
			ref.ID, ref.FP, len(found), time.Now().Unix(), model); err != nil {
			return err
		}
		if changed {
			return markAllDirtyTx(ctx, tx)
		}
		return nil
	})
}

// ---- dirty flags ----

func markAllDirtyTx(ctx context.Context, tx *sql.Tx) error {
	_, err := tx.ExecContext(ctx, `INSERT INTO face_user_state(user_id,dirty,gen) SELECT id,1,1 FROM users WHERE true
		ON CONFLICT(user_id) DO UPDATE SET dirty=1, gen=gen+1`)
	return err
}

// MarkAllDirty flags every user for lazy re-clustering.
func (s *Service) MarkAllDirty(ctx context.Context) error {
	if s == nil {
		return nil
	}
	return s.DB.Tx(ctx, func(tx *sql.Tx) error { return markAllDirtyTx(ctx, tx) })
}

// MarkUserDirty flags users whose accessible media set changed (ACL, shares, group
// membership) for lazy re-clustering. Safe to call on a nil Service and for unknown ids.
func (s *Service) MarkUserDirty(ctx context.Context, userIDs ...int64) {
	if s == nil {
		return
	}
	for _, id := range userIDs {
		s.DB.W.ExecContext(ctx, `INSERT INTO face_user_state(user_id,dirty,gen) SELECT id,1,1 FROM users WHERE id=?
			ON CONFLICT(user_id) DO UPDATE SET dirty=1, gen=gen+1`, id)
	}
}

func (s *Service) lockUser(id int64) func() {
	v, _ := s.userMu.LoadOrStore(id, &sync.Mutex{})
	m := v.(*sync.Mutex)
	m.Lock()
	return m.Unlock
}

func accessSig(cond string, args []any) string {
	h := sha1.New()
	fmt.Fprint(h, cond)
	for _, a := range args {
		fmt.Fprintf(h, "|%v", a)
	}
	return hex.EncodeToString(h.Sum(nil))
}

// EnsureClustered re-clusters the user's faces when they are flagged dirty or when the
// accessible set differs from the one used last time (so permission changes are picked up
// even when nobody called MarkUserDirty).
func (s *Service) EnsureClustered(ctx context.Context, userID int64) error {
	cond, args, err := s.Access(ctx, userID)
	if err != nil {
		return err
	}
	// The clustering rules are part of the signature: changing them (or this program's rules,
	// "v4": faces compared with the person around the same date) groups everybody's faces again.
	model := s.Model(ctx)
	if s.recognizing(ctx, model) {
		// The people stay as they are until every face has the new model. Checked first and
		// cheaply: while the faces are recognized again every stored image flags the users, and
		// this runs on every request of the people pages.
		return nil
	}
	sig := s.clusterSig(cond, args, model)
	var dirty int
	var gen int64
	var last, lastModel string
	err = s.DB.R.QueryRowContext(ctx, `SELECT dirty,gen,access_sig,model FROM face_user_state WHERE user_id=?`, userID).Scan(&dirty, &gen, &last, &lastModel)
	if err == nil && dirty == 0 && last == sig {
		return nil
	}
	if err != nil && err != sql.ErrNoRows {
		return err
	}
	unlock := s.lockUser(userID)
	defer unlock()
	// Re-read under the lock: another goroutine may just have finished.
	err = s.DB.R.QueryRowContext(ctx, `SELECT dirty,gen,access_sig,model FROM face_user_state WHERE user_id=?`, userID).Scan(&dirty, &gen, &last, &lastModel)
	if err == nil && dirty == 0 && last == sig {
		return nil
	}
	if err == sql.ErrNoRows {
		gen, lastModel = 0, ""
	}
	used, err := s.recluster(ctx, userID, cond, args, model, lastModel, s.manualCount(userID).Load())
	if err == errRecognizing {
		return nil // the people stay as they are until every face has the new model
	}
	if err == errStale {
		return nil // the user stays flagged: the next pass starts from what they did
	}
	if err != nil {
		return err
	}
	_, err = s.DB.W.ExecContext(ctx, `INSERT INTO face_user_state(user_id,dirty,gen,access_sig,clustered_at,model) SELECT id,0,?,?,?,? FROM users WHERE id=?
		ON CONFLICT(user_id) DO UPDATE SET dirty=CASE WHEN gen=? THEN 0 ELSE 1 END, access_sig=excluded.access_sig, clustered_at=excluded.clustered_at, model=excluded.model`,
		gen, sig, time.Now().Unix(), used, userID, gen)
	return err
}

// clusterSig: what a clustering pass depends on besides the faces: the media the user can
// read, the clustering rules (changing them, or this program's rules, "v4": faces compared with
// the person around the same date, groups everybody's faces again) and the model.
func (s *Service) clusterSig(cond string, args []any, model string) string {
	return accessSig(cond, args) + fmt.Sprintf("|v4|t=%.3f|c=%d|px=%.0f|m=%s", s.Threshold, s.MinCluster, s.MinPx, model)
}

// ClusterForRequest is EnsureClustered for the people pages. The request waits for the pass
// only when the user was never grouped or what they can read (or the rules) changed, so that
// the people of newly readable photos appear at once. When the user is only flagged (a merge,
// rename, hide or new faces) the pass runs in the background and the request shows the people
// as they are: a pass over tens of thousands of faces takes long, the change is already in the
// people, and waiting for it made the page hang after every merge.
func (s *Service) ClusterForRequest(ctx context.Context, userID int64) error {
	cond, args, err := s.Access(ctx, userID)
	if err != nil {
		return err
	}
	var at sql.NullInt64
	var last string
	err = s.DB.R.QueryRowContext(ctx, `SELECT clustered_at,access_sig FROM face_user_state WHERE user_id=?`, userID).Scan(&at, &last)
	if err != nil && err != sql.ErrNoRows {
		return err
	}
	if !at.Valid || last != s.clusterSig(cond, args, s.Model(ctx)) {
		return s.EnsureClustered(ctx, userID)
	}
	if _, running := s.bgCluster.LoadOrStore(userID, struct{}{}); running {
		return nil
	}
	go func() {
		defer s.bgCluster.Delete(userID)
		bg, cancel := context.WithTimeout(context.WithoutCancel(ctx), 30*time.Minute)
		defer cancel()
		if err := s.EnsureClustered(bg, userID); err != nil {
			s.Log.Warn("face clustering failed", "user", userID, "err", err)
		}
	}()
	return nil
}

// recognizing reports whether images with faces still wait to be recognized with model (after
// the ML service changed its model). It stops at the first one, so it stays fast.
func (s *Service) recognizing(ctx context.Context, model string) bool {
	if model == "" {
		return false
	}
	w, args := s.pendingWhere(ctx, model)
	var one int
	err := s.DB.R.QueryRowContext(ctx, `SELECT 1 FROM face_scans s JOIN media m ON m.id=s.media_id
		WHERE s.state=1 AND s.face_count>0 AND s.model<>? AND `+w+` LIMIT 1`, append([]any{model}, args...)...).Scan(&one)
	return err == nil
}

// errStale: the user changed their people while a clustering pass ran; it writes nothing.
var errStale = errors.New("people changed during clustering")

// manualCount counts the manual changes of the user's people (merge, reassigning a face). A
// clustering pass notes it before reading the people and writes nothing when it moved (see
// recluster). Not the dirty gen: new faces raise that all the time while photos are scanned.
func (s *Service) manualCount(userID int64) *atomic.Int64 {
	v, _ := s.manualGen.LoadOrStore(userID, new(atomic.Int64))
	return v.(*atomic.Int64)
}

// bumpManual is called inside the transaction of a manual change, before it commits: a pass
// whose transaction comes after it then sees the new count.
func (s *Service) bumpManual(userID int64) error {
	s.manualCount(userID).Add(1)
	return nil
}

// errRecognizing: the faces are being recognized again with a new model; clustering waits.
var errRecognizing = errors.New("faces are being recognized with a new model")

func (s *Service) clusterLoop(ctx context.Context) {
	lastRun := time.Time{}
	for {
		select {
		case <-ctx.Done():
			return
		case <-time.After(30 * time.Second):
		}
		// While a big detection backlog is processed, cluster at most every 10 minutes.
		if s.Queue(ctx) > 0 && time.Since(lastRun) < 10*time.Minute {
			continue
		}
		lastRun = time.Now()
		rows, err := s.DB.R.QueryContext(ctx, `SELECT id FROM users WHERE disabled=0`)
		if err != nil {
			continue
		}
		var ids []int64
		for rows.Next() {
			var id int64
			if rows.Scan(&id) == nil {
				ids = append(ids, id)
			}
		}
		rows.Close()
		for _, id := range ids {
			if err := s.EnsureClustered(ctx, id); err != nil && ctx.Err() == nil {
				s.Log.Warn("face clustering failed", "user", id, "err", err)
			}
		}
	}
}

// recluster runs one clustering pass for the user over the faces of the recognition model
// (the ML service's, else the one most faces have) and returns that model. When the faces are
// still being recognized again with a new model it changes nothing (errRecognizing); once they
// all are, the first pass with the new model regroups everything (ClusterInput.Rebuild). Faces
// that keep an old model (their file can no longer be read) are left out.
func (s *Service) recluster(ctx context.Context, userID int64, cond string, args []any, model, lastModel string, manual int64) (string, error) {
	rows, err := s.DB.R.QueryContext(ctx, `SELECT f.id,f.media_id,f.embedding,f.score,f.w*f.h*COALESCE(m.width,0)*COALESCE(m.height,0),f.model,m.taken_at
		FROM faces f JOIN media m ON m.id=f.media_id WHERE `+cond, args...)
	if err != nil {
		return "", err
	}
	var fs []ClusterFace
	var models []string
	count := map[string]int{}
	for rows.Next() {
		var f ClusterFace
		var blob []byte
		var area float64
		var m string
		if err := rows.Scan(&f.ID, &f.MediaID, &blob, &f.Score, &area, &m, &f.Taken); err != nil {
			rows.Close()
			return "", err
		}
		f.Px = float32(math.Sqrt(max(0, area)))
		f.Vec = DecodeVec(blob)
		fs = append(fs, f)
		models = append(models, m)
		count[m]++
	}
	rows.Close()
	if model == "" {
		for m, n := range count {
			if n > count[model] || (n == count[model] && m < model) {
				model = m
			}
		}
	}
	if len(count) > 1 || (len(count) == 1 && count[model] == 0) {
		if s.recognizing(ctx, model) {
			return "", errRecognizing
		}
		cur := fs[:0]
		for i, f := range fs {
			if models[i] == model {
				cur = append(cur, f)
			}
		}
		fs = cur
	}
	in := ClusterInput{Faces: fs, Assigned: map[int64]Assignment{}, Persons: map[int64]struct{}{}, Threshold: s.Threshold, MinCluster: s.MinCluster,
		MinPx: s.MinPx, MinScore: MinScore, Rebuild: lastModel != "" && lastModel != model}
	ar, err := s.DB.R.QueryContext(ctx, `SELECT face_id,person_id,manual FROM face_assign WHERE user_id=?`, userID)
	if err != nil {
		return "", err
	}
	for ar.Next() {
		var fid int64
		var pid sql.NullInt64
		var man int
		if err := ar.Scan(&fid, &pid, &man); err != nil {
			ar.Close()
			return "", err
		}
		in.Assigned[fid] = Assignment{PersonID: pid.Int64, Manual: man != 0}
	}
	ar.Close()
	pr, err := s.DB.R.QueryContext(ctx, `SELECT id FROM people WHERE user_id=?`, userID)
	if err != nil {
		return "", err
	}
	for pr.Next() {
		var id int64
		if err := pr.Scan(&id); err != nil {
			pr.Close()
			return "", err
		}
		in.Persons[id] = struct{}{}
	}
	pr.Close()

	res := Cluster(in)
	score := make(map[int64]float32, len(fs))
	for _, f := range fs {
		score[f.ID] = f.Score
	}
	err = s.DB.Tx(ctx, func(tx *sql.Tx) error {
		// A merge or a reassignment since the people were read: this pass was computed from
		// the people before it and would undo it.
		if s.manualCount(userID).Load() != manual {
			return errStale
		}
		// Drops first: a face taken from one person may join another in the same pass.
		for _, fid := range res.DropAuto {
			if _, err := tx.ExecContext(ctx, `DELETE FROM face_assign WHERE user_id=? AND face_id=? AND manual=0`, userID, fid); err != nil {
				return err
			}
		}
		for fid, pid := range res.Join {
			if _, err := tx.ExecContext(ctx, `INSERT OR IGNORE INTO face_assign(user_id,face_id,person_id,manual) SELECT ?,?,id,0 FROM people WHERE id=? AND user_id=?`,
				userID, fid, pid, userID); err != nil {
				return err
			}
		}
		for _, members := range res.NewPeople {
			best := members[0]
			for _, id := range members {
				if score[id] > score[best] {
					best = id
				}
			}
			r, err := tx.ExecContext(ctx, `INSERT INTO people(user_id,name,hidden,cover_face_id,created_at) VALUES(?, '', 0, ?, ?)`, userID, best, time.Now().Unix())
			if err != nil {
				return err
			}
			pid, _ := r.LastInsertId()
			for _, fid := range members {
				if _, err := tx.ExecContext(ctx, `INSERT OR IGNORE INTO face_assign(user_id,face_id,person_id,manual) VALUES(?,?,?,0)`, userID, fid, pid); err != nil {
					return err
				}
			}
		}
		_, err := tx.ExecContext(ctx, `DELETE FROM people WHERE user_id=? AND name='' AND NOT EXISTS (SELECT 1 FROM face_assign a WHERE a.person_id=people.id)`, userID)
		return err
	})
	if err == nil && len(res.NewPeople) > 0 && !in.Rebuild && s.OnNewPeople != nil {
		// Not on the user's first pass: then everybody is new.
		var at sql.NullInt64
		s.DB.R.QueryRowContext(ctx, `SELECT clustered_at FROM face_user_state WHERE user_id=?`, userID).Scan(&at)
		if at.Valid {
			s.OnNewPeople(userID, len(res.NewPeople))
		}
	}
	return model, err
}

// ---- queries ----

// Person is a person with counts over the media the caller can currently see.
type Person struct {
	ID          int64
	Name        string
	Hidden      bool
	FaceCount   int
	CoverFaceID int64
	CoverFP     string
}

// ListPeople returns the user's people that have at least one face on media matching where
// (SQL over alias m: access scope plus visibility filter). Sorted named first by name, then
// by face count descending.
func (s *Service) ListPeople(ctx context.Context, userID int64, where string, args []any, includeHidden, namedOnly bool) ([]Person, error) {
	all, err := s.collectPeople(ctx, userID, 0, where, args)
	if err != nil {
		return nil, err
	}
	out := all[:0]
	for _, p := range all {
		if (p.Hidden && !includeHidden) || (namedOnly && p.Name == "") {
			continue
		}
		out = append(out, p)
	}
	sort.Slice(out, func(i, j int) bool {
		a, b := out[i], out[j]
		if (a.Name != "") != (b.Name != "") {
			return a.Name != ""
		}
		if a.Name != "" && !strings.EqualFold(a.Name, b.Name) {
			return strings.ToLower(a.Name) < strings.ToLower(b.Name)
		}
		if a.FaceCount != b.FaceCount {
			return a.FaceCount > b.FaceCount
		}
		return a.ID < b.ID
	})
	return out, nil
}

// GetPerson returns one of the user's people (ErrNotFound if it is not theirs). A person
// without visible faces is returned with FaceCount 0.
func (s *Service) GetPerson(ctx context.Context, userID, personID int64, where string, args []any) (*Person, error) {
	var p Person
	var hid int
	var cover sql.NullInt64
	err := s.DB.R.QueryRowContext(ctx, `SELECT id,name,hidden,cover_face_id FROM people WHERE id=? AND user_id=?`, personID, userID).Scan(&p.ID, &p.Name, &hid, &cover)
	if err == sql.ErrNoRows {
		return nil, ErrNotFound
	}
	if err != nil {
		return nil, err
	}
	p.Hidden = hid != 0
	list, err := s.collectPeople(ctx, userID, personID, where, args)
	if err != nil {
		return nil, err
	}
	if len(list) > 0 {
		return &list[0], nil
	}
	return &p, nil
}

func (s *Service) collectPeople(ctx context.Context, userID, only int64, where string, args []any) ([]Person, error) {
	q := `SELECT p.id,p.name,p.hidden,p.cover_face_id,f.id,f.score*f.w*f.h,m.fp
		FROM people p JOIN face_assign a ON a.person_id=p.id AND a.user_id=p.user_id
		JOIN faces f ON f.id=a.face_id JOIN media m ON m.id=f.media_id
		WHERE p.user_id=?`
	qa := []any{userID}
	if only != 0 {
		q += ` AND p.id=?`
		qa = append(qa, only)
	}
	q += ` AND (` + where + `)`
	qa = append(qa, args...)
	rows, err := s.DB.R.QueryContext(ctx, q, qa...)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	type acc struct {
		Person
		stored    int64
		storedFP  string
		bestQ     float64
		bestFace  int64
		bestFP    string
		haveStore bool
	}
	m := map[int64]*acc{}
	var order []int64
	for rows.Next() {
		var id, fid int64
		var name, fp string
		var hid int
		var cover sql.NullInt64
		var quality float64
		if err := rows.Scan(&id, &name, &hid, &cover, &fid, &quality, &fp); err != nil {
			return nil, err
		}
		a := m[id]
		if a == nil {
			a = &acc{Person: Person{ID: id, Name: name, Hidden: hid != 0}, stored: cover.Int64}
			m[id] = a
			order = append(order, id)
		}
		a.FaceCount++
		if quality > a.bestQ || a.bestFace == 0 {
			a.bestQ, a.bestFace, a.bestFP = quality, fid, fp
		}
		if cover.Valid && fid == cover.Int64 {
			a.haveStore, a.storedFP = true, fp
		}
	}
	if err := rows.Err(); err != nil {
		return nil, err
	}
	out := make([]Person, 0, len(order))
	for _, id := range order {
		a := m[id]
		if a.haveStore {
			a.CoverFaceID, a.CoverFP = a.stored, a.storedFP
		} else {
			a.CoverFaceID, a.CoverFP = a.bestFace, a.bestFP
		}
		out = append(out, a.Person)
	}
	return out, nil
}

// PersonMediaClause returns a condition (alias m) matching media with a face assigned to
// the user's person.
func PersonMediaClause(userID, personID int64) (string, []any) {
	return `m.id IN (SELECT f.media_id FROM faces f JOIN face_assign a ON a.face_id=f.id WHERE a.user_id=? AND a.person_id=?)`, []any{userID, personID}
}

// FaceView is a face with the caller's person assignment.
type FaceView struct {
	FaceID     int64
	MediaID    int64
	X, Y, W, H float64
	PersonID   *int64
	PersonName *string
}

// FacesForMedia lists the faces of a media item with the user's assignments. The caller
// must already have verified that the user may access the media.
func (s *Service) FacesForMedia(ctx context.Context, userID, mediaID int64) ([]FaceView, error) {
	rows, err := s.DB.R.QueryContext(ctx, `SELECT f.id,f.media_id,f.x,f.y,f.w,f.h,a.person_id,p.name FROM faces f
		JOIN media m ON m.id=f.media_id AND m.fp=f.fp
		LEFT JOIN face_assign a ON a.face_id=f.id AND a.user_id=?
		LEFT JOIN people p ON p.id=a.person_id AND p.user_id=?
		WHERE f.media_id=? ORDER BY f.x, f.id`, userID, userID, mediaID)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []FaceView{}
	for rows.Next() {
		var v FaceView
		var pid sql.NullInt64
		var pn sql.NullString
		if err := rows.Scan(&v.FaceID, &v.MediaID, &v.X, &v.Y, &v.W, &v.H, &pid, &pn); err != nil {
			return nil, err
		}
		if pid.Valid && pn.Valid {
			id := pid.Int64
			v.PersonID = &id
			name := pn.String
			v.PersonName = &name
		}
		out = append(out, v)
	}
	return out, rows.Err()
}

// FaceMedia returns the media id of a face (ErrNotFound if unknown). The caller must check
// access to that media before using the face.
func (s *Service) FaceMedia(ctx context.Context, faceID int64) (int64, error) {
	var id int64
	err := s.DB.R.QueryRowContext(ctx, `SELECT media_id FROM faces WHERE id=?`, faceID).Scan(&id)
	if err == sql.ErrNoRows {
		return 0, ErrNotFound
	}
	return id, err
}

// ---- manual operations ----

// ValidName normalizes a person name: trimmed, 1..100 runes, no control characters.
// An empty name is allowed (it clears the name).
func ValidName(n string) (string, bool) {
	n = strings.TrimSpace(n)
	if len([]rune(n)) > 100 {
		return "", false
	}
	for _, r := range n {
		if r < 0x20 || r == 0x7f {
			return "", false
		}
	}
	return n, true
}

// PatchPerson updates name/hidden/cover of one of the user's people. coverFaceID must be a
// face assigned to that person.
func (s *Service) PatchPerson(ctx context.Context, userID, personID int64, name *string, hidden *bool, coverFaceID *int64) error {
	return s.DB.Tx(ctx, func(tx *sql.Tx) error {
		var one int
		if err := tx.QueryRowContext(ctx, `SELECT 1 FROM people WHERE id=? AND user_id=?`, personID, userID).Scan(&one); err != nil {
			return ErrNotFound
		}
		if name != nil {
			if _, err := tx.ExecContext(ctx, `UPDATE people SET name=? WHERE id=?`, *name, personID); err != nil {
				return err
			}
		}
		if hidden != nil {
			h := 0
			if *hidden {
				h = 1
			}
			if _, err := tx.ExecContext(ctx, `UPDATE people SET hidden=? WHERE id=?`, h, personID); err != nil {
				return err
			}
		}
		if coverFaceID != nil {
			if err := tx.QueryRowContext(ctx, `SELECT 1 FROM face_assign WHERE user_id=? AND face_id=? AND person_id=?`, userID, *coverFaceID, personID).Scan(&one); err != nil {
				return ErrNotFound
			}
			if _, err := tx.ExecContext(ctx, `UPDATE people SET cover_face_id=? WHERE id=?`, *coverFaceID, personID); err != nil {
				return err
			}
		}
		return nil
	})
}

// MergePeople moves the faces of the source people into target (they become manual
// assignments) and deletes the sources. An unnamed target takes the first source name.
func (s *Service) MergePeople(ctx context.Context, userID, targetID int64, sourceIDs []int64) error {
	err := s.DB.Tx(ctx, func(tx *sql.Tx) error {
		var tname string
		if err := tx.QueryRowContext(ctx, `SELECT name FROM people WHERE id=? AND user_id=?`, targetID, userID).Scan(&tname); err != nil {
			return ErrNotFound
		}
		seen := map[int64]bool{targetID: true}
		for _, sid := range sourceIDs {
			if seen[sid] {
				continue
			}
			seen[sid] = true
			var sname string
			if err := tx.QueryRowContext(ctx, `SELECT name FROM people WHERE id=? AND user_id=?`, sid, userID).Scan(&sname); err != nil {
				return ErrNotFound
			}
			if tname == "" && sname != "" {
				tname = sname
				if _, err := tx.ExecContext(ctx, `UPDATE people SET name=? WHERE id=?`, tname, targetID); err != nil {
					return err
				}
			}
			if _, err := tx.ExecContext(ctx, `UPDATE face_assign SET person_id=?, manual=1 WHERE user_id=? AND person_id=?`, targetID, userID, sid); err != nil {
				return err
			}
			if _, err := tx.ExecContext(ctx, `DELETE FROM people WHERE id=? AND user_id=?`, sid, userID); err != nil {
				return err
			}
		}
		// A merge says that all these faces are one person: the faces the target had are
		// confirmed too, or the next clustering pass could split them off again (it keeps only
		// confirmed faces and lets the automatic ones go when they no longer fit).
		if _, err := tx.ExecContext(ctx, `UPDATE face_assign SET manual=1 WHERE user_id=? AND person_id=?`, userID, targetID); err != nil {
			return err
		}
		return s.bumpManual(userID)
	})
	if err == nil {
		s.MarkUserDirty(ctx, userID)
	}
	return err
}

// AssignFace manually assigns a face of the user: to an existing person (personID), to a
// new person with newName, or to nobody (both zero/empty). It returns the resulting person
// id (0 for none). The caller must have verified access to the face's media.
func (s *Service) AssignFace(ctx context.Context, userID, faceID, personID int64, newName string, create bool) (int64, error) {
	var out int64
	err := s.DB.Tx(ctx, func(tx *sql.Tx) error {
		var one int
		if err := tx.QueryRowContext(ctx, `SELECT 1 FROM faces WHERE id=?`, faceID).Scan(&one); err != nil {
			return ErrNotFound
		}
		var pid any
		switch {
		case create:
			r, err := tx.ExecContext(ctx, `INSERT INTO people(user_id,name,hidden,cover_face_id,created_at) VALUES(?,?,0,?,?)`, userID, newName, faceID, time.Now().Unix())
			if err != nil {
				return err
			}
			out, _ = r.LastInsertId()
			pid = out
		case personID != 0:
			if err := tx.QueryRowContext(ctx, `SELECT 1 FROM people WHERE id=? AND user_id=?`, personID, userID).Scan(&one); err != nil {
				return ErrNotFound
			}
			out, pid = personID, personID
			// A person without a cover gets this face.
			if _, err := tx.ExecContext(ctx, `UPDATE people SET cover_face_id=? WHERE id=? AND cover_face_id IS NULL`, faceID, personID); err != nil {
				return err
			}
		}
		_, err := tx.ExecContext(ctx, `INSERT INTO face_assign(user_id,face_id,person_id,manual) VALUES(?,?,?,1)
			ON CONFLICT(user_id,face_id) DO UPDATE SET person_id=excluded.person_id, manual=1`, userID, faceID, pid)
		if err != nil {
			return err
		}
		// Drop automatic people that lost their last face.
		_, err = tx.ExecContext(ctx, `DELETE FROM people WHERE user_id=? AND name='' AND NOT EXISTS (SELECT 1 FROM face_assign a WHERE a.person_id=people.id)`, userID)
		if err != nil {
			return err
		}
		return s.bumpManual(userID)
	})
	if err == nil {
		s.MarkUserDirty(ctx, userID)
	}
	return out, err
}
