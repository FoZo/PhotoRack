package vault

import (
	"bytes"
	"crypto/cipher"
	"crypto/sha256"
	"encoding/binary"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"io"
)

// PFV1 file layout (all integers big endian):
//
//	offset 0   magic "PFV1"
//	       4   version (1), flags (0), reserved (2)
//	       8   chunk size (uint32, 65536)
//	      12   file id (16 random bytes)
//	      28   nonce prefix (8 random bytes)
//	      36   metadata slot A (4096 bytes)
//	    4132   metadata slot B (4096 bytes)
//	    8228   chunks: ceil(size/65536) AES-256-GCM chunks of 65536 plaintext bytes + 16 tag
//	           (the last one is shorter; an empty file has one empty chunk)
//
// Per-file keys: contentKey = HKDF(DEK, salt=file id, "PFV1/content"), metaKey likewise with
// "PFV1/meta". Chunk i uses nonce = prefix || uint32(i) and AAD = file id || lastFlag, so
// chunks cannot be reordered, swapped between files, extended or truncated (the length of the
// file determines which chunk must carry the last-chunk flag). Each metadata slot is
// nonce(12) || GCM(seq-tagged JSON padded to a fixed size); the slot with the highest valid
// sequence number wins, which makes metadata updates (rename) crash safe without touching the
// content. The slot that is not current holds random bytes.
const (
	Magic        = "PFV1"
	ChunkSize    = 64 << 10
	tagSize      = 16
	headerFixed  = 36
	slotSize     = 4096
	slotPlain    = slotSize - 12 - tagSize
	HeaderSize   = headerFixed + 2*slotSize
	fullChunkEnc = ChunkSize + tagSize
	maxChunks    = 1 << 32
)

// Meta is the encrypted metadata block of a file.
type Meta struct {
	Seq        uint64   `json:"seq"`
	Kind       string   `json:"kind"`          // "item", "thumb" or "video"
	For        string   `json:"for,omitempty"` // item id a cache entry belongs to
	Ref        string   `json:"ref,omitempty"` // source version a cache entry was made from
	Name       string   `json:"name,omitempty"`
	Mime       string   `json:"mime,omitempty"`
	Category   string   `json:"cat,omitempty"` // image, raw, video or "" for other files
	Size       int64    `json:"size"`
	TakenAt    int64    `json:"taken,omitempty"`
	ModifiedAt int64    `json:"mod,omitempty"`
	Width      int      `json:"w,omitempty"`
	Height     int      `json:"h,omitempty"`
	DurationMs int64    `json:"dur,omitempty"`
	Lat        *float64 `json:"lat,omitempty"`
	Lon        *float64 `json:"lon,omitempty"`
	Make       string   `json:"make,omitempty"`
	Model      string   `json:"model,omitempty"`
	Lens       string   `json:"lens,omitempty"`
	ISO        int      `json:"iso,omitempty"`
	Exposure   string   `json:"exp,omitempty"`
	FNumber    float64  `json:"fn,omitempty"`
	Focal      float64  `json:"fl,omitempty"`
	Orient     int      `json:"or,omitempty"`
	VCodec     string   `json:"vc,omitempty"`
	ACodec     string   `json:"ac,omitempty"`
}

// Header is the parsed plaintext header of a PFV1 file plus its decrypted metadata.
type Header struct {
	FileID [16]byte
	Prefix [8]byte
	Meta   Meta
	slot   int // index of the slot holding Meta
}

// Version identifies the exact encrypted content of a file (changes whenever it is rewritten);
// it is used to invalidate caches and as the thumbnail version.
func (h *Header) Version() string {
	s := sha256.Sum256(append(h.FileID[:], h.Prefix[:]...))
	return hex.EncodeToString(s[:8])
}

// ID returns the file id as hex.
func (h *Header) ID() string { return hex.EncodeToString(h.FileID[:]) }

func fileKeys(dek *Key, fileID []byte) (content, meta []byte, err error) {
	if content, err = dek.Derive(fileID, "PFV1/content", KeySize); err != nil {
		return nil, nil, err
	}
	if meta, err = dek.Derive(fileID, "PFV1/meta", KeySize); err != nil {
		wipe(content)
		return nil, nil, err
	}
	return content, meta, nil
}

func chunkNonce(prefix []byte, i uint32) []byte {
	n := make([]byte, 12)
	copy(n, prefix)
	binary.BigEndian.PutUint32(n[8:], i)
	return n
}

func chunkAAD(fileID []byte, last bool) []byte {
	a := make([]byte, 17)
	copy(a, fileID)
	if last {
		a[16] = 1
	}
	return a
}

