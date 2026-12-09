package vault

import (
	"encoding/hex"
	"encoding/json"
	"errors"
	"io"
	"os"
	"path/filepath"
	"sort"
	"strings"
	"sync"
	"time"
)

// On-disk layout of a vault directory:
//
//	.photorack-vault        descriptor (wrapped keys, KDF parameters)
//	.pfv-index                encrypted metadata index (cache, rebuilt from the files if stale)
//	.pfv-cache/<id>-<label>.pfv   encrypted thumbnails / transcodes
//	<32 hex>.pfv              items (PFV1 files) at the vault root
//	<32 hex>/                 sub folders; real name in the encrypted <dir>/.pfvdir; nested physically
const (
	indexName  = ".pfv-index"
	cacheName  = ".pfv-cache"
	dirNameFn  = ".pfvdir"
	tmpPrefix  = ".pfv-tmp-"
	itemSuffix = ".pfv"
)

// Item is one encrypted file of the vault.
type Item struct {
	ID       string `json:"id"`
	Dir      string `json:"dir"` // folder id, "" = vault root
	Meta     Meta   `json:"meta"`
	Ver      string `json:"ver"` // content version (thumbnail/cache key)
	FileSize int64  `json:"fsize"`
	MtimeNs  int64  `json:"mt"`
}

// Dir is one encrypted folder of the vault.
type Dir struct {
	ID      string `json:"id"`
	Parent  string `json:"parent"`
	Name    string `json:"name"`
	MtimeNs int64  `json:"mt"`
}

// PlainReport lists unencrypted content found inside the vault directory.
type PlainReport struct {
	Files   []string // slash separated paths relative to the vault root
	Dirs    []string // plaintext (not yet encrypted) directories, parents before children
	Corrupt int      // files that look like items but cannot be read
}

// Store is the decrypted-on-demand model of an unlocked vault directory.
type Store struct {
	Dir string
	UID string

	dek   *Key
	mu    sync.RWMutex
	items map[string]*Item
	dirs  map[string]*Dir
	dirty bool
	plain PlainReport

	loadedAt time.Time
}

// Open loads the model of the vault in dir with the given (already unwrapped) DEK. The Store
// takes ownership of dek and wipes it in Close.
func Open(dir, uid string, dek *Key) (*Store, error) {
	s := &Store{Dir: dir, UID: uid, dek: dek, items: map[string]*Item{}, dirs: map[string]*Dir{}}
	if data, err := os.ReadFile(filepath.Join(dir, indexName)); err == nil {
		if pt, err := OpenIndex(dek, uid, data); err == nil {
			var idx struct {
				Items []*Item `json:"items"`
				Dirs  []*Dir  `json:"dirs"`
			}
			if json.Unmarshal(pt, &idx) == nil {
				for _, it := range idx.Items {
					s.items[it.ID] = it
				}
				for _, d := range idx.Dirs {
					s.dirs[d.ID] = d
				}
			}
			wipe(pt)
		}
	}
	if err := s.Load(); err != nil {
		return nil, err
	}
	return s, nil
}

// Close wipes the key and drops all decrypted metadata from memory.
func (s *Store) Close() {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.dek.Zero()
	s.items, s.dirs = map[string]*Item{}, map[string]*Dir{}
	s.plain = PlainReport{}
}

// DEK returns a clone of the data key for background work (the caller must Zero it).
func (s *Store) DEK() *Key { return s.dek.Clone() }

func isHex32(s string) bool {
	if len(s) != 32 {
		return false
	}
	_, err := hex.DecodeString(s)
	return err == nil && s == strings.ToLower(s)
}

