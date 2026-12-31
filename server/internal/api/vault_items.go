package api

import (
	"archive/zip"
	"context"
	"errors"
	"fmt"
	"net/http"
	"os"
	"path"
	"path/filepath"
	"sort"
	"strings"
	"sync"
	"syscall"
	"time"

	"github.com/go-chi/chi/v5"

	"photorack/internal/media"
	"photorack/internal/vault"
	"photorack/internal/vfs"
)

// ---- JSON shapes ----

type vaultItemJSON struct {
	ID           string `json:"id"`
	VaultID      int64  `json:"vaultId"`
	Path         string `json:"path"`
	Name         string `json:"name"`
	Type         string `json:"type"`
	Ext          string `json:"ext"`
	Category     string `json:"category"`
	Mime         string `json:"mime"`
	Size         int64  `json:"size"`
	Width        *int   `json:"width"`
	Height       *int   `json:"height"`
	DurationMs   *int64 `json:"durationMs"`
	TakenAt      string `json:"takenAt"`
	ModifiedAt   string `json:"modifiedAt"`
	ThumbVersion string `json:"thumbVersion"`
}

func (s *Server) vaultItemOut(r *http.Request, rec *vaultRec, st *vault.Store, it vault.Item) vaultItemJSON {
	m := it.Meta
	cat := m.Category
	typ := "other"
	if cat != "" {
		typ = media.TypeOf(cat)
	} else {
		cat = "other"
	}
	vp := strings.TrimRight(s.vaultVirtualPath(getReq(r).User, rec), "/")
	lp := st.PathOfItem(it)
	j := vaultItemJSON{ID: it.ID, VaultID: rec.ID, Path: vp + lp, Name: m.Name, Type: typ, Ext: media.ExtOf(m.Name), Category: cat, Mime: m.Mime,
		Size: m.Size, ThumbVersion: it.Ver[:8]}
	if m.Width > 0 && m.Height > 0 {
		w, h := m.Width, m.Height
		j.Width, j.Height = &w, &h
	}
	if m.DurationMs > 0 {
		d := m.DurationMs
		j.DurationMs = &d
	}
	taken := m.TakenAt
	if taken <= 0 {
		taken = time.Unix(0, it.MtimeNs).Unix()
	}
	mod := m.ModifiedAt
	if mod <= 0 {
		mod = taken
	}
	j.TakenAt, j.ModifiedAt = rfc3339(time.Unix(taken, 0)), rfc3339(time.Unix(mod, 0))
	return j
}

// vaultCtx is the common preamble of vault content handlers.
func (s *Server) vaultCtx(r *http.Request, write bool) (*vaultRec, *vault.Store, error) {
	rec, err := s.vaultFor(r)
	if err != nil {
		return nil, nil, err
	}
	var st *vault.Store
	if write {
		st, err = s.vaultOpenW(r, rec)
	} else {
		st, err = s.vaultOpen(r, rec)
	}
	if err != nil {
		return nil, nil, err
	}
	return rec, st, nil
}

func vaultNoStore(w http.ResponseWriter) {
	w.Header().Set("Cache-Control", "no-store")
}

// resolveRef resolves an item id or a vault-relative path to an item or a folder.
func resolveRef(st *vault.Store, ref string) (it *vault.Item, dir *vault.Dir) {
	if strings.HasPrefix(ref, "/") {
		cp, err := vfs.CleanVirtual(ref)
		if err != nil {
			return nil, nil
		}
		if cp != "/" {
			if id, ok := st.ResolveDir(cp); ok && id != "" {
				d, _ := st.Folder(id)
				return nil, &d
			}
			if x, ok := st.ResolveItem(cp); ok {
				return &x, nil
			}
		}
		return nil, nil
	}
	if x, ok := st.Item(ref); ok {
		return &x, nil
	}
	return nil, nil
}

// ---- browse ----

func (s *Server) vaultBrowse(w http.ResponseWriter, r *http.Request) error {
	rec, st, err := s.vaultCtx(r, false)
	if err != nil {
		return err
	}
	vaultNoStore(w)
	q := r.URL.Query()
	p := q.Get("path")
	if p == "" {
		p = "/"
	}
	cp, err := vfs.CleanVirtual(p)
	if err != nil {
		return errBad("invalid path")
	}
	dirID, ok := st.ResolveDir(cp)
	if !ok {
		return errNotFound()
	}
	off, lim := pageParams(r)
	items := st.Items()
	dirs := st.Dirs()
	byDir := map[string]vault.Dir{}
	for _, d := range dirs {
		byDir[d.ID] = d
	}
	// top-level child folder of dirID containing a folder (or "" if not below dirID)
	childOf := func(d string) string {
		for n := 0; d != "" && n < 64; n++ {
			x, ok := byDir[d]
			if !ok {
				return ""
			}
			if x.Parent == dirID {
				return x.ID
			}
			d = x.Parent
		}
		return ""
	}
	type agg struct {
		count int
		cover *vault.Item
	}
	aggs := map[string]*agg{}
	var here []vault.Item
	for i := range items {
		it := items[i]
		if it.Dir == dirID {
			here = append(here, it)
			continue
		}
		c := childOf(it.Dir)
		if c == "" {
			continue
		}
		a := aggs[c]
		if a == nil {
			a = &agg{}
			aggs[c] = a
		}
		a.count++
		if it.Meta.Category != "" && it.Meta.Category != media.CatRaw && (a.cover == nil || it.Meta.TakenAt > a.cover.Meta.TakenAt) {
			c := it
			a.cover = &c
		}
	}
	type folderOut struct {
		Path              string  `json:"path"`
		Name              string  `json:"name"`
		ItemCount         int     `json:"itemCount"`
		CoverID           *string `json:"coverId"`
		CoverThumbVersion *string `json:"coverThumbVersion"`
	}
	folders := []folderOut{}
	for _, d := range dirs {
		if d.Parent != dirID {
			continue
		}
		fo := folderOut{Path: strings.TrimRight(cp, "/") + "/" + d.Name, Name: d.Name}
		if a := aggs[d.ID]; a != nil {
			fo.ItemCount = a.count
			if a.cover != nil {
				id, v := a.cover.ID, a.cover.Ver[:8]
				fo.CoverID, fo.CoverThumbVersion = &id, &v
			}
		}
		folders = append(folders, fo)
	}
	sort.Slice(folders, func(i, j int) bool { return strings.ToLower(folders[i].Name) < strings.ToLower(folders[j].Name) })
	// type filter
	typ := q.Get("type")
	filtered := here[:0]
	for _, it := range here {
		switch typ {
		case "image":
			if it.Meta.Category != media.CatImage && it.Meta.Category != media.CatRaw {
				continue
			}
		case "video":
			if it.Meta.Category != media.CatVideo {
				continue
			}
		}
		filtered = append(filtered, it)
	}
	sortKey, order := q.Get("sort"), q.Get("order")
	desc := sortKey != "name"
	if order == "asc" {
		desc = false
	} else if order == "desc" {
		desc = true
	}
	sort.SliceStable(filtered, func(i, j int) bool {
		a, b := filtered[i], filtered[j]
		var c int
		switch sortKey {
		case "name":
			c = strings.Compare(strings.ToLower(a.Meta.Name), strings.ToLower(b.Meta.Name))
		case "size":
			c = cmpInt(a.Meta.Size, b.Meta.Size)
		default:
			c = cmpInt(a.Meta.TakenAt, b.Meta.TakenAt)
		}
		if c == 0 {
			c = strings.Compare(a.ID, b.ID)
		}
		if desc {
			return c > 0
		}
		return c < 0
	})
	total := len(filtered)
	if off > total {
		off = total
	}
	end := min(off+lim, total)
	out := make([]vaultItemJSON, 0, end-off)
	for _, it := range filtered[off:end] {
		out = append(out, s.vaultItemOut(r, rec, st, it))
	}
	name := rec.name()
	crumbs := []breadcrumb{{Name: rec.name(), Path: "/"}}
	if cp != "/" {
		cur := ""
		for _, part := range strings.Split(strings.Trim(cp, "/"), "/") {
			cur += "/" + part
			crumbs = append(crumbs, breadcrumb{Name: part, Path: cur})
			name = part
		}
	}
	writeJSON(w, 200, map[string]any{"path": cp, "name": name, "breadcrumbs": crumbs, "folders": folders, "media": out, "total": total})
	return nil
}