func sealSlot(g cipher.AEAD, fixed []byte, m *Meta) ([]byte, error) {
	j, err := json.Marshal(m)
	if err != nil {
		return nil, err
	}
	if len(j) > slotPlain-2 {
		return nil, errors.New("vault: metadata too large")
	}
	pt := make([]byte, slotPlain)
	binary.BigEndian.PutUint16(pt, uint16(len(j)))
	copy(pt[2:], j)
	nonce := randBytes(12)
	aad := append([]byte("PFV1/meta"), fixed...)
	out := append(nonce, g.Seal(nil, nonce, pt, aad)...)
	wipe(pt)
	if len(out) != slotSize {
		return nil, errors.New("vault: internal slot size")
	}
	return out, nil
}

func openSlot(g cipher.AEAD, fixed, slot []byte) (*Meta, bool) {
	aad := append([]byte("PFV1/meta"), fixed...)
	pt, err := g.Open(nil, slot[:12], slot[12:], aad)
	if err != nil {
		return nil, false
	}
	n := int(binary.BigEndian.Uint16(pt))
	if n > len(pt)-2 {
		return nil, false
	}
	var m Meta
	if json.Unmarshal(pt[2:2+n], &m) != nil {
		return nil, false
	}
	return &m, true
}

// Encrypt writes a complete PFV1 file for exactly size plaintext bytes read from src.
// meta.Size is set to size; the metadata sequence starts at 1.
func Encrypt(dek *Key, dst io.Writer, fileID [16]byte, meta Meta, src io.Reader, size int64) error {
	if size < 0 {
		return errors.New("vault: negative size")
	}
	ck, mk, err := fileKeys(dek, fileID[:])
	if err != nil {
		return err
	}
	defer wipe(ck)
	defer wipe(mk)
	cg, err := newGCM(ck)
	if err != nil {
		return err
	}
	mg, err := newGCM(mk)
	if err != nil {
		return err
	}
	prefix := randBytes(8)
	fixed := make([]byte, headerFixed)
	copy(fixed, Magic)
	fixed[4] = 1
	binary.BigEndian.PutUint32(fixed[8:], ChunkSize)
	copy(fixed[12:], fileID[:])
	copy(fixed[28:], prefix)
	meta.Size, meta.Seq = size, 1
	slotA, err := sealSlot(mg, fixed, &meta)
	if err != nil {
		return err
	}
	if _, err := dst.Write(fixed); err != nil {
		return err
	}
	if _, err := dst.Write(slotA); err != nil {
		return err
	}
	if _, err := dst.Write(randBytes(slotSize)); err != nil {
		return err
	}
	nChunks := (size + ChunkSize - 1) / ChunkSize
	if nChunks == 0 {
		nChunks = 1
	}
	if nChunks > maxChunks {
		return errors.New("vault: file too large")
	}
	buf := make([]byte, ChunkSize)
	out := make([]byte, 0, fullChunkEnc)
	remaining := size
	for i := int64(0); i < nChunks; i++ {
		n := int64(ChunkSize)
		if remaining < n {
			n = remaining
		}
		if _, err := io.ReadFull(src, buf[:n]); err != nil {
			wipe(buf)
			return fmt.Errorf("vault: source shorter than announced: %w", err)
		}
		remaining -= n
		last := i == nChunks-1
		out = cg.Seal(out[:0], chunkNonce(prefix, uint32(i)), buf[:n], chunkAAD(fileID[:], last))
		if _, err := dst.Write(out); err != nil {
			wipe(buf)
			return err
		}
	}
	wipe(buf)
	var probe [1]byte
	if n, _ := src.Read(probe[:]); n > 0 {
		return errors.New("vault: source longer than announced")
	}
	return nil
}

// ReaderAt is the file access needed to open a PFV1 file.
type ReaderAt interface {
	io.ReaderAt
}

// ReadHeader parses the header of a PFV1 file and decrypts its metadata.
func ReadHeader(dek *Key, r io.ReaderAt, fileSize int64) (*Header, error) {
	if fileSize < HeaderSize+tagSize {
		return nil, ErrCorrupt
	}
	hdr := make([]byte, HeaderSize)
	if _, err := r.ReadAt(hdr, 0); err != nil {
		return nil, ErrCorrupt
	}
	if string(hdr[:4]) != Magic || hdr[4] != 1 || binary.BigEndian.Uint32(hdr[8:]) != ChunkSize {
		return nil, ErrCorrupt
	}
	h := &Header{slot: -1}
	copy(h.FileID[:], hdr[12:28])
	copy(h.Prefix[:], hdr[28:36])
	_, mk, err := fileKeys(dek, h.FileID[:])
	if err != nil {
		return nil, err
	}
	defer wipe(mk)
	mg, err := newGCM(mk)
	if err != nil {
		return nil, err
	}
	for i := 0; i < 2; i++ {
		s := hdr[headerFixed+i*slotSize : headerFixed+(i+1)*slotSize]
		if m, ok := openSlot(mg, hdr[:headerFixed], s); ok && (h.slot < 0 || m.Seq > h.Meta.Seq) {
			h.Meta, h.slot = *m, i
		}
	}
	if h.slot < 0 {
		return nil, ErrCorrupt
	}
	return h, nil
}

