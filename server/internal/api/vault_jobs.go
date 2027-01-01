package api

import (
	"context"
	"errors"
	"fmt"
	"io"
	"os"
	"path"
	"path/filepath"
	"sort"
	"strings"
	"time"

	"photorack/internal/media"
	"photorack/internal/vault"
	"photorack/internal/vfs"
)

// ---- plaintext scratch directory (PHOTORACK_VAULT_TMP) ----

const vaultTmpPrefix = "pfv-"

func (s *Server) vaultTmpDir() string {
	if s.Cfg.VaultTmp != "" {
		return s.Cfg.VaultTmp
	}
	return filepath.Join(s.Cfg.StateDir, "vault-tmp")
}

// initVaultTmp creates the scratch directory (0700) and removes plaintext leftovers of an
// earlier run. Only entries with our own prefix are swept, so a shared tmp dir is safe.
func (s *Server) initVaultTmp() {
	d := s.vaultTmpDir()
	if _, err := os.Stat(d); os.IsNotExist(err) {
		if os.MkdirAll(d, 0o700) == nil {
			os.Chmod(d, 0o700)
		}
	}
	if ents, err := os.ReadDir(d); err == nil {
		for _, e := range ents {
			if strings.HasPrefix(e.Name(), vaultTmpPrefix) {
				os.RemoveAll(filepath.Join(d, e.Name()))
			}
		}
	}
}

// vaultTmpFile creates an exclusive 0600 scratch file; the caller removes it (defer).
func (s *Server) vaultTmpFile(ext string) (*os.File, error) {
	if ext != "" && !strings.HasPrefix(ext, ".") {
		ext = "." + ext
	}
	d := s.vaultTmpDir()
	if err := os.MkdirAll(d, 0o700); err != nil {
		return nil, err
	}
	return os.CreateTemp(d, vaultTmpPrefix+"*"+ext)
}

// tmpPath reserves a scratch file name and returns it closed (for tools that write the file).
func (s *Server) vaultTmpPath(ext string) (string, error) {
	f, err := s.vaultTmpFile(ext)
	if err != nil {
		return "", err
	}
	name := f.Name()
	f.Close()
	return name, nil
}

// decryptToTmp decrypts an item into a scratch file (caller removes it).
func (s *Server) decryptToTmp(st *vault.Store, id, ext string) (string, error) {
	p, err := s.vaultTmpPath(ext)
	if err != nil {
		return "", err
	}
	o, err := st.OpenItem(id)
	if err != nil {
		os.Remove(p)
		return "", err
	}
	defer o.Close()
	f, err := os.OpenFile(p, os.O_WRONLY|os.O_TRUNC, 0o600)
	if err != nil {
		os.Remove(p)
		return "", err
	}
	_, err = io.Copy(f, o)
	if cerr := f.Close(); err == nil {
		err = cerr
	}
	if err != nil {
		os.Remove(p)
		return "", err
	}
	return p, nil
}

// ---- ingest ----

// applyMedia copies extracted media metadata into the encrypted metadata block.
func applyMedia(m *vault.Meta, x *media.Meta) {
	if x.Width > 0 {
		m.Width, m.Height = x.Width, x.Height
	}
	if x.TakenAt > 0 {
		m.TakenAt = x.TakenAt
	}
	m.DurationMs = x.DurationMs
	m.Lat, m.Lon = x.Lat, x.Lon
	m.Make, m.Model, m.Lens, m.ISO, m.Exposure = x.Make, x.Model, x.Lens, x.ISO, x.Exposure
	m.FNumber, m.Focal, m.Orient = x.FNumber, x.Focal, x.Orientation
	m.VCodec, m.ACodec = x.VCodec, x.ACodec
}

// readPlainMeta extracts metadata from a plaintext file (already in scratch or being imported).
func (s *Server) readPlainMeta(ctx context.Context, p, cat string) *media.Meta {
	m := &media.Meta{}
	if s.Exif != nil {
		if res, err := s.Exif.Read(ctx, []string{p}); err == nil && res[p] != nil {
			m = res[p]
		}
	}
	if cat == media.CatVideo && s.Tools != nil && s.Tools.FFprobe != "" {
		media.ProbeVideo(ctx, s.Tools, p, m)
	}
	return m
}

// vaultIngest encrypts the plaintext file at srcPath into folder dirID of an open vault,
// generating its thumbnails. The source is not removed.
func (s *Server) vaultIngest(ctx context.Context, st *vault.Store, dirID, name, srcPath string, mtime time.Time) (*vault.Item, error) {
	fi, err := os.Lstat(srcPath)
	if err != nil || !fi.Mode().IsRegular() {
		return nil, errors.New("not a regular file")
	}
	ext := media.ExtOf(name)
	cat := media.Category(ext)
	meta := vault.Meta{Mime: media.MimeOf(ext), Category: cat, ModifiedAt: mtime.Unix(), TakenAt: mtime.Unix()}
	if cat != "" {
		applyMedia(&meta, s.readPlainMeta(ctx, srcPath, cat))
		if meta.TakenAt <= 0 {
			meta.TakenAt = mtime.Unix()
		}
	}
	var it *vault.Item
	for try := 0; try < 8; try++ {
		meta.Name = st.UniqueName(dirID, name)
		f, err := os.Open(srcPath)
		if err != nil {
			return nil, err
		}
		it, err = st.AddItem(dirID, meta, f, fi.Size())
		f.Close()
		if errors.Is(err, vault.ErrExists) {
			continue
		}
		if err != nil {
			return nil, err
		}
		break
	}
	if it == nil {
		return nil, errors.New("could not allocate a name")
	}
	s.vaultThumbs(ctx, st, it, srcPath)
	return it, nil
}