// ---- single items ----

func (s *Server) vaultItem(r *http.Request) (*vaultRec, *vault.Store, vault.Item, error) {
	rec, st, err := s.vaultCtx(r, false)
	if err != nil {
		return nil, nil, vault.Item{}, err
	}
	it, ok := st.Item(chi.URLParam(r, "itemId"))
	if !ok {
		return nil, nil, vault.Item{}, errNotFound()
	}
	return rec, st, it, nil
}

func (s *Server) vaultItemDetail(w http.ResponseWriter, r *http.Request) error {
	rec, st, it, err := s.vaultItem(r)
	if err != nil {
		return err
	}
	vaultNoStore(w)
	m := it.Meta
	ex := exifJSON{}
	str := func(v string) *string {
		if v == "" {
			return nil
		}
		return &v
	}
	ex.Make, ex.Model, ex.Lens, ex.ExposureTime, ex.VideoCodec = str(m.Make), str(m.Model), str(m.Lens), str(m.Exposure), str(m.VCodec)
	if m.ISO > 0 {
		ex.ISO = &m.ISO
	}
	if m.FNumber > 0 {
		ex.FNumber = &m.FNumber
	}
	if m.Focal > 0 {
		ex.FocalLength = &m.Focal
	}
	ex.Latitude, ex.Longitude = m.Lat, m.Lon
	if m.Orient > 0 {
		ex.Orientation = &m.Orient
	}
	writeJSON(w, 200, struct {
		vaultItemJSON
		Exif  exifJSON `json:"exif"`
		Place *string  `json:"place"`
	}{s.vaultItemOut(r, rec, st, it), ex, nil})
	return nil
}

var thumbFlights sync.Map

func (s *Server) vaultThumbHandler(w http.ResponseWriter, r *http.Request) error {
	rec, st, it, err := s.vaultItem(r)
	if err != nil {
		return err
	}
	size := chi.URLParam(r, "size")
	if _, ok := media.ThumbSizes[size]; !ok {
		return errBad("size must be sm, md or lg")
	}
	if it.Meta.Category == "" {
		return &apiError{Status: 415, Code: "unsupported_type", Msg: "no thumbnail available for this file"}
	}
	o, err := st.OpenCache(it.ID, size)
	if errors.Is(err, vault.ErrNotFound) {
		// Regenerate lazily from a decrypted scratch copy.
		key := fmt.Sprintf("%d/%s/%s", rec.ID, it.ID, size)
		mu, _ := thumbFlights.LoadOrStore(key, &sync.Mutex{})
		mu.(*sync.Mutex).Lock()
		if o, err = st.OpenCache(it.ID, size); errors.Is(err, vault.ErrNotFound) {
			err = s.regenThumb(r.Context(), st, it, size)
			if err == nil {
				o, err = st.OpenCache(it.ID, size)
			}
		}
		mu.(*sync.Mutex).Unlock()
		thumbFlights.Delete(key)
	}
	if err != nil {
		if errors.Is(err, vault.ErrLocked) || errors.Is(err, vault.ErrNotFound) && false {
			return err
		}
		return &apiError{Status: 415, Code: "unsupported_type", Msg: "no thumbnail available for this file"}
	}
	defer o.Close()
	h := w.Header()
	h.Set("Content-Type", "image/webp")
	h.Set("Cache-Control", "private, no-store")
	h.Set("X-Content-Type-Options", "nosniff")
	http.ServeContent(w, r, "", time.Time{}, o)
	return nil
}

func (s *Server) regenThumb(ctx context.Context, st *vault.Store, it vault.Item, size string) error {
	if s.Thumbs == nil || s.Tools == nil {
		return media.ErrToolMissing
	}
	ext := media.ExtOf(it.Meta.Name)
	src, err := s.decryptToTmp(st, it.ID, ext)
	if err != nil {
		return err
	}
	defer os.Remove(src)
	return s.vaultThumb(ctx, st, it.ID, size, src, ext, it.Meta.Category, it.Meta.DurationMs)
}