// Load (re)scans the vault directory and rebuilds the model. Metadata of unchanged files is
// reused from the previous model (or the index) so only new or modified files are decrypted.
func (s *Store) Load() error {
	s.mu.Lock()
	defer s.mu.Unlock()
	oldItems, oldDirs := s.items, s.dirs
	s.items, s.dirs, s.plain = map[string]*Item{}, map[string]*Dir{}, PlainReport{}
	if err := s.walk("", "", oldItems, oldDirs); err != nil {
		s.items, s.dirs = oldItems, oldDirs
		return err
	}
	sort.Strings(s.plain.Files)
	s.loadedAt = time.Now()
	s.dirty = true
	return s.flushLocked()
}

func (s *Store) abs(rel string) string { return filepath.Join(s.Dir, filepath.FromSlash(rel)) }

// walk scans one folder. dirID is the folder id ("" = root) and rel its path relative to the
// vault directory.
func (s *Store) walk(dirID, rel string, oldItems map[string]*Item, oldDirs map[string]*Dir) error {
	ents, err := os.ReadDir(s.abs(rel))
	if err != nil {
		return err
	}
	for _, e := range ents {
		name := e.Name()
		child := name
		if rel != "" {
			child = rel + "/" + name
		}
		if strings.HasPrefix(name, ".") {
			if strings.HasPrefix(name, tmpPrefix) {
				os.Remove(s.abs(child)) // leftover of an interrupted write
			} else if strings.HasPrefix(name, ".pfv-dec-") || strings.HasPrefix(name, ".pfv-exp-") {
				// Plaintext partial of an interrupted decrypt/export: remove once it is clearly stale.
				if info, err := e.Info(); err == nil && time.Since(info.ModTime()) > time.Hour {
					os.Remove(s.abs(child))
				}
			}
			continue
		}
		info, err := e.Info()
		if err != nil || info.Mode()&os.ModeSymlink != 0 {
			continue // symlinks are never followed
		}
		switch {
		case info.IsDir():
			if isHex32(name) {
				if data, err := os.ReadFile(s.abs(child + "/" + dirNameFn)); err == nil {
					if dn, err := OpenDirName(s.dek, name, data); err == nil {
						s.dirs[name] = &Dir{ID: name, Parent: dirID, Name: dn, MtimeNs: info.ModTime().UnixNano()}
						if err := s.walk(name, child, oldItems, oldDirs); err != nil {
							return err
						}
						continue
					}
				}
			}
			s.plain.Dirs = append(s.plain.Dirs, child)
			s.walkPlain(child)
		case info.Mode().IsRegular():
			id := strings.TrimSuffix(name, itemSuffix)
			if strings.HasSuffix(name, itemSuffix) && isHex32(id) {
				if old, ok := oldItems[id]; ok && old.FileSize == info.Size() && old.MtimeNs == info.ModTime().UnixNano() {
					c := *old
					c.Dir = dirID
					s.items[id] = &c
					continue
				}
				it, err := s.readItem(s.abs(child), id, dirID, info)
				if err != nil {
					if errors.Is(err, ErrLocked) {
						return err
					}
					s.plain.Corrupt++
					continue
				}
				s.items[id] = it
				continue
			}
			s.plain.Files = append(s.plain.Files, child)
		}
	}
	return nil
}

// walkPlain records the plaintext files below a plaintext directory.
func (s *Store) walkPlain(rel string) {
	ents, err := os.ReadDir(s.abs(rel))
	if err != nil {
		return
	}
	for _, e := range ents {
		if strings.HasPrefix(e.Name(), ".") {
			continue
		}
		child := rel + "/" + e.Name()
		info, err := e.Info()
		if err != nil || info.Mode()&os.ModeSymlink != 0 {
			continue
		}
		if info.IsDir() {
			s.plain.Dirs = append(s.plain.Dirs, child)
			s.walkPlain(child)
		} else if info.Mode().IsRegular() {
			s.plain.Files = append(s.plain.Files, child)
		}
	}
}

