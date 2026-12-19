package vault

import (
	"bytes"
	"crypto/rand"
	"errors"
	"io"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func testKDF() KDFParams { return DefaultKDF(1) }

func newDEK(t *testing.T) *Key {
	t.Helper()
	return NewKey(randBytes(32))
}

func randData(n int) []byte {
	b := make([]byte, n)
	rand.Read(b)
	return b
}

func encryptBytes(t *testing.T, dek *Key, data []byte) []byte {
	t.Helper()
	var buf bytes.Buffer
	var fid [16]byte
	copy(fid[:], randBytes(16))
	if err := Encrypt(dek, &buf, fid, Meta{Kind: "item", Name: "secret-name.jpg", Mime: "image/jpeg"}, bytes.NewReader(data), int64(len(data))); err != nil {
		t.Fatal(err)
	}
	return buf.Bytes()
}

func readAll(dek *Key, enc []byte) ([]byte, error) {
	r, err := NewReader(dek, bytes.NewReader(enc), int64(len(enc)))
	if err != nil {
		return nil, err
	}
	return io.ReadAll(r)
}

func TestRoundTripSizes(t *testing.T) {
	dek := newDEK(t)
	for _, n := range []int{0, 1, 100, ChunkSize - 1, ChunkSize, ChunkSize + 1, 2 * ChunkSize, 3*ChunkSize + 5} {
		data := randData(n)
		enc := encryptBytes(t, dek, data)
		if bytes.Contains(enc, []byte("secret-name")) {
			t.Fatal("name visible in ciphertext")
		}
		got, err := readAll(dek, enc)
		if err != nil || !bytes.Equal(got, data) {
			t.Fatalf("size %d: round trip failed: %v", n, err)
		}
		r, _ := NewReader(dek, bytes.NewReader(enc), int64(len(enc)))
		if r.Size() != int64(n) || r.Meta().Name != "secret-name.jpg" {
			t.Fatalf("size %d: bad meta", n)
		}
	}
}

func TestWrongKeyFails(t *testing.T) {
	enc := encryptBytes(t, newDEK(t), []byte("hello"))
	if _, err := readAll(newDEK(t), enc); err == nil {
		t.Fatal("wrong key accepted")
	}
}

func TestRangeReads(t *testing.T) {
	dek := newDEK(t)
	data := randData(3*ChunkSize + 1234)
	enc := encryptBytes(t, dek, data)
	r, err := NewReader(dek, bytes.NewReader(enc), int64(len(enc)))
	if err != nil {
		t.Fatal(err)
	}
	cases := [][2]int{{0, 1}, {0, ChunkSize}, {ChunkSize - 1, 2}, {ChunkSize, ChunkSize}, {ChunkSize - 10, 20}, {ChunkSize + 5, 2*ChunkSize - 7}, {len(data) - 1, 1}, {len(data) - 100, 100}, {2*ChunkSize - 1, ChunkSize + 2}}
	for _, c := range cases {
		buf := make([]byte, c[1])
		n, err := r.ReadAt(buf, int64(c[0]))
		if n != c[1] || (err != nil && err != io.EOF) {
			t.Fatalf("range %v: n=%d err=%v", c, n, err)
		}
		if !bytes.Equal(buf, data[c[0]:c[0]+c[1]]) {
			t.Fatalf("range %v: mismatch", c)
		}
	}
	// Reading past the end returns the remaining bytes and EOF.
	buf := make([]byte, 50)
	n, err := r.ReadAt(buf, int64(len(data)-10))
	if n != 10 || err != io.EOF {
		t.Fatalf("tail read: %d %v", n, err)
	}
	// Seek based reading as used by http.ServeContent.
	if _, err := r.Seek(int64(ChunkSize-3), io.SeekStart); err != nil {
		t.Fatal(err)
	}
	b6 := make([]byte, 6)
	if _, err := io.ReadFull(r, b6); err != nil || !bytes.Equal(b6, data[ChunkSize-3:ChunkSize+3]) {
		t.Fatal("seek read mismatch")
	}
	if end, _ := r.Seek(0, io.SeekEnd); end != int64(len(data)) {
		t.Fatal("seek end")
	}
}

func TestTamperPerChunk(t *testing.T) {
	dek := newDEK(t)
	data := randData(3*ChunkSize + 10)
	enc := encryptBytes(t, dek, data)
	nChunks := 4
	for i := 0; i < nChunks; i++ {
		bad := append([]byte(nil), enc...)
		bad[HeaderSize+i*fullChunkEnc+7] ^= 1
		r, err := NewReader(dek, bytes.NewReader(bad), int64(len(bad)))
		if err != nil {
			t.Fatal(err)
		}
		if _, err := io.ReadAll(r); !errors.Is(err, ErrCorrupt) {
			t.Fatalf("chunk %d tamper not detected: %v", i, err)
		}
		// Chunks before the damaged one are still readable and verified.
		if i > 0 {
			r.Seek(0, io.SeekStart)
			b := make([]byte, ChunkSize)
			if _, err := io.ReadFull(r, b); err != nil {
				t.Fatalf("intact chunk unreadable: %v", err)
			}
		}
	}
	// Tag bytes at the end.
	bad := append([]byte(nil), enc...)
	bad[len(bad)-1] ^= 1
	if _, err := readAll(dek, bad); err == nil {
		t.Fatal("tag tamper accepted")
	}
}

func TestReorderTruncateExtend(t *testing.T) {
	dek := newDEK(t)
	data := randData(3*ChunkSize + 10)
	enc := encryptBytes(t, dek, data)
	// swap chunk 0 and 1
	sw := append([]byte(nil), enc...)
	a := sw[HeaderSize : HeaderSize+fullChunkEnc]
	b := sw[HeaderSize+fullChunkEnc : HeaderSize+2*fullChunkEnc]
	tmp := append([]byte(nil), a...)
	copy(a, b)
	copy(b, tmp)
	if _, err := readAll(dek, sw); err == nil {
		t.Fatal("reordering accepted")
	}
	// truncation at a chunk boundary (drops the last chunk)
	tr := enc[:HeaderSize+3*fullChunkEnc]
	if _, err := readAll(dek, tr); err == nil {
		t.Fatal("boundary truncation accepted")
	}
	// truncation in the middle of a chunk
	if _, err := readAll(dek, enc[:len(enc)-5]); err == nil {
		t.Fatal("mid-chunk truncation accepted")
	}
	// truncation to header only
	if _, err := readAll(dek, enc[:HeaderSize]); err == nil {
		t.Fatal("header-only accepted")
	}
	// appended bytes
	if _, err := readAll(dek, append(append([]byte(nil), enc...), 0)); err == nil {
		t.Fatal("extension accepted")
	}
	// appended whole chunk copy
	ext := append(append([]byte(nil), enc...), enc[HeaderSize:HeaderSize+fullChunkEnc]...)
	if _, err := readAll(dek, ext); err == nil {
		t.Fatal("chunk append accepted")
	}
	// chunk transplanted from another file with the same key
	other := encryptBytes(t, dek, randData(3*ChunkSize+10))
	tp := append([]byte(nil), enc...)
	copy(tp[HeaderSize:HeaderSize+fullChunkEnc], other[HeaderSize:HeaderSize+fullChunkEnc])
	if _, err := readAll(dek, tp); err == nil {
		t.Fatal("transplanted chunk accepted")
	}
}

func TestHeaderTamper(t *testing.T) {
	dek := newDEK(t)
	enc := encryptBytes(t, dek, randData(1000))
	for _, off := range []int{0, 4, 9, 12, 20, 30, headerFixed + 20, headerFixed + 100} {
		bad := append([]byte(nil), enc...)
		bad[off] ^= 0x80
		// Flipping a byte in slot B (random filler) must not matter; everything else must fail.
		_, err := readAll(dek, bad)
		if err == nil {
			t.Fatalf("header byte %d tamper accepted", off)
		}
	}
	bad := append([]byte(nil), enc...)
	bad[headerFixed+slotSize+50] ^= 1
	if _, err := readAll(dek, bad); err != nil {
		t.Fatalf("unused slot damage should be harmless: %v", err)
	}
	// Replacing the metadata slot with the one of another file fails (bound to the file id).
	other := encryptBytes(t, dek, randData(1000))
	mix := append([]byte(nil), enc...)
	copy(mix[headerFixed:headerFixed+slotSize], other[headerFixed:headerFixed+slotSize])
	if _, err := readAll(dek, mix); err == nil {
		t.Fatal("foreign metadata accepted")
	}
}

func TestSourceSizeMismatch(t *testing.T) {
	dek := newDEK(t)
	var fid [16]byte
	var buf bytes.Buffer
	if err := Encrypt(dek, &buf, fid, Meta{Kind: "item"}, bytes.NewReader(make([]byte, 10)), 20); err == nil {
		t.Fatal("short source accepted")
	}
	if err := Encrypt(dek, &bytes.Buffer{}, fid, Meta{Kind: "item"}, bytes.NewReader(make([]byte, 30)), 20); err == nil {
		t.Fatal("long source accepted")
	}
}

func TestUpdateMetaCrashSafe(t *testing.T) {
	dek := newDEK(t)
	data := randData(5000)
	enc := encryptBytes(t, dek, data)
	path := filepath.Join(t.TempDir(), "x.pfv")
	os.WriteFile(path, enc, 0o600)
	f, _ := os.OpenFile(path, os.O_RDWR, 0)
	defer f.Close()
	st, _ := f.Stat()
	m, err := UpdateMeta(dek, f, st.Size(), func(m *Meta) { m.Name = "renamed.jpg"; m.Size = 1; m.Kind = "x" })
	if err != nil || m.Name != "renamed.jpg" || m.Seq != 2 || m.Size != 5000 || m.Kind != "item" {
		t.Fatalf("update: %+v %v", m, err)
	}
	h, _ := ReadHeader(dek, f, st.Size())
	if h.Meta.Name != "renamed.jpg" {
		t.Fatal("new meta not current")
	}
	// Damage the new slot: the old one must take over.
	raw, _ := os.ReadFile(path)
	raw[headerFixed+slotSize+30] ^= 1
	h, err = ReadHeader(dek, bytes.NewReader(raw), int64(len(raw)))
	if err != nil || h.Meta.Name != "secret-name.jpg" {
		t.Fatalf("fallback failed: %v", err)
	}
	if got, err := readAll(dek, raw); err != nil || !bytes.Equal(got, data) {
		t.Fatal("content unreadable after meta damage")
	}
}

func TestKeyWipe(t *testing.T) {
	dek := newDEK(t)
	enc := encryptBytes(t, dek, []byte("x"))
	c := dek.Clone()
	dek.Zero()
	if _, err := readAll(dek, enc); !errors.Is(err, ErrLocked) {
		t.Fatalf("wiped key still usable: %v", err)
	}
	if _, err := readAll(c, enc); err != nil {
		t.Fatalf("clone broken by wiping original: %v", err)
	}
	if dek.Live() || !c.Live() {
		t.Fatal("liveness")
	}
}

func TestDescriptorUnlockVariants(t *testing.T) {
	d, dek, rk, err := Create("correct horse battery", testKDF())
	if err != nil {
		t.Fatal(err)
	}
	if len(strings.Split(rk, "-")) != 8 {
		t.Fatalf("recovery key format: %s", rk)
	}
	k1, err := d.UnlockPassword("correct horse battery")
	if err != nil || !k1.Equal(dek) {
		t.Fatalf("password unlock: %v", err)
	}
	if _, err := d.UnlockPassword("wrong password!!"); !errors.Is(err, ErrBadSecret) {
		t.Fatalf("wrong password: %v", err)
	}
	k2, err := d.UnlockRecovery(strings.ToLower(strings.ReplaceAll(rk, "-", " ")))
	if err != nil || !k2.Equal(dek) {
		t.Fatalf("recovery unlock: %v", err)
	}
	// A typo is caught by the checksum, a different valid key by the GCM tag.
	typo := []byte(rk)
	typo[0] = map[byte]byte{'A': 'B'}[typo[0]]
	if typo[0] == 0 {
		typo[0] = 'A'
	}
	if _, err := d.UnlockRecovery(string(typo)); err == nil {
		t.Fatal("typo accepted")
	}
	other := FormatRecoveryKey(randBytes(32))
	if _, err := d.UnlockRecovery(other); !errors.Is(err, ErrBadSecret) {
		t.Fatal("foreign recovery key accepted")
	}
	// Devices.
	id, key, err := d.AddDevice(dek, "Pixel", "")
	if err != nil {
		t.Fatal(err)
	}
	k3, err := d.UnlockDevice(id, key, "")
	if err != nil || !k3.Equal(dek) {
		t.Fatalf("device unlock: %v", err)
	}
	if _, err := d.UnlockDevice(id, "AAAA", ""); err == nil {
		t.Fatal("bad device key accepted")
	}
	if _, err := d.UnlockDevice("d_00000000", key, ""); err == nil {
		t.Fatal("unknown device accepted")
	}
	// A PIN device needs both its key and its PIN.
	pid, pkey, err := d.AddDevice(dek, "Pixel PIN", "1397")
	if err != nil {
		t.Fatal(err)
	}
	if k, err := d.UnlockDevice(pid, pkey, "1397"); err != nil || !k.Equal(dek) {
		t.Fatalf("PIN device unlock: %v", err)
	}
	for _, pin := range []string{"", "1398"} {
		if _, err := d.UnlockDevice(pid, pkey, pin); err == nil {
			t.Fatalf("PIN %q accepted", pin)
		}
	}
	if _, err := d.UnlockDevice(id, key, "1397"); err != nil {
		t.Fatal("a PIN given to a device without one must not matter")
	}
	if ok, pin := d.DevicePIN(pid); !ok || !pin {
		t.Fatal("DevicePIN")
	}
	// Persistence round trip.
	dir := t.TempDir()
	if err := d.Write(dir); err != nil {
		t.Fatal(err)
	}
	d2, err := ReadDescriptor(dir)
	if err != nil {
		t.Fatal(err)
	}
	if k, err := d2.UnlockPassword("correct horse battery"); err != nil || !k.Equal(dek) {
		t.Fatal("reloaded descriptor")
	}
	if !d2.RemoveDevice(id) || d2.RemoveDevice(id) {
		t.Fatal("remove device")
	}
	if _, err := d2.UnlockDevice(id, key, ""); err == nil {
		t.Fatal("revoked device unlocks")
	}
	// Password change keeps DEK, invalidates old password, new salt.
	oldSalt := append([]byte(nil), d2.KDF.Salt...)
	nk := testKDF()
	if err := d2.SetPassword(dek, "another long password", nk); err != nil {
		t.Fatal(err)
	}
	if _, err := d2.UnlockPassword("correct horse battery"); err == nil {
		t.Fatal("old password still works")
	}
	if k, err := d2.UnlockPassword("another long password"); err != nil || !k.Equal(dek) {
		t.Fatal("new password")
	}
	if bytes.Equal(oldSalt, d2.KDF.Salt) {
		t.Fatal("salt reused")
	}
	// Recovery rotation invalidates the old key.
	rk2, err := d2.RotateRecovery(dek)
	if err != nil || rk2 == rk {
		t.Fatal("rotate")
	}
	if _, err := d2.UnlockRecovery(rk); err == nil {
		t.Fatal("old recovery key still works")
	}
	if k, err := d2.UnlockRecovery(rk2); err != nil || !k.Equal(dek) {
		t.Fatal("new recovery key")
	}
	// A wrap of vault A cannot be transplanted into vault B (AAD binds the vault id).
	dB, _, _, _ := Create("some other password", testKDF())
	dB.Password = d2.Password
	dB.KDF = d2.KDF
	if _, err := dB.UnlockPassword("another long password"); err == nil {
		t.Fatal("wrap transplant accepted")
	}
}

func TestKDFParams(t *testing.T) {
	p := testKDF()
	if err := p.Validate(); err != nil {
		t.Fatal(err)
	}
	bad := []KDFParams{{Alg: "scrypt"}, func() KDFParams { q := p; q.MemoryKiB = 1; return q }(), func() KDFParams { q := p; q.Time = 0; return q }(),
		func() KDFParams { q := p; q.MemoryKiB = MaxMemoryKiB + 1; return q }(), func() KDFParams { q := p; q.Salt = []byte{1}; return q }()}
	for i, q := range bad {
		if q.Validate() == nil {
			t.Fatalf("bad params %d accepted", i)
		}
		if _, err := q.DeriveKey("x"); err == nil {
			t.Fatalf("bad params %d derived", i)
		}
	}
	if !p.Same(p) || p.Same(DefaultKDF(1)) {
		t.Fatal("Same")
	}
	if DefaultKDF(256).MemoryKiB != 256<<10 || DefaultKDF(256).Time != 3 || DefaultKDF(256).Threads != 2 {
		t.Fatal("defaults")
	}
	// Different salts give different keys; params in the descriptor are honoured.
	k1, _ := p.DeriveKey("pw")
	q := p
	q.Salt = randBytes(16)
	k2, _ := q.DeriveKey("pw")
	if bytes.Equal(k1, k2) {
		t.Fatal("salt ignored")
	}
	// A descriptor with out-of-bounds params is rejected on parse.
	d, _, _, _ := Create("passwordpassword", p)
	d.KDF.MemoryKiB = 1
	dir := t.TempDir()
	d.Write(dir)
	if _, err := ReadDescriptor(dir); !errors.Is(err, ErrBadKDF) {
		t.Fatalf("parse: %v", err)
	}
}

func TestStoreLifecycle(t *testing.T) {
	dir := t.TempDir()
	d, dek, _, _ := Create("passwordpassword", testKDF())
	d.Write(dir)
	st, err := Open(dir, d.ID, dek.Clone())
	if err != nil {
		t.Fatal(err)
	}
	data := randData(150000)
	it, err := st.AddItem("", Meta{Name: "IMG_0001.jpg", Mime: "image/jpeg", Category: "image"}, bytes.NewReader(data), int64(len(data)))
	if err != nil {
		t.Fatal(err)
	}
	if _, err := st.AddItem("", Meta{Name: "IMG_0001.jpg"}, bytes.NewReader(nil), 0); !errors.Is(err, ErrExists) {
		t.Fatalf("duplicate name: %v", err)
	}
	trip, err := st.Mkdir("", "Trip 2024")
	if err != nil {
		t.Fatal(err)
	}
	if err := st.MoveItem(it.ID, trip.ID); err != nil {
		t.Fatal(err)
	}
	if err := st.RenameItem(it.ID, "Beach.jpg"); err != nil {
		t.Fatal(err)
	}
	if err := st.PutCache(it.ID, "sm", bytes.NewReader([]byte("thumbdata")), 9); err != nil {
		t.Fatal(err)
	}
	if err := st.Flush(); err != nil {
		t.Fatal(err)
	}
	// Nothing readable on disk.
	var all []byte
	filepath.Walk(dir, func(p string, i os.FileInfo, err error) error {
		rel, _ := filepath.Rel(dir, p)
		all = append(all, []byte(rel+"\n")...)
		if i != nil && i.Mode().IsRegular() && rel != MarkerName {
			b, _ := os.ReadFile(p)
			all = append(all, b...)
		}
		return nil
	})
	for _, s := range []string{"IMG_0001", "Beach", "Trip 2024", "image/jpeg", "thumbdata"} {
		if bytes.Contains(all, []byte(s)) {
			t.Fatalf("plaintext %q found on disk", s)
		}
	}
	st.Close()
	// Reopen from index and from scratch.
	for _, dropIndex := range []bool{false, true} {
		if dropIndex {
			os.Remove(filepath.Join(dir, indexName))
		}
		k, _ := d.UnlockPassword("passwordpassword")
		st2, err := Open(dir, d.ID, k)
		if err != nil {
			t.Fatal(err)
		}
		got, ok := st2.ResolveItem("/Trip 2024/Beach.jpg")
		if !ok || got.ID != it.ID {
			t.Fatalf("resolve (dropIndex=%v) failed", dropIndex)
		}
		o, err := st2.OpenItem(got.ID)
		if err != nil {
			t.Fatal(err)
		}
		b, err := io.ReadAll(o)
		o.Close()
		if err != nil || !bytes.Equal(b, data) {
			t.Fatal("content mismatch after reopen")
		}
		c, err := st2.OpenCache(it.ID, "sm")
		if err != nil {
			t.Fatal(err)
		}
		cb, _ := c.ReadAll()
		c.Close()
		if string(cb) != "thumbdata" {
			t.Fatal("cache content")
		}
		// Rewriting the item invalidates the cache.
		if _, err := st2.ReplaceItem(it.ID, got.Meta, bytes.NewReader([]byte("new")), 3); err != nil {
			t.Fatal(err)
		}
		if st2.HasCache(it.ID, "sm") {
			t.Fatal("stale cache survived")
		}
		if err := st2.RenameDir(trip.ID, "Holiday"); err != nil {
			t.Fatal(err)
		}
		if p, _ := st2.PathOfDir(trip.ID); p != "/Holiday" {
			t.Fatalf("dir path %s", p)
		}
		if err := st2.RenameDir(trip.ID, "Trip 2024"); err != nil {
			t.Fatal(err)
		}
		if err := st2.MoveDir(trip.ID, trip.ID); err == nil {
			t.Fatal("move into itself")
		}
		sub, _ := st2.Mkdir(trip.ID, "Sub")
		if err := st2.MoveDir(trip.ID, sub.ID); err == nil {
			t.Fatal("move into descendant")
		}
		if err := st2.DeleteDir(trip.ID); err != nil {
			t.Fatal(err)
		}
		if st2.ItemCount() != 0 || len(st2.Dirs()) != 0 {
			t.Fatal("delete dir left entries")
		}
		st2.Close()
		// re-add for the next iteration
		k2, _ := d.UnlockPassword("passwordpassword")
		st3, _ := Open(dir, d.ID, k2)
		trip, _ = st3.Mkdir("", "Trip 2024")
		it2, _ := st3.AddItem(trip.ID, Meta{Name: "Beach.jpg"}, bytes.NewReader(data), int64(len(data)))
		it = it2
		st3.PutCache(it.ID, "sm", bytes.NewReader([]byte("thumbdata")), 9)
		st3.Flush()
		st3.Close()
	}
}

func TestStorePlaintextAndWrongKey(t *testing.T) {
	dir := t.TempDir()
	d, dek, _, _ := Create("passwordpassword", testKDF())
	d.Write(dir)
	os.WriteFile(filepath.Join(dir, "dropped.jpg"), []byte("plain"), 0o644)
	os.MkdirAll(filepath.Join(dir, "Album", "Deep"), 0o755)
	os.WriteFile(filepath.Join(dir, "Album", "Deep", "x.png"), []byte("plain"), 0o644)
	os.Symlink("/etc/passwd", filepath.Join(dir, "link.jpg"))
	os.WriteFile(filepath.Join(dir, strings.Repeat("a", 32)+".pfv"), []byte("garbage"), 0o644)
	os.WriteFile(filepath.Join(dir, tmpPrefix+"leftover"), []byte("x"), 0o644)
	st, err := Open(dir, d.ID, dek.Clone())
	if err != nil {
		t.Fatal(err)
	}
	p := st.Plain()
	if len(p.Files) != 2 || len(p.Dirs) != 2 || p.Corrupt != 1 {
		t.Fatalf("plain report: %+v", p)
	}
	if _, err := os.Stat(filepath.Join(dir, tmpPrefix+"leftover")); err == nil {
		t.Fatal("leftover temp not swept")
	}
	// A foreign key sees no items and cannot read names.
	it, _ := st.AddItem("", Meta{Name: "a.jpg"}, bytes.NewReader([]byte("abc")), 3)
	st.Close()
	st2, err := Open(dir, d.ID, newDEK(t))
	if err != nil {
		t.Fatal(err)
	}
	if st2.ItemCount() != 0 {
		t.Fatal("foreign key listed items")
	}
	if _, err := st2.OpenItem(it.ID); err == nil {
		t.Fatal("foreign key opened item")
	}
}