func (s *Server) vaultOriginal(w http.ResponseWriter, r *http.Request) error {
	_, st, it, err := s.vaultItem(r)
	if err != nil {
		return err
	}
	o, err := st.OpenItem(it.ID)
	if err != nil {
		return err
	}
	defer o.Close()
	h := w.Header()
	mime := it.Meta.Mime
	if mime == "" {
		mime = "application/octet-stream"
	}
	h.Set("Content-Type", mime)
	h.Set("Content-Security-Policy", "sandbox")
	h.Set("X-Content-Type-Options", "nosniff")
	h.Set("Cache-Control", "no-store")
	kind := "inline"
	if r.URL.Query().Get("download") == "1" {
		kind = "attachment"
	}
	h.Set("Content-Disposition", contentDisposition(kind, it.Meta.Name))
	http.ServeContent(w, r, "", time.Time{}, o)
	return nil
}

// ---- playback / transcode ----

type vaultTrans struct {
	progress float64
	failed   bool
	done     bool
	at       time.Time
}

func (s *Server) vaultPlayback(w http.ResponseWriter, r *http.Request) error {
	rec, st, it, err := s.vaultItem(r)
	if err != nil {
		return err
	}
	vaultNoStore(w)
	if it.Meta.Category != media.CatVideo {
		return errBad("not a video")
	}
	base := fmt.Sprintf("/api/v1/vaults/%d/items/%s", rec.ID, it.ID)
	ext := media.ExtOf(it.Meta.Name)
	quality := r.URL.Query().Get("quality")
	orig, plays := originalPlay(ext, it.Meta.VCodec, it.Meta.ACodec, playerCodecs(r))
	if plays {
		if media.LargeVideo(it.Meta.Width, it.Meta.Height) {
			orig.quality = qualityOriginal
		}
		if orig.quality == "" || !wantsCopy(quality) {
			writePlay(w, orig, base+"/original")
			return nil
		}
	}
	if st.HasCache(it.ID, "video") {
		pb := videoPlay{status: "ready", mime: "video/mp4"}
		if plays {
			pb.quality = qualityCopy
		}
		writePlay(w, pb, base+"/video")
		return nil
	}
	m := s.vaults
	key := fmt.Sprintf("%d/%s/%s", rec.ID, it.ID, it.Ver)
	m.mu.Lock()
	tr := m.trans[key]
	if tr != nil && tr.failed && time.Since(tr.at) > 10*time.Minute {
		delete(m.trans, key)
		tr = nil
	}
	if tr == nil {
		if s.Tools == nil || s.Tools.FFmpeg == "" {
			tr = &vaultTrans{failed: true, done: true, at: time.Now()}
			m.trans[key] = tr
		} else {
			tr = &vaultTrans{at: time.Now()}
			m.trans[key] = tr
			store, release := (*vault.Store)(nil), func() {}
			m.mu.Unlock()
			store, release = m.hold(rec.ID)
			m.mu.Lock()
			if store == nil {
				delete(m.trans, key)
				m.mu.Unlock()
				return errVaultLocked(rec.ID)
			}
			go s.runVaultTranscode(key, tr, store, release, it)
		}
	}
	failed, prog := tr.failed, tr.progress
	m.mu.Unlock()
	if plays && (failed || quality == qualityAuto) {
		if failed {
			orig.quality = ""
		}
		writePlay(w, orig, base+"/original")
		return nil
	}
	if failed {
		writeJSON(w, 200, map[string]any{"status": "failed"})
		return nil
	}
	writeJSON(w, 200, map[string]any{"status": "processing", "progress": prog})
	return nil
}

func (s *Server) runVaultTranscode(key string, tr *vaultTrans, st *vault.Store, release func(), it vault.Item) {
	m := s.vaults
	fail := func() {
		m.mu.Lock()
		tr.failed, tr.done, tr.at = true, true, time.Now()
		m.mu.Unlock()
	}
	defer release()
	defer func() {
		if p := recover(); p != nil {
			s.Log.Error("vault transcode panic")
			fail()
		}
	}()
	ctx := context.Background()
	rel, err := s.Trans.Acquire(ctx)
	if err != nil {
		fail()
		return
	}
	defer rel()
	ext := media.ExtOf(it.Meta.Name)
	src, err := s.decryptToTmp(st, it.ID, ext)
	if err != nil {
		fail()
		return
	}
	defer os.Remove(src)
	out, err := s.vaultTmpPath(".mp4")
	if err != nil {
		fail()
		return
	}
	defer os.Remove(out)
	err = media.TranscodeFile(ctx, s.Tools, src, out, it.Meta.DurationMs, func(p float64) {
		m.mu.Lock()
		tr.progress = p
		m.mu.Unlock()
	})
	if err != nil {
		fail()
		return
	}
	f, err := os.Open(out)
	if err != nil {
		fail()
		return
	}
	defer f.Close()
	fi, _ := f.Stat()
	if err := st.PutCache(it.ID, "video", f, fi.Size()); err != nil {
		fail()
		return
	}
	m.mu.Lock()
	delete(m.trans, key)
	m.mu.Unlock()
}

func (s *Server) vaultVideo(w http.ResponseWriter, r *http.Request) error {
	_, st, it, err := s.vaultItem(r)
	if err != nil {
		return err
	}
	o, err := st.OpenCache(it.ID, "video")
	if err != nil {
		return errNotFound()
	}
	defer o.Close()
	h := w.Header()
	h.Set("Content-Type", "video/mp4")
	h.Set("Content-Security-Policy", "sandbox")
	h.Set("X-Content-Type-Options", "nosniff")
	h.Set("Cache-Control", "no-store")
	http.ServeContent(w, r, "", time.Time{}, o)
	return nil
}

// ---- edit ----