func (s *Store) readItem(path, id, dirID string, info os.FileInfo) (*Item, error) {
	f, err := os.Open(path)
	if err != nil {
		return nil, err
	}
	defer f.Close()
	h, err := ReadHeader(s.dek, f, info.Size())
	if err != nil {
		return nil, err
	}
	if h.ID() != id || h.Meta.Kind != "item" {
		return nil, ErrCorrupt
	}
	return &Item{ID: id, Dir: dirID, Meta: h.Meta, Ver: h.Version(), FileSize: info.Size(), MtimeNs: info.ModTime().UnixNano()}, nil
}

// Refresh rescans the directory when the last scan is older than maxAge (it picks up files that
// were dropped into the vault directory from outside).
func (s *Store) Refresh(maxAge time.Duration) {
	s.mu.RLock()
	fresh := time.Since(s.loadedAt) < maxAge
	s.mu.RUnlock()
	if !fresh {
		s.Load()
	}
}

// Plain returns the plaintext report of the last Load.
func (s *Store) Plain() PlainReport {
	s.mu.RLock()
	defer s.mu.RUnlock()
	p := s.plain
	p.Files = append([]string(nil), p.Files...)
	p.Dirs = append([]string(nil), p.Dirs...)
	return p
}

// Flush writes the encrypted index if the model changed.
func (s *Store) Flush() error {
	s.mu.Lock()
	defer s.mu.Unlock()
	return s.flushLocked()
}

func (s *Store) flushLocked() error {
	if !s.dirty {
		return nil
	}
	var idx struct {
		Items []*Item `json:"items"`
		Dirs  []*Dir  `json:"dirs"`
	}
	for _, it := range s.items {
		idx.Items = append(idx.Items, it)
	}
	for _, d := range s.dirs {
		idx.Dirs = append(idx.Dirs, d)
	}
	pt, err := json.Marshal(idx)
	if err != nil {
		return err
	}
	defer wipe(pt)
	enc, err := SealIndex(s.dek, s.UID, pt)
	if err != nil {
		return err
	}
	if err := atomicWrite(filepath.Join(s.Dir, indexName), enc, 0o600); err != nil {
		return err
	}
	s.dirty = false
	return nil
}

// ---- path helpers (callers hold the lock) ----

func (s *Store) dirRel(id string) (string, bool) {
	if id == "" {
		return "", true
	}
	var parts []string
	for n := 0; id != ""; n++ {
		d, ok := s.dirs[id]
		if !ok || n > 64 {
			return "", false
		}
		parts = append([]string{d.ID}, parts...)
		id = d.Parent
	}
	return strings.Join(parts, "/"), true
}

func (s *Store) itemRel(it *Item) (string, bool) {
	r, ok := s.dirRel(it.Dir)
	if !ok {
		return "", false
	}
	if r == "" {
		return it.ID + itemSuffix, true
	}
	return r + "/" + it.ID + itemSuffix, true
}

// ---- queries ----

// Items returns a snapshot of all items.
func (s *Store) Items() []Item {
	s.mu.RLock()
	defer s.mu.RUnlock()
	out := make([]Item, 0, len(s.items))
	for _, it := range s.items {
		out = append(out, *it)
	}
	return out
}

// Dirs returns a snapshot of all folders.
func (s *Store) Dirs() []Dir {
	s.mu.RLock()
	defer s.mu.RUnlock()
	out := make([]Dir, 0, len(s.dirs))
	for _, d := range s.dirs {
		out = append(out, *d)
	}
	return out
}

// Item returns one item.
func (s *Store) Item(id string) (Item, bool) {
	s.mu.RLock()
	defer s.mu.RUnlock()
	it, ok := s.items[id]
	if !ok {
		return Item{}, false
	}
	return *it, true
}

// Folder returns one folder.
func (s *Store) Folder(id string) (Dir, bool) {
	s.mu.RLock()
	defer s.mu.RUnlock()
	d, ok := s.dirs[id]
	if !ok {
		return Dir{}, false
	}
	return *d, true
}

// ItemCount is the number of items in the whole vault.
func (s *Store) ItemCount() int {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return len(s.items)
}