// WriterAt is the file access needed to update metadata in place.
type WriterAt interface {
	io.ReaderAt
	io.WriterAt
	Sync() error
}

// UpdateMeta stores new metadata into the slot that is not current (crash safe) and syncs.
// Kind, size and the file's identity cannot be changed through it.
func UpdateMeta(dek *Key, f WriterAt, fileSize int64, mutate func(m *Meta)) (*Meta, error) {
	h, err := ReadHeader(dek, f, fileSize)
	if err != nil {
		return nil, err
	}
	_, mk, err := fileKeys(dek, h.FileID[:])
	if err != nil {
		return nil, err
	}
	defer wipe(mk)
	mg, err := newGCM(mk)
	if err != nil {
		return nil, err
	}
	m := h.Meta
	mutate(&m)
	m.Seq, m.Size, m.Kind = h.Meta.Seq+1, h.Meta.Size, h.Meta.Kind
	fixed := make([]byte, headerFixed)
	if _, err := f.ReadAt(fixed, 0); err != nil {
		return nil, ErrCorrupt
	}
	s, err := sealSlot(mg, fixed, &m)
	if err != nil {
		return nil, err
	}
	target := 1 - h.slot
	if _, err := f.WriteAt(s, int64(headerFixed+target*slotSize)); err != nil {
		return nil, err
	}
	if err := f.Sync(); err != nil {
		return nil, err
	}
	return &m, nil
}

// Reader provides random access to the plaintext of a PFV1 file. It implements io.Reader,
// io.Seeker and io.ReaderAt semantics for use with http.ServeContent. It is not safe for
// concurrent use. Every chunk is authenticated before any of its bytes are returned.
type Reader struct {
	r       io.ReaderAt
	g       cipher.AEAD
	Header  *Header
	size    int64
	encSize int64
	nChunks int64
	pos     int64

	cacheIdx int64
	cache    []byte
	scratch  []byte
	wiped    bool
}

// NewReader opens the content of a PFV1 file. fileSize is the size of the file on disk.
func NewReader(dek *Key, r io.ReaderAt, fileSize int64) (*Reader, error) {
	h, err := ReadHeader(dek, r, fileSize)
	if err != nil {
		return nil, err
	}
	ck, _, err := fileKeys(dek, h.FileID[:])
	if err != nil {
		return nil, err
	}
	defer wipe(ck)
	g, err := newGCM(ck)
	if err != nil {
		return nil, err
	}
	enc := fileSize - HeaderSize
	n := (enc + fullChunkEnc - 1) / fullChunkEnc
	if enc < tagSize || n < 1 {
		return nil, ErrCorrupt
	}
	lastEnc := enc - (n-1)*fullChunkEnc
	if lastEnc < tagSize {
		return nil, ErrCorrupt
	}
	size := enc - n*tagSize
	if size != h.Meta.Size {
		return nil, ErrCorrupt
	}
	return &Reader{r: r, g: g, Header: h, size: size, encSize: enc, nChunks: n, cacheIdx: -1}, nil
}

// Size returns the plaintext size.
func (r *Reader) Size() int64 { return r.size }

// Meta returns the decrypted metadata.
func (r *Reader) Meta() Meta { return r.Header.Meta }

func (r *Reader) chunk(i int64) ([]byte, error) {
	if i == r.cacheIdx {
		return r.cache, nil
	}
	off := HeaderSize + i*fullChunkEnc
	n := int64(fullChunkEnc)
	last := i == r.nChunks-1
	if last {
		n = r.encSize - i*fullChunkEnc
	}
	if cap(r.scratch) < fullChunkEnc {
		r.scratch = make([]byte, fullChunkEnc)
	}
	buf := r.scratch[:n]
	if _, err := r.r.ReadAt(buf, off); err != nil {
		return nil, ErrCorrupt
	}
	pt, err := r.g.Open(r.cache[:0:0], chunkNonce(r.Header.Prefix[:], uint32(i)), buf, chunkAAD(r.Header.FileID[:], last))
	if err != nil {
		r.cacheIdx = -1
		return nil, ErrCorrupt
	}
	wipe(r.cache)
	r.cache, r.cacheIdx = pt, i
	return pt, nil
}