// vaultThumbs renders sm/md/lg thumbnails of a plaintext source into the encrypted cache.
func (s *Server) vaultThumbs(ctx context.Context, st *vault.Store, it *vault.Item, src string) {
	cat := it.Meta.Category
	if cat == "" || s.Thumbs == nil || s.Tools == nil {
		return
	}
	ext := media.ExtOf(it.Meta.Name)
	for _, size := range []string{"sm", "md", "lg"} {
		if err := s.vaultThumb(ctx, st, it.ID, size, src, ext, cat, it.Meta.DurationMs); err != nil {
			if errors.Is(err, media.ErrToolMissing) {
				return
			}
		}
	}
}

func (s *Server) vaultThumb(ctx context.Context, st *vault.Store, id, size, src, ext, cat string, dur int64) error {
	out, err := s.vaultTmpPath(".webp")
	if err != nil {
		return err
	}
	defer os.Remove(out)
	if err := s.Thumbs.Render(ctx, out, src, ext, cat, size, dur, s.vaultTmpDir()); err != nil {
		return err
	}
	f, err := os.Open(out)
	if err != nil {
		return err
	}
	defer f.Close()
	fi, err := f.Stat()
	if err != nil {
		return err
	}
	return st.PutCache(id, size, f, fi.Size())
}

// purgeIndexedPlain removes the library index rows and derived caches of a plaintext path
// that is about to become (or was moved into) a vault.
func (s *Server) purgeIndexedPlain(ctx context.Context, rel string) {
	rows, err := s.DB.R.QueryContext(ctx, `SELECT fp FROM media WHERE path=? OR (path >= ? AND path < ?)`, rel, rel+"/", rel+"0")
	var fps []string
	if err == nil {
		for rows.Next() {
			var fp string
			if rows.Scan(&fp) == nil && fp != "" {
				fps = append(fps, fp)
			}
		}
		rows.Close()
	}
	s.Scan.RemovePath(ctx, rel)
	for _, fp := range fps {
		s.Thumbs.Remove(fp)
		os.Remove(s.Trans.Path(fp))
		s.Develop.Forget(fp)
	}
}

// ---- encrypt job ----

type actor struct {
	id   int64
	name string
	ip   string
}

func (s *Server) startEncryptJob(rec *vaultRec, typ string) bool {
	if !s.vaults.beginJob(rec.ID, typ) {
		return false
	}
	st, release := s.vaults.hold(rec.ID)
	if st == nil {
		s.vaults.endJob(rec.ID, "vault is not open")
		return true
	}
	go s.runEncryptJob(rec, st, release)
	return true
}

func (s *Server) runEncryptJob(rec *vaultRec, st *vault.Store, release func()) {
	defer release()
	defer func() {
		if p := recover(); p != nil {
			s.Log.Error("vault encrypt job panic", "vault", rec.ID) // never log the panic value: it could carry secrets
			s.vaults.endJob(rec.ID, "internal error")
		}
	}()
	ctx := context.Background()
	if err := st.Load(); err != nil {
		s.vaults.endJob(rec.ID, "cannot read the vault")
		return
	}
	plain := st.Plain()
	total, failed := len(plain.Files), 0
	for i, rel := range plain.Files {
		abs := st.PlainAbs(rel)
		fi, err := os.Lstat(abs)
		if err != nil || !fi.Mode().IsRegular() {
			continue
		}
		dirID, ok := "", true
		if d := path.Dir(rel); d != "." {
			for _, part := range strings.Split(d, "/") {
				if vfs.ValidName(part) != nil {
					ok = false
					break
				}
				var err error
				if dirID, err = st.EnsureDir(dirID, part); err != nil {
					ok = false
					break
				}
			}
		}
		name := path.Base(rel)
		if !ok || len(name) > 255 {
			failed++
			continue
		}
		if _, err := s.vaultIngest(ctx, st, dirID, name, abs, fi.ModTime()); err != nil {
			s.Log.Warn("vault encrypt: file failed", "vault", rec.ID)
			failed++
			continue
		}
		os.Remove(abs)
		s.vaults.setProgress(rec.ID, float64(i+1)/float64(total))
	}
	dirs := append([]string(nil), plain.Dirs...)
	sort.Slice(dirs, func(i, j int) bool { return len(dirs[i]) > len(dirs[j]) })
	for _, d := range dirs {
		os.Remove(st.PlainAbs(d)) // only succeeds when empty
	}
	st.Load()
	if failed > 0 {
		s.vaults.endJob(rec.ID, fmt.Sprintf("%d file(s) could not be encrypted", failed))
		return
	}
	s.vaults.endJob(rec.ID, "")
}