// PathOfDir returns the logical path ("/A/B", "/" for the root) of a folder.
func (s *Store) PathOfDir(id string) (string, bool) {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.pathOfDirLocked(id)
}

func (s *Store) pathOfDirLocked(id string) (string, bool) {
	if id == "" {
		return "/", true
	}
	var parts []string
	for n := 0; id != ""; n++ {
		d, ok := s.dirs[id]
		if !ok || n > 64 {
			return "", false
		}
		parts = append([]string{d.Name}, parts...)
		id = d.Parent
	}
	return "/" + strings.Join(parts, "/"), true
}

// PathOfItem returns the logical path of an item.
func (s *Store) PathOfItem(it Item) string {
	s.mu.RLock()
	defer s.mu.RUnlock()
	p, ok := s.pathOfDirLocked(it.Dir)
	if !ok {
		p = "/"
	}
	if p == "/" {
		return "/" + it.Meta.Name
	}
	return p + "/" + it.Meta.Name
}

// ResolveDir finds a folder by logical path; "/" is the root (id "").
func (s *Store) ResolveDir(p string) (string, bool) {
	s.mu.RLock()
	defer s.mu.RUnlock()
	cur := ""
	for _, part := range strings.Split(strings.Trim(p, "/"), "/") {
		if part == "" {
			continue
		}
		found := false
		for _, d := range s.dirs {
			if d.Parent == cur && d.Name == part {
				cur, found = d.ID, true
				break
			}
		}
		if !found {
			return "", false
		}
	}
	return cur, true
}

// ResolveItem finds an item by logical path.
func (s *Store) ResolveItem(p string) (Item, bool) {
	p = strings.TrimRight(p, "/")
	i := strings.LastIndexByte(p, '/')
	if i < 0 {
		return Item{}, false
	}
	dir, ok := s.ResolveDir(p[:i+1])
	if !ok {
		return Item{}, false
	}
	s.mu.RLock()
	defer s.mu.RUnlock()
	for _, it := range s.items {
		if it.Dir == dir && it.Meta.Name == p[i+1:] {
			return *it, true
		}
	}
	return Item{}, false
}

// NameTaken reports whether a folder or item in dir already uses name (except the entry
// identified by exceptItem / exceptDir).
func (s *Store) NameTaken(dir, name, exceptItem, exceptDir string) bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.nameTakenLocked(dir, name, exceptItem, exceptDir)
}

func (s *Store) nameTakenLocked(dir, name, exceptItem, exceptDir string) bool {
	for _, d := range s.dirs {
		if d.Parent == dir && d.Name == name && d.ID != exceptDir {
			return true
		}
	}
	for _, it := range s.items {
		if it.Dir == dir && it.Meta.Name == name && it.ID != exceptItem {
			return true
		}
	}
	return false
}

// UniqueName returns name or "name (n).ext" such that it is free in dir.
func (s *Store) UniqueName(dir, name string) string {
	s.mu.RLock()
	defer s.mu.RUnlock()
	if !s.nameTakenLocked(dir, name, "", "") {
		return name
	}
	ext := filepath.Ext(name)
	base := strings.TrimSuffix(name, ext)
	if base == "" {
		base, ext = name, ""
	}
	for i := 1; i < 100000; i++ {
		c := base + " (" + itoa(i) + ")" + ext
		if !s.nameTakenLocked(dir, c, "", "") {
			return c
		}
	}
	return base + " (" + RandomID()[:8] + ")" + ext
}

func itoa(n int) string {
	b, _ := json.Marshal(n)
	return string(b)
}

// ---- folders ----