func (s *Server) vaultEdit(w http.ResponseWriter, r *http.Request) error {
	rec, st, err := s.vaultCtx(r, true)
	if err != nil {
		return err
	}
	it, ok := st.Item(chi.URLParam(r, "itemId"))
	if !ok {
		return errNotFound()
	}
	var in struct {
		SaveMode string         `json:"saveMode"`
		Ops      []media.EditOp `json:"ops"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	if in.SaveMode == "" {
		in.SaveMode = "overwrite"
	}
	if in.SaveMode != "overwrite" && in.SaveMode != "copy" {
		return errBad("saveMode must be overwrite or copy")
	}
	cat := it.Meta.Category
	if cat == "" {
		return &apiError{Status: 415, Code: "unsupported_type", Msg: "cannot process this file"}
	}
	isVideo := cat == media.CatVideo
	if err := media.ValidateOps(in.Ops, isVideo); err != nil {
		return err
	}
	if cat == media.CatRaw && in.SaveMode != "copy" {
		return errBad("RAW files can only be edited with saveMode copy")
	}
	rc := http.NewResponseController(w)
	rc.SetReadDeadline(time.Time{})
	rc.SetWriteDeadline(time.Time{})
	ctx, cancel := context.WithTimeout(r.Context(), 30*time.Minute)
	defer cancel()

	ext := media.ExtOf(it.Meta.Name)
	outExt := ext
	switch cat {
	case media.CatVideo:
		outExt = "mp4"
	case media.CatRaw:
		outExt = "jpg"
	}
	src, err := s.decryptToTmp(st, it.ID, ext)
	if err != nil {
		return err
	}
	defer os.Remove(src)
	tmpOut, err := s.vaultTmpPath("." + outExt)
	if err != nil {
		return err
	}
	defer os.Remove(tmpOut)
	if isVideo {
		err = media.EditVideo(ctx, s.Tools, src, tmpOut, in.Ops)
	} else {
		esrc, coder := src, media.CoderForFile(src, ext)
		if cat == media.CatRaw {
			prev, perr := media.ExtractRawPreview(ctx, s.Tools, s.vaultTmpDir(), src)
			if perr != nil {
				return &apiError{Status: 415, Code: "unsupported_type", Msg: "cannot decode this RAW file"}
			}
			defer os.Remove(prev)
			esrc, coder = prev, "jpeg"
		}
		err = media.EditImage(ctx, s.Tools, coder, esrc, tmpOut, outExt, in.Ops)
		if err == nil {
			err = media.CopyMetadata(ctx, s.Tools, src, tmpOut)
		}
	}
	if err != nil {
		if errors.Is(err, media.ErrBadEdit) {
			return err
		}
		s.Log.Warn("vault edit failed", "vault", rec.ID)
		return &apiError{Status: 415, Code: "unsupported_type", Msg: "editing failed for this file"}
	}
	fi, err := os.Stat(tmpOut)
	if err != nil {
		return err
	}
	meta := it.Meta
	meta.Mime, meta.ModifiedAt = media.MimeOf(outExt), time.Now().Unix()
	meta.Width, meta.Height = 0, 0
	applyMedia(&meta, s.readPlainMeta(ctx, tmpOut, media.Category(outExt)))
	if meta.TakenAt <= 0 {
		meta.TakenAt = it.Meta.TakenAt
	}
	stem := strings.TrimSuffix(it.Meta.Name, filepath.Ext(it.Meta.Name))
	f, err := os.Open(tmpOut)
	if err != nil {
		return err
	}
	defer f.Close()
	var out *vault.Item
	if in.SaveMode == "copy" {
		meta.Name = st.UniqueName(it.Dir, stem+"_edited."+outExt)
		out, err = st.AddItem(it.Dir, meta, f, fi.Size())
	} else {
		meta.Name = stem + "." + outExt
		if strings.EqualFold(meta.Name, it.Meta.Name) {
			meta.Name = it.Meta.Name // IMG.JPG stays IMG.JPG
		}
		if meta.Name != it.Meta.Name && st.NameTaken(it.Dir, meta.Name, it.ID, "") {
			meta.Name = st.UniqueName(it.Dir, meta.Name)
		}
		out, err = st.ReplaceItem(it.ID, meta, f, fi.Size())
	}
	if err != nil {
		return err
	}
	s.vaultThumbs(ctx, st, out, tmpOut)
	st.Flush()
	rq := getReq(r)
	s.Audit.Log(rq.User.ID, rq.actor(), rq.IP, "vault_media_edit", fmt.Sprintf("vault:%d", rec.ID), in.SaveMode)
	writeJSON(w, 200, s.vaultItemOut(r, rec, st, *out))
	return nil
}

// ---- fs operations inside a vault ----

func vaultPathOf(p string) (string, error) {
	cp, err := vfs.CleanVirtual(p)
	if err != nil {
		return "", errBad("invalid path")
	}
	return cp, nil
}

func (s *Server) vaultFsMkdir(w http.ResponseWriter, r *http.Request) error {
	_, st, err := s.vaultCtx(r, true)
	if err != nil {
		return err
	}
	var in struct{ Path string }
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	cp, err := vaultPathOf(in.Path)
	if err != nil || cp == "/" {
		return errBad("invalid path")
	}
	parent, ok := st.ResolveDir(path.Dir(cp))
	if !ok {
		return errBad("parent folder does not exist")
	}
	name := path.Base(cp)
	if err := vfs.ValidName(name); err != nil {
		return errBad("invalid folder name")
	}
	if _, err := st.Mkdir(parent, name); err != nil {
		if errors.Is(err, vault.ErrExists) {
			return errConflict("already exists")
		}
		return err
	}
	st.Flush()
	writeJSON(w, 201, map[string]any{"path": cp, "name": name, "itemCount": 0, "coverId": nil, "coverThumbVersion": nil})
	return nil
}

func (s *Server) vaultFsRename(w http.ResponseWriter, r *http.Request) error {
	_, st, err := s.vaultCtx(r, true)
	if err != nil {
		return err
	}
	var in struct{ Path, NewName string }
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	if vfs.ValidName(in.NewName) != nil {
		return errBad("invalid name")
	}
	it, d := resolveRef(st, in.Path)
	switch {
	case it != nil:
		if media.Supported(it.Meta.Name) && !media.Supported(in.NewName) {
			return errBad("file extension must stay a supported media type")
		}
		if in.NewName != it.Meta.Name {
			nn := in.NewName
			if st.NameTaken(it.Dir, nn, it.ID, "") {
				nn = st.UniqueName(it.Dir, nn)
			}
			if err := st.RenameItem(it.ID, nn); err != nil {
				return err
			}
			in.NewName = nn
		}
		st.Flush()
		writeJSON(w, 200, map[string]string{"path": siblingPath(in.Path, in.NewName)})
	case d != nil:
		if in.NewName != d.Name {
			nn := in.NewName
			if st.NameTaken(d.Parent, nn, "", d.ID) {
				nn = st.UniqueName(d.Parent, nn)
			}
			if err := st.RenameDir(d.ID, nn); err != nil {
				return err
			}
			in.NewName = nn
		}
		st.Flush()
		writeJSON(w, 200, map[string]string{"path": siblingPath(in.Path, in.NewName)})
	default:
		return errNotFound()
	}
	return nil
}

func cmpInt(a, b int64) int {
	switch {
	case a < b:
		return -1
	case a > b:
		return 1
	}
	return 0
}

// siblingPath returns the path of a sibling of p called name.
func siblingPath(p, name string) string {
	c, _ := vfs.CleanVirtual(p)
	return strings.TrimRight(path.Dir(c), "/") + "/" + name
}

func (s *Server) vaultFsMove(w http.ResponseWriter, r *http.Request) error {
	_, st, err := s.vaultCtx(r, true)
	if err != nil {
		return err
	}
	var in struct {
		Paths       []string `json:"paths"`
		Destination string   `json:"destination"`
		Conflict    string   `json:"conflict"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	if len(in.Paths) == 0 || len(in.Paths) > 5000 {
		return errBad("paths required (max 5000)")
	}
	if in.Conflict == "" {
		in.Conflict = "rename"
	}
	if in.Conflict != "rename" && in.Conflict != "skip" && in.Conflict != "overwrite" {
		return errBad("invalid conflict mode")
	}
	dp, err := vaultPathOf(in.Destination)
	if err != nil {
		return err
	}
	dest, ok := st.ResolveDir(dp)
	if !ok {
		return errBad("destination is not a folder")
	}
	results := []moveResult{}
	for _, p := range in.Paths {
		res := moveResult{Path: p}
		it, d := resolveRef(st, p)
		fail := func(msg, code string) {
			res.Error, res.ErrorCode = msg, code
			results = append(results, res)
		}
		switch {
		case it != nil:
			name := it.Meta.Name
			if it.Dir == dest {
				res.NewPath = strings.TrimRight(dp, "/") + "/" + name
				results = append(results, res)
				continue
			}
			if st.NameTaken(dest, name, "", "") {
				switch in.Conflict {
				case "skip":
					fail("skipped", "conflict")
					continue
				case "overwrite":
					if old, ok := st.ResolveItem(strings.TrimRight(dp, "/") + "/" + name); ok {
						st.DeleteItem(old.ID)
					} else {
						fail("a folder with this name exists", "conflict")
						continue
					}
				default:
					nn := name
					for i := 1; st.NameTaken(dest, nn, "", "") || st.NameTaken(it.Dir, nn, it.ID, ""); i++ {
						ext := filepath.Ext(name)
						nn = fmt.Sprintf("%s (%d)%s", strings.TrimSuffix(name, ext), i, ext)
					}
					if err := st.SetItemMeta(it.ID, func(m *vault.Meta) { m.Name = nn }); err != nil {
						fail("move failed", "internal")
						continue
					}
					name = nn
				}
			}
			if err := st.MoveItem(it.ID, dest); err != nil {
				fail("move failed", "internal")
				continue
			}
			res.NewPath = strings.TrimRight(dp, "/") + "/" + name
		case d != nil:
			name := d.Name
			if d.Parent == dest {
				res.NewPath = strings.TrimRight(dp, "/") + "/" + name
				results = append(results, res)
				continue
			}
			if st.NameTaken(dest, name, "", d.ID) {
				if in.Conflict == "skip" || in.Conflict == "overwrite" {
					fail("name already exists", "conflict")
					continue
				}
				nn := name
				for i := 1; st.NameTaken(dest, nn, "", "") || st.NameTaken(d.Parent, nn, "", d.ID); i++ {
					nn = fmt.Sprintf("%s (%d)", name, i)
				}
				if err := st.RenameDir(d.ID, nn); err != nil {
					fail("move failed", "internal")
					continue
				}
				name = nn
			}
			if err := st.MoveDir(d.ID, dest); err != nil {
				fail("cannot move a folder into itself", "bad_request")
				continue
			}
			res.NewPath = strings.TrimRight(dp, "/") + "/" + name
		default:
			fail("not found", "not_found")
			continue
		}
		results = append(results, res)
	}
	st.Flush()
	writeJSON(w, 200, map[string]any{"results": results})
	return nil
}

// vaultCopyItem re-encrypts an item into folder dest under a new random file id and key.
// Cached thumbnails and transcodes are not copied; they are regenerated lazily.
func vaultCopyItem(st *vault.Store, it *vault.Item, dest, name string) (*vault.Item, error) {
	o, err := st.OpenItem(it.ID)
	if err != nil {
		return nil, err
	}
	defer o.Close()
	m := it.Meta
	m.Name = name
	return st.AddItem(dest, m, o, o.Size())
}

// vaultCopyDir copies the folder tree d into dest as name (merging nothing: name must be free).
func vaultCopyDir(st *vault.Store, d *vault.Dir, dest, name string) error {
	nd, err := st.Mkdir(dest, name)
	if err != nil {
		return err
	}
	for _, it := range st.Items() {
		if it.Dir == d.ID {
			if _, err := vaultCopyItem(st, &it, nd.ID, it.Meta.Name); err != nil {
				return err
			}
		}
	}
	for _, c := range st.Dirs() {
		if c.Parent == d.ID && c.ID != nd.ID {
			c := c
			if err := vaultCopyDir(st, &c, nd.ID, c.Name); err != nil {
				return err
			}
		}
	}
	return nil
}

func (s *Server) vaultFsCopy(w http.ResponseWriter, r *http.Request) error {
	rec, _, err := s.vaultCtx(r, true)
	if err != nil {
		return err
	}
	st, release, err := s.vaultWorking(r, rec)
	if err != nil {
		return err
	}
	defer release()
	var in struct {
		Paths       []string `json:"paths"`
		Destination string   `json:"destination"`
		Conflict    string   `json:"conflict"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	if len(in.Paths) == 0 || len(in.Paths) > 5000 {
		return errBad("paths required (max 5000)")
	}
	if in.Conflict == "" {
		in.Conflict = "rename"
	}
	if in.Conflict != "rename" && in.Conflict != "skip" && in.Conflict != "overwrite" {
		return errBad("invalid conflict mode")
	}
	dp, err := vaultPathOf(in.Destination)
	if err != nil {
		return err
	}
	dest, ok := st.ResolveDir(dp)
	if !ok {
		return errBad("destination is not a folder")
	}
	base := strings.TrimRight(dp, "/")
	results := []moveResult{}
	for _, p := range in.Paths {
		res := moveResult{Path: p}
		fail := func(msg, code string) {
			res.Error, res.ErrorCode = msg, code
			results = append(results, res)
		}
		it, d := resolveRef(st, p)
		switch {
		case it != nil:
			name := it.Meta.Name
			if st.NameTaken(dest, name, "", "") {
				switch in.Conflict {
				case "skip":
					fail("skipped", "conflict")
					continue
				case "overwrite":
					old, ok := st.ResolveItem(base + "/" + name)
					if !ok {
						fail("a folder with this name exists", "conflict")
						continue
					}
					if old.ID == it.ID {
						fail("cannot overwrite an item with itself", "bad_request")
						continue
					}
					st.DeleteItem(old.ID)
				default:
					name = st.UniqueName(dest, name)
				}
			}
			if _, err := vaultCopyItem(st, it, dest, name); err != nil {
				fail("copy failed", "internal")
				continue
			}
			res.NewPath = base + "/" + name
		case d != nil:
			// Refuse copying a folder into itself or one of its descendants.
			bad := dest == d.ID
			for x, _ := st.Folder(dest); !bad && x.ID != ""; x, _ = st.Folder(x.Parent) {
				if x.Parent == d.ID {
					bad = true
				}
			}
			if bad {
				fail("cannot copy a folder into itself", "bad_request")
				continue
			}
			name := d.Name
			if st.NameTaken(dest, name, "", "") {
				if in.Conflict != "rename" {
					fail("name already exists", "conflict")
					continue
				}
				name = st.UniqueName(dest, name)
			}
			if err := vaultCopyDir(st, d, dest, name); err != nil {
				fail("copy failed", "internal")
				continue
			}
			res.NewPath = base + "/" + name
		default:
			fail("not found", "not_found")
			continue
		}
		results = append(results, res)
	}
	st.Flush()
	writeJSON(w, 200, map[string]any{"results": results})
	return nil
}

func (s *Server) vaultFsDelete(w http.ResponseWriter, r *http.Request) error {
	_, st, err := s.vaultCtx(r, true)
	if err != nil {
		return err
	}
	var in struct{ Paths []string }
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	if len(in.Paths) == 0 || len(in.Paths) > 5000 {
		return errBad("paths required (max 5000)")
	}
	n := 0
	for _, p := range in.Paths {
		it, d := resolveRef(st, p)
		switch {
		case it != nil:
			if st.DeleteItem(it.ID) == nil {
				n++
			}
		case d != nil:
			if st.DeleteDir(d.ID) == nil {
				n++
			}
		}
	}
	st.Flush()
	if n == 0 {
		return errNotFound()
	}
	writeJSON(w, 200, map[string]int{"deleted": n})
	return nil
}

// ---- import ----

func (s *Server) vaultImport(w http.ResponseWriter, r *http.Request) error {
	rec, _, err := s.vaultCtx(r, true)
	if err != nil {
		return err
	}
	st, release, err := s.vaultWorking(r, rec)
	if err != nil {
		return err
	}
	defer release()
	var in struct {
		Paths []string `json:"paths"`
		Mode  string   `json:"mode"`
		Into  string   `json:"into"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	if len(in.Paths) == 0 || len(in.Paths) > 5000 {
		return errBad("paths required (max 5000)")
	}
	if in.Mode != "move" && in.Mode != "copy" {
		return errBad("mode must be move or copy")
	}
	into := "/"
	if in.Into != "" {
		if into, err = vaultPathOf(in.Into); err != nil {
			return err
		}
	}
	dirID, ok := st.ResolveDir(into)
	if !ok {
		return errBad("destination folder does not exist")
	}
	a, err := s.access(r)
	if err != nil {
		return err
	}
	rc := http.NewResponseController(w)
	rc.SetReadDeadline(time.Time{})
	rc.SetWriteDeadline(time.Time{})
	ctx := r.Context()
	move := in.Mode == "move"
	results := []moveResult{}
	for _, p := range in.Paths {
		if ctx.Err() != nil {
			break // the client is gone
		}
		res := moveResult{Path: p}
		var t *vfs.Target
		var abs string
		if move {
			t, abs, err = s.mutableTarget(a, p, vfs.RMove)
			if err == nil && !t.Rights.Has(vfs.RDelete) && !a.RightsFor(parentRel(t.Rel)).Has(vfs.RDelete) {
				err = errForbidden("permission denied")
			}
		} else {
			t, abs, err = s.resolve(a, p)
			if err == nil && (t.IsVirtualNode() || !t.Rights.Has(vfs.RRead)) {
				err = errForbidden("cannot import this location")
			}
		}
		if err == nil && s.vaultTouches(t.Rel) {
			err = errForbidden("vault folders cannot be imported")
		}
		if err == nil && move && a.ContainsDenied(t.Rel) {
			err = errForbidden("folder contains items you cannot access")
		}
		if err != nil {
			me := mapErr(err)
			res.Error, res.ErrorCode = me.Msg, me.Code
			results = append(results, res)
			continue
		}
		fi, err := os.Lstat(abs)
		if err != nil || fi.Mode()&os.ModeSymlink != 0 {
			res.Error, res.ErrorCode = "not found", "not_found"
			results = append(results, res)
			continue
		}
		name := filepath.Base(abs)
		var failed int
		code := "internal"
		var newPath string
		if fi.IsDir() {
			sub, err := st.EnsureDir(dirID, name)
			if err != nil {
				res.Error, res.ErrorCode = "cannot create folder", "internal"
				results = append(results, res)
				continue
			}
			failed = s.importDir(ctx, st, a, abs, sub, move)
			if move {
				os.Remove(abs)
			}
			if pth, ok := st.PathOfDir(sub); ok {
				newPath = pth
			}
		} else {
			it, err := s.importFile(ctx, st, abs, dirID, name, fi.ModTime(), move)
			if err != nil {
				failed = 1
				if errors.Is(err, syscall.ENOSPC) {
					code = "insufficient_storage"
				}
			} else {
				newPath = st.PathOfItem(*it)
			}
		}
		if failed > 0 {
			res.Error, res.ErrorCode = fmt.Sprintf("%d file(s) could not be imported", failed), code
		} else {
			res.NewPath = newPath
		}
		results = append(results, res)
		s.Hub.Publish([]string{parentRel(t.Rel)})
	}
	st.Flush()
	s.Audit.Log(getReq(r).User.ID, getReq(r).actor(), getReq(r).IP, "vault_import", fmt.Sprintf("vault:%d", rec.ID), in.Mode)
	writeJSON(w, 200, map[string]any{"results": results})
	return nil
}

func (s *Server) importFile(ctx context.Context, st *vault.Store, abs, dirID, name string, mtime time.Time, move bool) (*vault.Item, error) {
	// A file that was started is finished, with its details and previews, also when the client leaves.
	it, err := s.vaultIngest(context.WithoutCancel(ctx), st, dirID, name, abs, mtime)
	if err != nil {
		cause := err
		var pe *os.PathError
		if errors.As(err, &pe) {
			cause = pe.Err // no file names of vault items in the log
		}
		s.Log.Warn("vault import failed", "err", cause)
		return nil, err
	}
	if move {
		if rel, ok := s.Res.RelOf(abs); ok {
			s.purgeIndexedPlain(ctx, rel)
		}
		if err := os.Remove(abs); err != nil {
			return it, err
		}
	}
	return it, nil
}

func (s *Server) importDir(ctx context.Context, st *vault.Store, a *vfs.Access, abs, dirID string, move bool) (failed int) {
	ents, err := os.ReadDir(abs)
	if err != nil {
		return 1
	}
	for _, e := range ents {
		if ctx.Err() != nil {
			return failed + 1
		}
		if vfs.IsIgnoredName(e.Name()) {
			continue
		}
		p := filepath.Join(abs, e.Name())
		fi, err := os.Lstat(p)
		if err != nil || fi.Mode()&os.ModeSymlink != 0 {
			continue
		}
		if fi.IsDir() {
			if s.isVaultDir(p) {
				continue
			}
			if rel, ok := s.Res.RelOf(p); ok && !a.RightsFor(rel).Has(vfs.RRead) {
				continue
			}
			sub, err := st.EnsureDir(dirID, e.Name())
			if err != nil {
				failed++
				continue
			}
			failed += s.importDir(ctx, st, a, p, sub, move)
			if move {
				os.Remove(p)
			}
			continue
		}
		if !fi.Mode().IsRegular() {
			continue
		}
		if _, err := s.importFile(ctx, st, p, dirID, e.Name(), fi.ModTime(), move); err != nil {
			failed++
		}
	}
	return failed
}

// ---- export ----

func (s *Server) vaultExport(w http.ResponseWriter, r *http.Request) error {
	rec, _, err := s.vaultCtx(r, true)
	if err != nil {
		return err
	}
	st, release, err := s.vaultWorking(r, rec)
	if err != nil {
		return err
	}
	defer release()
	var in struct {
		Items       []string `json:"items"`
		Destination string   `json:"destination"`
		Mode        string   `json:"mode"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	if len(in.Items) == 0 || len(in.Items) > 5000 {
		return errBad("items required (max 5000)")
	}
	if in.Mode == "" {
		in.Mode = "copy"
	}
	if in.Mode != "move" && in.Mode != "copy" {
		return errBad("mode must be move or copy")
	}
	a, err := s.access(r)
	if err != nil {
		return err
	}
	dt, dabs, err := s.resolve(a, in.Destination)
	if err != nil {
		return err
	}
	if dt.IsVirtualNode() || !dt.Rights.Has(vfs.RCreate) {
		return errForbidden("no create permission on destination")
	}
	if fi, err := os.Stat(dabs); err != nil || !fi.IsDir() {
		return errBad("destination is not a folder")
	}
	rc := http.NewResponseController(w)
	rc.SetReadDeadline(time.Time{})
	rc.SetWriteDeadline(time.Time{})
	ctx := r.Context()
	results := []moveResult{}
	for _, ref := range in.Items {
		res := moveResult{Path: ref}
		it, d := resolveRef(st, ref)
		switch {
		case it != nil:
			final, err := s.exportItem(ctx, st, *it, dabs, dt.Rel)
			if err != nil {
				res.Error, res.ErrorCode = "export failed", "internal"
			} else {
				res.NewPath = strings.TrimRight(dt.Virtual, "/") + "/" + final
				if in.Mode == "move" {
					st.DeleteItem(it.ID)
				}
			}
		case d != nil:
			name := uniqueName(dabs, d.Name)
			failed := s.exportDir(ctx, st, d.ID, filepath.Join(dabs, name), dt.Rel+"/"+name)
			if failed > 0 {
				res.Error, res.ErrorCode = fmt.Sprintf("%d file(s) could not be exported", failed), "internal"
			} else {
				res.NewPath = strings.TrimRight(dt.Virtual, "/") + "/" + name
				if in.Mode == "move" {
					st.DeleteDir(d.ID)
				}
			}
		default:
			res.Error, res.ErrorCode = "not found", "not_found"
		}
		results = append(results, res)
	}
	st.Flush()
	s.Hub.Publish([]string{dt.Rel})
	rq := getReq(r)
	s.Audit.Log(rq.User.ID, rq.actor(), rq.IP, "vault_export", fmt.Sprintf("vault:%d", rec.ID), in.Mode)
	writeJSON(w, 200, map[string]any{"results": results})
	return nil
}

func (s *Server) exportItem(ctx context.Context, st *vault.Store, it vault.Item, dirAbs, dirRel string) (string, error) {
	name := uniqueName(dirAbs, it.Meta.Name)
	part := filepath.Join(dirAbs, ".pfv-exp-"+vault.RandomID()[:12])
	if err := st.ExtractTo(it.ID, part); err != nil {
		os.Remove(part)
		return "", err
	}
	if it.Meta.ModifiedAt > 0 {
		mt := time.Unix(it.Meta.ModifiedAt, 0)
		os.Chtimes(part, mt, mt)
	}
	final := filepath.Join(dirAbs, name)
	if err := os.Rename(part, final); err != nil {
		os.Remove(part)
		return "", err
	}
	os.Chmod(final, 0o644)
	if media.Supported(name) {
		s.Scan.IndexFile(ctx, dirRel+"/"+name)
		s.Jobs.Wake()
	}
	return name, nil
}

func (s *Server) exportDir(ctx context.Context, st *vault.Store, dirID, abs, rel string) (failed int) {
	if err := os.Mkdir(abs, 0o755); err != nil {
		return 1
	}
	s.Scan.WatchTree(rel)
	for _, it := range st.Items() {
		if it.Dir == dirID {
			if _, err := s.exportItem(ctx, st, it, abs, rel); err != nil {
				failed++
			}
		}
	}
	for _, d := range st.Dirs() {
		if d.Parent == dirID {
			name := uniqueName(abs, d.Name)
			failed += s.exportDir(ctx, st, d.ID, filepath.Join(abs, name), rel+"/"+name)
		}
	}
	return failed
}

// ---- download ----

func (s *Server) vaultDownload(w http.ResponseWriter, r *http.Request) error {
	rec, st, err := s.vaultCtx(r, false)
	if err != nil {
		return err
	}
	var in struct {
		Items []string `json:"items"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	if len(in.Items) == 0 || len(in.Items) > 5000 {
		return errBad("items required (max 5000)")
	}
	type ent struct {
		name string
		id   string // item id; empty for folders
	}
	var ents []ent
	used := map[string]bool{}
	uniq := func(n string) string {
		for i := 0; ; i++ {
			c := n
			if i > 0 {
				ext := path.Ext(n)
				c = fmt.Sprintf("%s (%d)%s", strings.TrimSuffix(n, ext), i, ext)
			}
			if !used[strings.ToLower(c)] {
				used[strings.ToLower(c)] = true
				return c
			}
		}
	}
	var walk func(dirID, prefix string)
	walk = func(dirID, prefix string) {
		ents = append(ents, ent{name: prefix + "/"})
		inner := map[string]bool{}
		for _, it := range st.Items() {
			if it.Dir == dirID {
				n := it.Meta.Name
				for i := 1; inner[strings.ToLower(n)]; i++ {
					ext := path.Ext(it.Meta.Name)
					n = fmt.Sprintf("%s (%d)%s", strings.TrimSuffix(it.Meta.Name, ext), i, ext)
				}
				inner[strings.ToLower(n)] = true
				ents = append(ents, ent{name: prefix + "/" + n, id: it.ID})
			}
		}
		for _, d := range st.Dirs() {
			if d.Parent == dirID {
				walk(d.ID, prefix+"/"+d.Name)
			}
		}
	}
	zipName := "vault.zip"
	for _, ref := range in.Items {
		it, d := resolveRef(st, ref)
		switch {
		case it != nil:
			ents = append(ents, ent{name: uniq(it.Meta.Name), id: it.ID})
		case d != nil:
			n := uniq(d.Name)
			walk(d.ID, n)
			if len(in.Items) == 1 {
				zipName = n + ".zip"
			}
		default:
			return errNotFound()
		}
	}
	vid := rec.ID
	tok := s.downloads.put(&dlEntry{name: zipName, owner: getReq(r).User.ID, gen: func(ctx context.Context, w http.ResponseWriter) error {
		store, release := s.vaults.hold(vid)
		if store == nil {
			return errVaultLocked(vid)
		}
		defer release()
		h := w.Header()
		h.Set("Content-Type", "application/zip")
		h.Set("Content-Disposition", contentDisposition("attachment", zipName))
		h.Set("Content-Security-Policy", "sandbox")
		h.Set("Cache-Control", "no-store")
		rc := http.NewResponseController(w)
		rc.SetWriteDeadline(time.Time{})
		w.WriteHeader(200)
		zw := zip.NewWriter(w)
		for _, e := range ents {
			if ctx.Err() != nil {
				return nil
			}
			if e.id == "" {
				zw.CreateHeader(&zip.FileHeader{Name: e.name, Method: zip.Store, Modified: time.Now()})
				continue
			}
			o, err := store.OpenItem(e.id)
			if err != nil {
				// Never hand out a valid-looking archive that silently lacks files: abort the
				// transfer so the client sees a failed download.
				s.Log.Warn("vault zip aborted", "vault", vid, "err", err)
				panic(http.ErrAbortHandler)
			}
			mod := time.Now()
			if o.Meta().ModifiedAt > 0 {
				mod = time.Unix(o.Meta().ModifiedAt, 0)
			}
			hw, err := zw.CreateHeader(&zip.FileHeader{Name: e.name, Method: zip.Store, Modified: mod})
			if err == nil {
				_, err = copyCtx(ctx, hw, o)
			}
			o.Close()
			if err != nil {
				if ctx.Err() != nil {
					return nil
				}
				s.Log.Warn("vault zip aborted", "vault", vid, "err", err)
				panic(http.ErrAbortHandler)
			}
		}
		zw.Close()
		return nil
	}})
	rq := getReq(r)
	s.Audit.Log(rq.User.ID, rq.actor(), rq.IP, "vault_download", fmt.Sprintf("vault:%d", rec.ID), "")
	writeJSON(w, 200, map[string]string{"url": "/api/v1/fs/download/" + tok})
	return nil
}