// ReadAt implements io.ReaderAt.
func (r *Reader) ReadAt(p []byte, off int64) (int, error) {
	if off < 0 {
		return 0, errors.New("vault: negative offset")
	}
	n := 0
	for n < len(p) {
		if off >= r.size {
			return n, io.EOF
		}
		ci := off / ChunkSize
		c, err := r.chunk(ci)
		if err != nil {
			return n, err
		}
		in := int(off - ci*ChunkSize)
		k := copy(p[n:], c[in:])
		n += k
		off += int64(k)
	}
	return n, nil
}

// Read implements io.Reader.
func (r *Reader) Read(p []byte) (int, error) {
	if r.pos >= r.size {
		return 0, io.EOF
	}
	n, err := r.ReadAt(p, r.pos)
	r.pos += int64(n)
	if err == io.EOF && n > 0 {
		err = nil
	}
	return n, err
}

// Seek implements io.Seeker.
func (r *Reader) Seek(off int64, whence int) (int64, error) {
	var np int64
	switch whence {
	case io.SeekStart:
		np = off
	case io.SeekCurrent:
		np = r.pos + off
	case io.SeekEnd:
		np = r.size + off
	default:
		return 0, errors.New("vault: bad whence")
	}
	if np < 0 {
		return 0, errors.New("vault: negative position")
	}
	r.pos = np
	return np, nil
}

// Wipe clears buffered plaintext.
func (r *Reader) Wipe() {
	wipe(r.cache)
	wipe(r.scratch)
	r.cache, r.scratch, r.cacheIdx, r.wiped = nil, nil, -1, true
}

// ReadAll decrypts the whole content into memory (use only for small cache blobs).
func (r *Reader) ReadAll() ([]byte, error) {
	var b bytes.Buffer
	if _, err := r.Seek(0, io.SeekStart); err != nil {
		return nil, err
	}
	_, err := io.Copy(&b, r)
	return b.Bytes(), err
}

// ---- directory names ----

// SealDirName encrypts a folder name bound to the folder's on-disk (random) name.
func SealDirName(dek *Key, diskName, name string) ([]byte, error) {
	k, err := dek.Derive(nil, "PFV1/dirname", KeySize)
	if err != nil {
		return nil, err
	}
	defer wipe(k)
	g, err := newGCM(k)
	if err != nil {
		return nil, err
	}
	n := randBytes(12)
	out := append([]byte("PFD1"), n...)
	return g.Seal(out, n, []byte(name), []byte("PFV1/dir/"+diskName)), nil
}

// OpenDirName decrypts the content of a .pfvdir file.
func OpenDirName(dek *Key, diskName string, data []byte) (string, error) {
	if len(data) < 4+12+tagSize || string(data[:4]) != "PFD1" {
		return "", ErrCorrupt
	}
	k, err := dek.Derive(nil, "PFV1/dirname", KeySize)
	if err != nil {
		return "", err
	}
	defer wipe(k)
	g, err := newGCM(k)
	if err != nil {
		return "", err
	}
	pt, err := g.Open(nil, data[4:16], data[16:], []byte("PFV1/dir/"+diskName))
	if err != nil {
		return "", ErrCorrupt
	}
	return string(pt), nil
}

// ---- index ----

// SealIndex encrypts the serialized index.
func SealIndex(dek *Key, uid string, plain []byte) ([]byte, error) {
	k, err := dek.Derive(nil, "PFV1/index", KeySize)
	if err != nil {
		return nil, err
	}
	defer wipe(k)
	g, err := newGCM(k)
	if err != nil {
		return nil, err
	}
	n := randBytes(12)
	return g.Seal(append([]byte("PFI1"), n...), n, plain, []byte("PFV1/index/"+uid)), nil
}

// OpenIndex decrypts an index file.
func OpenIndex(dek *Key, uid string, data []byte) ([]byte, error) {
	if len(data) < 4+12+tagSize || string(data[:4]) != "PFI1" {
		return nil, ErrCorrupt
	}
	k, err := dek.Derive(nil, "PFV1/index", KeySize)
	if err != nil {
		return nil, err
	}
	defer wipe(k)
	g, err := newGCM(k)
	if err != nil {
		return nil, err
	}
	pt, err := g.Open(nil, data[4:16], data[16:], []byte("PFV1/index/"+uid))
	if err != nil {
		return nil, ErrCorrupt
	}
	return pt, nil
}