// Mkdir creates a folder below parent. The name must be unused.
func (s *Store) Mkdir(parent, name string) (*Dir, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	pr, ok := s.dirRel(parent)
	if !ok {
		return nil, ErrNotFound
	}
	if s.nameTakenLocked(parent, name, "", "") {
		return nil, ErrExists
	}
	id := RandomID()
	rel := id
	if pr != "" {
		rel = pr + "/" + id
	}
	if err := os.Mkdir(s.abs(rel), 0o755); err != nil {
		return nil, err
	}
	if err := s.writeDirName(rel, id, name); err != nil {
		os.RemoveAll(s.abs(rel))
		return nil, err
	}
	st, _ := os.Stat(s.abs(rel))
	d := &Dir{ID: id, Parent: parent, Name: name}
	if st != nil {
		d.MtimeNs = st.ModTime().UnixNano()
	}
	s.dirs[id] = d
	s.dirty = true
	return d, nil
}

// EnsureDir returns the existing folder called name below parent or creates it.
func (s *Store) EnsureDir(parent, name string) (string, error) {
	s.mu.RLock()
	for _, d := range s.dirs {
		if d.Parent == parent && d.Name == name {
			id := d.ID
			s.mu.RUnlock()
			return id, nil
		}
	}
	s.mu.RUnlock()
	d, err := s.Mkdir(parent, name)
	if err != nil {
		return "", err
	}
	return d.ID, nil
}

func (s *Store) writeDirName(rel, id, name string) error {
	enc, err := SealDirName(s.dek, id, name)
	if err != nil {
		return err
	}
	return atomicWrite(s.abs(rel+"/"+dirNameFn), enc, 0o644)
}

// RenameDir changes the logical name of a folder (the directory itself is not renamed).
func (s *Store) RenameDir(id, name string) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	d, ok := s.dirs[id]
	if !ok {
		return ErrNotFound
	}
	if s.nameTakenLocked(d.Parent, name, "", id) {
		return ErrExists
	}
	rel, _ := s.dirRel(id)
	if err := s.writeDirName(rel, id, name); err != nil {
		return err
	}
	d.Name = name
	s.dirty = true
	return nil
}

func (s *Store) isDescendant(id, ancestor string) bool {
	for n := 0; id != "" && n < 64; n++ {
		if id == ancestor {
			return true
		}
		d, ok := s.dirs[id]
		if !ok {
			return false
		}
		id = d.Parent
	}
	return false
}

// MoveDir moves a folder below another one (or the root).
func (s *Store) MoveDir(id, newParent string) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	d, ok := s.dirs[id]
	if !ok {
		return ErrNotFound
	}
	if s.isDescendant(newParent, id) {
		return errors.New("vault: cannot move a folder into itself")
	}
	if d.Parent == newParent {
		return nil
	}
	if s.nameTakenLocked(newParent, d.Name, "", id) {
		return ErrExists
	}
	old, _ := s.dirRel(id)
	pr, ok := s.dirRel(newParent)
	if !ok {
		return ErrNotFound
	}
	dst := id
	if pr != "" {
		dst = pr + "/" + id
	}
	if err := os.Rename(s.abs(old), s.abs(dst)); err != nil {
		return err
	}
	d.Parent = newParent
	s.dirty = true
	return nil
}

// DeleteDir removes a folder with everything below it, including cached derivatives.
func (s *Store) DeleteDir(id string) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	if _, ok := s.dirs[id]; !ok {
		return ErrNotFound
	}
	rel, _ := s.dirRel(id)
	for iid, it := range s.items {
		if s.isDescendant(it.Dir, id) {
			s.dropCacheLocked(iid)
			delete(s.items, iid)
		}
	}
	for did := range s.dirs {
		if s.isDescendant(did, id) {
			delete(s.dirs, did)
		}
	}
	s.dirty = true
	return os.RemoveAll(s.abs(rel))
}

// ---- items ----

func (s *Store) writeEncrypted(dirRel string, fileID [16]byte, meta Meta, src io.Reader, size int64, final string) (tmpPath string, err error) {
	dir := s.abs(dirRel)
	tmp := filepath.Join(dir, tmpPrefix+RandomID()[:12])
	f, err := os.OpenFile(tmp, os.O_WRONLY|os.O_CREATE|os.O_EXCL, 0o644)
	if err != nil {
		return "", err
	}
	if err = Encrypt(s.dek, f, fileID, meta, src, size); err == nil {
		err = f.Sync()
	}
	if cerr := f.Close(); err == nil {
		err = cerr
	}
	if err != nil {
		os.Remove(tmp)
		return "", err
	}
	return tmp, nil
}