// ---- decrypt job ----

func (s *Server) startDecryptJob(rec *vaultRec, who actor) bool {
	if !s.vaults.beginJob(rec.ID, "decrypt") {
		return false
	}
	st, release := s.vaults.hold(rec.ID)
	if st == nil {
		s.vaults.endJob(rec.ID, "vault is not open")
		return true
	}
	go s.runDecryptJob(rec, st, release, who)
	return true
}

func hasDirName(abs string) bool {
	_, err := os.Lstat(filepath.Join(abs, ".pfvdir"))
	return err == nil
}

func (s *Server) runDecryptJob(rec *vaultRec, st *vault.Store, release func(), who actor) {
	finished := false
	defer func() {
		if p := recover(); p != nil {
			s.Log.Error("vault decrypt job panic", "vault", rec.ID)
			s.vaults.endJob(rec.ID, "internal error")
		}
		if !finished {
			release()
		}
	}()
	ctx := context.Background()
	base, err := s.vaultAbs(rec)
	if err != nil {
		s.vaults.endJob(rec.ID, "vault directory unavailable")
		return
	}
	if err := st.Load(); err != nil {
		s.vaults.endJob(rec.ID, "cannot read the vault")
		return
	}
	// 1. Recreate the folder tree with real names next to the encrypted folders.
	dirs := st.Dirs()
	byID := map[string]vault.Dir{}
	for _, d := range dirs {
		byID[d.ID] = d
	}
	depth := func(d vault.Dir) int {
		n := 0
		for p := d.Parent; p != "" && n < 64; n++ {
			p = byID[p].Parent
		}
		return n
	}
	sort.Slice(dirs, func(i, j int) bool { return depth(dirs[i]) < depth(dirs[j]) })
	plainDir := map[string]string{"": base}
	ensure := func(parentAbs, name string) (string, error) {
		p := filepath.Join(parentAbs, name)
		if st, err := os.Lstat(p); err == nil && st.IsDir() && !hasDirName(p) {
			return p, nil // existing plaintext folder (earlier partial run)
		}
		p = filepath.Join(parentAbs, uniqueName(parentAbs, name))
		return p, os.Mkdir(p, 0o755)
	}
	failed := 0
	for _, d := range dirs {
		pa, ok := plainDir[d.Parent]
		if !ok {
			failed++
			continue
		}
		p, err := ensure(pa, d.Name)
		if err != nil {
			failed++
			continue
		}
		plainDir[d.ID] = p
	}
	// 2. Decrypt every item and remove its encrypted file.
	items := st.Items()
	for i, it := range items {
		pa, ok := plainDir[it.Dir]
		if !ok {
			failed++
			continue
		}
		name := uniqueName(pa, it.Meta.Name)
		final := filepath.Join(pa, name)
		part := filepath.Join(pa, ".pfv-dec-"+vault.RandomID()[:12])
		if err := st.ExtractTo(it.ID, part); err != nil {
			os.Remove(part)
			failed++
			continue
		}
		if err := os.Rename(part, final); err != nil {
			os.Remove(part)
			failed++
			continue
		}
		os.Chmod(final, 0o644)
		if it.Meta.ModifiedAt > 0 {
			mt := time.Unix(it.Meta.ModifiedAt, 0)
			os.Chtimes(final, mt, mt)
		}
		st.DeleteItem(it.ID)
		s.vaults.setProgress(rec.ID, float64(i+1)/float64(len(items)+1))
	}
	if failed > 0 || st.ItemCount() > 0 {
		st.Flush()
		s.vaults.endJob(rec.ID, fmt.Sprintf("%d entries could not be decrypted", failed))
		return
	}
	// 3. Remove the encrypted structure and, last, the descriptor.
	for _, d := range dirs {
		if rel, ok := st.DirRelPath(d.ID); ok && !strings.Contains(rel, "/") {
			os.RemoveAll(filepath.Join(base, rel))
		}
	}
	st.WipeCaches()
	os.Remove(st.IndexPath())
	finished = true
	st.Close()
	release()
	s.vaults.forceClose(rec.ID)
	if err := os.Remove(filepath.Join(base, vault.MarkerName)); err != nil {
		s.vaults.endJob(rec.ID, "cannot remove the vault descriptor")
		return
	}
	s.DB.W.ExecContext(ctx, `DELETE FROM vaults WHERE id=?`, rec.ID)
	s.vaults.reload()
	s.vaults.mu.Lock()
	delete(s.vaults.jobs, rec.ID)
	s.vaults.mu.Unlock()
	s.Audit.Log(who.id, who.name, who.ip, "vault_decrypted", fmt.Sprintf("vault:%d", rec.ID), "")
	s.Scan.SyncTree(ctx, rec.Path, true)
	s.Hub.Publish([]string{rec.Path})
}