// AddItem encrypts size bytes from src into a new item of folder dir. meta.Name must be set and
// unused in the folder (use UniqueName first).
func (s *Store) AddItem(dir string, meta Meta, src io.Reader, size int64) (*Item, error) {
	s.mu.RLock()
	dr, ok := s.dirRel(dir)
	s.mu.RUnlock()
	if !ok {
		return nil, ErrNotFound
	}
	meta.Kind = "item"
	var fid [16]byte
	copy(fid[:], randBytes(16))
	id := hex.EncodeToString(fid[:])
	tmp, err := s.writeEncrypted(dr, fid, meta, src, size, "")
	if err != nil {
		return nil, err
	}
	s.mu.Lock()
	defer s.mu.Unlock()
	if _, ok := s.dirs[dir]; dir != "" && !ok {
		os.Remove(tmp)
		return nil, ErrNotFound
	}
	if s.nameTakenLocked(dir, meta.Name, "", "") {
		os.Remove(tmp)
		return nil, ErrExists
	}
	final := filepath.Join(s.abs(dr), id+itemSuffix)
	if err := os.Rename(tmp, final); err != nil {
		os.Remove(tmp)
		return nil, err
	}
	info, err := os.Stat(final)
	if err != nil {
		return nil, err
	}
	it, err := s.readItem(final, id, dir, info)
	if err != nil {
		return nil, err
	}
	s.items[id] = it
	s.dirty = true
	c := *it
	return &c, nil
}

// ReplaceItem atomically replaces the content (and metadata) of an existing item, keeping its
// id and folder. Derived caches are dropped.
func (s *Store) ReplaceItem(id string, meta Meta, src io.Reader, size int64) (*Item, error) {
	s.mu.RLock()
	old, ok := s.items[id]
	var dr string
	if ok {
		dr, ok = s.dirRel(old.Dir)
	}
	s.mu.RUnlock()
	if !ok {
		return nil, ErrNotFound
	}
	meta.Kind = "item"
	b, _ := hex.DecodeString(id)
	var fid [16]byte
	copy(fid[:], b)
	tmp, err := s.writeEncrypted(dr, fid, meta, src, size, "")
	if err != nil {
		return nil, err
	}
	s.mu.Lock()
	defer s.mu.Unlock()
	cur, ok := s.items[id]
	if !ok {
		os.Remove(tmp)
		return nil, ErrNotFound
	}
	rel, _ := s.itemRel(cur)
	if err := os.Rename(tmp, s.abs(rel)); err != nil {
		os.Remove(tmp)
		return nil, err
	}
	s.dropCacheLocked(id)
	info, err := os.Stat(s.abs(rel))
	if err != nil {
		return nil, err
	}
	it, err := s.readItem(s.abs(rel), id, cur.Dir, info)
	if err != nil {
		return nil, err
	}
	s.items[id] = it
	s.dirty = true
	c := *it
	return &c, nil
}

func (s *Store) updateItemMeta(id string, mutate func(m *Meta), move string, doMove bool) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	it, ok := s.items[id]
	if !ok {
		return ErrNotFound
	}
	rel, _ := s.itemRel(it)
	if doMove {
		if _, ok := s.dirRel(move); !ok {
			return ErrNotFound
		}
		if s.nameTakenLocked(move, it.Meta.Name, id, "") {
			return ErrExists
		}
		npr, _ := s.dirRel(move)
		dst := id + itemSuffix
		if npr != "" {
			dst = npr + "/" + dst
		}
		if dst != rel {
			if err := os.Rename(s.abs(rel), s.abs(dst)); err != nil {
				return err
			}
			it.Dir = move
			rel = dst
		}
	}
	if mutate != nil {
		f, err := os.OpenFile(s.abs(rel), os.O_RDWR, 0)
		if err != nil {
			return err
		}
		info, _ := f.Stat()
		m, err := UpdateMeta(s.dek, f, info.Size(), mutate)
		f.Close()
		if err != nil {
			return err
		}
		it.Meta = *m
	}
	if info, err := os.Stat(s.abs(rel)); err == nil {
		it.FileSize, it.MtimeNs = info.Size(), info.ModTime().UnixNano()
	}
	s.dirty = true
	return nil
}

// RenameItem changes an item's logical name (metadata only; content is untouched).
func (s *Store) RenameItem(id, name string) error {
	s.mu.RLock()
	it, ok := s.items[id]
	taken := ok && s.nameTakenLocked(it.Dir, name, id, "")
	s.mu.RUnlock()
	if !ok {
		return ErrNotFound
	}
	if taken {
		return ErrExists
	}
	return s.updateItemMeta(id, func(m *Meta) { m.Name = name }, "", false)
}

// MoveItem moves an item to another folder.
func (s *Store) MoveItem(id, dir string) error {
	return s.updateItemMeta(id, nil, dir, true)
}

// SetItemMeta mutates the metadata of an item.
func (s *Store) SetItemMeta(id string, mutate func(m *Meta)) error {
	return s.updateItemMeta(id, mutate, "", false)
}

// DeleteItem removes an item and its cached derivatives.
func (s *Store) DeleteItem(id string) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	it, ok := s.items[id]
	if !ok {
		return ErrNotFound
	}
	rel, _ := s.itemRel(it)
	if err := os.Remove(s.abs(rel)); err != nil && !os.IsNotExist(err) {
		return err
	}
	s.dropCacheLocked(id)
	delete(s.items, id)
	s.dirty = true
	return nil
}

// OpenFile is an open item (or cache blob) with decrypting random access.
type OpenFile struct {
	*Reader
	f *os.File
}

// Close wipes buffered plaintext and closes the file.
func (o *OpenFile) Close() error {
	o.Reader.Wipe()
	return o.f.Close()
}

func (s *Store) openPath(path string) (*OpenFile, error) {
	f, err := os.Open(path)
	if err != nil {
		return nil, err
	}
	st, err := f.Stat()
	if err != nil {
		f.Close()
		return nil, err
	}
	r, err := NewReader(s.dek, f, st.Size())
	if err != nil {
		f.Close()
		return nil, err
	}
	return &OpenFile{Reader: r, f: f}, nil
}

// OpenItem opens an item for reading and verifies that header and id agree.
func (s *Store) OpenItem(id string) (*OpenFile, error) {
	s.mu.RLock()
	it, ok := s.items[id]
	var rel string
	if ok {
		rel, ok = s.itemRel(it)
	}
	s.mu.RUnlock()
	if !ok {
		return nil, ErrNotFound
	}
	o, err := s.openPath(s.abs(rel))
	if err != nil {
		return nil, err
	}
	if o.Header.ID() != id || o.Header.Meta.Kind != "item" {
		o.Close()
		return nil, ErrCorrupt
	}
	return o, nil
}

// ---- cache ----

func (s *Store) cachePath(id, label string) string {
	return filepath.Join(s.Dir, cacheName, id+"-"+label+itemSuffix)
}

// PutCache stores an encrypted derivative (thumbnail size label or "video") of an item,
// bound to the item's current content version.
func (s *Store) PutCache(id, label string, src io.Reader, size int64) error {
	s.mu.RLock()
	it, ok := s.items[id]
	var ver string
	if ok {
		ver = it.Ver
	}
	s.mu.RUnlock()
	if !ok {
		return ErrNotFound
	}
	if err := os.MkdirAll(filepath.Join(s.Dir, cacheName), 0o755); err != nil {
		return err
	}
	var fid [16]byte
	copy(fid[:], randBytes(16))
	meta := Meta{Kind: "cache", For: id, Name: label, Ref: ver}
	tmp := filepath.Join(s.Dir, cacheName, tmpPrefix+RandomID()[:12])
	f, err := os.OpenFile(tmp, os.O_WRONLY|os.O_CREATE|os.O_EXCL, 0o644)
	if err != nil {
		return err
	}
	err = Encrypt(s.dek, f, fid, meta, src, size)
	if cerr := f.Close(); err == nil {
		err = cerr
	}
	if err == nil {
		err = os.Rename(tmp, s.cachePath(id, label))
	}
	if err != nil {
		os.Remove(tmp)
	}
	return err
}

// OpenCache opens a cached derivative; ErrNotFound when missing or made from older content.
func (s *Store) OpenCache(id, label string) (*OpenFile, error) {
	s.mu.RLock()
	it, ok := s.items[id]
	var ver string
	if ok {
		ver = it.Ver
	}
	s.mu.RUnlock()
	if !ok {
		return nil, ErrNotFound
	}
	o, err := s.openPath(s.cachePath(id, label))
	if err != nil {
		if os.IsNotExist(err) {
			return nil, ErrNotFound
		}
		os.Remove(s.cachePath(id, label)) // unreadable (corrupt or foreign key): regenerate
		return nil, ErrNotFound
	}
	m := o.Header.Meta
	if m.Kind != "cache" || m.For != id || m.Name != label || m.Ref != ver {
		o.Close()
		os.Remove(s.cachePath(id, label))
		return nil, ErrNotFound
	}
	return o, nil
}

// HasCache reports whether a current derivative exists.
func (s *Store) HasCache(id, label string) bool {
	o, err := s.OpenCache(id, label)
	if err != nil {
		return false
	}
	o.Close()
	return true
}

// DropCache removes all derivatives of an item.
func (s *Store) DropCache(id string) {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.dropCacheLocked(id)
}

func (s *Store) dropCacheLocked(id string) {
	ents, err := os.ReadDir(filepath.Join(s.Dir, cacheName))
	if err != nil {
		return
	}
	for _, e := range ents {
		if strings.HasPrefix(e.Name(), id+"-") {
			os.Remove(filepath.Join(s.Dir, cacheName, e.Name()))
		}
	}
}

// ---- plaintext helpers for encrypt/decrypt jobs ----

// RemovePlain deletes a plaintext file or empty directory by its path relative to the vault.
func (s *Store) RemovePlain(rel string) error {
	if rel == "" || strings.Contains(rel, "..") || strings.HasPrefix(rel, "/") {
		return errors.New("vault: bad path")
	}
	return os.Remove(s.abs(rel))
}

// PlainAbs returns the absolute path of a plaintext entry reported by Plain.
func (s *Store) PlainAbs(rel string) string { return s.abs(rel) }

// WipeCaches removes the whole .pfv-cache directory.
func (s *Store) WipeCaches() { os.RemoveAll(filepath.Join(s.Dir, cacheName)) }

// IndexPath is exposed for the final cleanup after a decrypt.
func (s *Store) IndexPath() string { return filepath.Join(s.Dir, indexName) }

// ExtractTo decrypts an item into a new plaintext file (mode 0644 unless the caller chmods).
func (s *Store) ExtractTo(id, dst string) error {
	o, err := s.OpenItem(id)
	if err != nil {
		return err
	}
	defer o.Close()
	f, err := os.OpenFile(dst, os.O_WRONLY|os.O_CREATE|os.O_EXCL, 0o600) // callers widen the mode once the file is complete
	if err != nil {
		return err
	}
	_, err = io.Copy(f, o)
	if cerr := f.Close(); err == nil {
		err = cerr
	}
	if err != nil {
		os.Remove(dst)
	}
	return err
}

// DirRelPath returns the on-disk path (relative to the vault) of a folder.
func (s *Store) DirRelPath(id string) (string, bool) {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.dirRel(id)
}
