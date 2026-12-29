package api

import (
	"bytes"
	"context"
	"crypto/sha1"
	"encoding/hex"
	"encoding/json"
	"io"
	"net/http"
	"os"
	"path/filepath"
	"strconv"
	"time"

	"photorack/internal/auth"
	"photorack/internal/db"
	"photorack/internal/library"
	"photorack/internal/media"
	"photorack/internal/vfs"
)

// Before 1.17.0 the app read the photos of the phone without the permission for their place, and
// Android hands out such files with the place overwritten by zeros. They reached the server that
// way. The phone still has the originals; as only a few bytes differ, it sends just the blocks
// that do, and only over bytes that are blank here: nothing but such a file can be changed.

const (
	placeMaxSizes  = 5000
	placeMaxBlocks = 8192
	placeMinBlock  = 4 << 10
	placeMaxData   = 4 << 20 // bytes of all blocks that may differ
	placeMaxBody   = 8 << 20
	placeMaxDiffer = 64 // more blocks than this differ only in another photo
	placeMaxFiles  = 20 // copies of one photo that are looked at
)

// blankFiles lists files of the given sizes that the caller may change and that have no place.
func (s *Server) blankFiles(r *http.Request, a *vfs.Access, sizes []int64, limit int) ([]library.Item, error) {
	args := make([]any, len(sizes))
	for i, n := range sizes {
		args[i] = n
	}
	sc := a.Scope("all")
	items, err := s.Lib.List(r.Context(), filterFor(getReq(r).User), library.Query{Scope: &sc,
		Where: "m.lat IS NULL AND m.size IN (" + db.Placeholders(len(sizes)) + ")", Args: args, NoFilter: true, Limit: limit, Order: "m.id"})
	if err != nil {
		return nil, err
	}
	out := items[:0]
	for _, it := range items {
		if a.RightsFor(it.Dir).Has(vfs.REdit) {
			out = append(out, it)
		}
	}
	return out, nil
}

// placesCheck tells the app which of its photos are worth comparing: those with a file of the
// same size here that has no place.
func (s *Server) placesCheck(w http.ResponseWriter, r *http.Request) error {
	var in struct {
		Sizes []int64 `json:"sizes"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	if len(in.Sizes) > placeMaxSizes {
		return errBad("at most " + strconv.Itoa(placeMaxSizes) + " sizes")
	}
	a, err := s.access(r)
	if err != nil {
		return err
	}
	out, seen := []int64{}, map[int64]bool{}
	for i := 0; i < len(in.Sizes); i += 400 {
		items, err := s.blankFiles(r, a, in.Sizes[i:min(i+400, len(in.Sizes))], 1<<20)
		if err != nil {
			return err
		}
		for _, it := range items {
			if !seen[it.Size] {
				seen[it.Size] = true
				out = append(out, it.Size)
			}
		}
	}
	writeJSON(w, 200, map[string]any{"sizes": out})
	return nil
}

type placeIn struct {
	Size      int64          `json:"size"`
	SHA1      string         `json:"sha1"`
	BlockSize int64          `json:"blockSize"`
	Blocks    []string       `json:"blocks"` // sha1 of every block of the original
	Data      map[int][]byte `json:"data"`   // the blocks asked for, base64
}

func (in *placeIn) check() error {
	if in.Size <= 0 || !sha1Re.MatchString(in.SHA1) || in.BlockSize < placeMinBlock || in.BlockSize > placeMaxData ||
		len(in.Blocks) > placeMaxBlocks || (in.Size+in.BlockSize-1)/in.BlockSize != int64(len(in.Blocks)) {
		return errBad("invalid blocks")
	}
	for i, b := range in.Data {
		if i < 0 || i >= len(in.Blocks) || int64(len(b)) != min(in.BlockSize, in.Size-int64(i)*in.BlockSize) {
			return errBad("invalid block data")
		}
		if sum := sha1.Sum(b); hex.EncodeToString(sum[:]) != in.Blocks[i] {
			return errBad("sha1 mismatch")
		}
	}
	return nil
}

// tooMany reports whether so many differing blocks rule out a photo with only its place blank.
func (in *placeIn) tooMany(blocks int) bool {
	return blocks > placeMaxDiffer || int64(blocks)*in.BlockSize > placeMaxData
}

// placesRestore puts the original of a photo in place of files here that are the same photo with
// its place blanked out. Without the needed blocks it answers which ones to send.
func (s *Server) placesRestore(w http.ResponseWriter, r *http.Request) error {
	http.NewResponseController(w).SetReadDeadline(time.Now().Add(jsonReadTimeout))
	var in placeIn
	if err := json.NewDecoder(http.MaxBytesReader(w, r.Body, placeMaxBody)).Decode(&in); err != nil {
		return errBad("invalid JSON body")
	}
	if err := in.check(); err != nil {
		return err
	}
	a, err := s.access(r)
	if err != nil {
		return err
	}
	// Reading the candidates of a long video takes its time.
	http.NewResponseController(w).SetWriteDeadline(time.Time{})
	s.placeMu.Lock()
	defer s.placeMu.Unlock()
	items, err := s.blankFiles(r, a, []int64{in.Size}, placeMaxFiles)
	if err != nil {
		return err
	}
	need, want := []int{}, map[int]bool{}
	restored := 0
	for i := range items {
		it := &items[i]
		abs, err := s.libAbs(it.Path)
		if err != nil {
			continue
		}
		differ, err := differingBlocks(r.Context(), abs, &in)
		if err != nil {
			if r.Context().Err() != nil {
				return err
			}
			continue
		}
		if len(differ) == 0 || in.tooMany(len(differ)) {
			continue // the original itself, or another photo
		}
		missing := false
		for _, b := range differ {
			if in.Data[b] == nil {
				missing = true
				if !want[b] && int64(len(need)+1)*in.BlockSize <= placeMaxData {
					want[b] = true
					need = append(need, b)
				}
			}
		}
		if missing {
			continue
		}
		ok, err := s.restoreOriginal(r, it, abs, &in, differ)
		if err != nil {
			return err
		}
		if ok {
			restored++
		}
	}
	switch {
	case restored > 0:
		writeJSON(w, 200, map[string]any{"status": "done", "restored": restored})
	case len(need) > 0 && len(in.Data) == 0:
		writeJSON(w, 200, map[string]any{"status": "need", "blocks": need})
	default:
		writeJSON(w, 200, map[string]any{"status": "none"})
	}
	return nil
}

// differingBlocks compares a file with the block sums of the original.
func differingBlocks(ctx context.Context, abs string, in *placeIn) ([]int, error) {
	f, err := os.Open(abs)
	if err != nil {
		return nil, err
	}
	defer f.Close()
	out := []int{}
	buf := make([]byte, in.BlockSize)
	for i := range in.Blocks {
		if err := ctx.Err(); err != nil {
			return nil, err
		}
		b := buf[:min(in.BlockSize, in.Size-int64(i)*in.BlockSize)]
		if _, err := io.ReadFull(f, b); err != nil {
			return nil, err
		}
		if sum := sha1.Sum(b); hex.EncodeToString(sum[:]) != in.Blocks[i] {
			out = append(out, i)
			if in.tooMany(len(out)) {
				return out, nil
			}
		}
	}
	return out, nil
}

// onlyBlanked reports whether have is orig with bytes blanked out the way Android does it: zeros,
// and in videos the type of the box with the place replaced by "free".
func onlyBlanked(have, orig []byte) bool {
	if len(have) != len(orig) {
		return false
	}
	for i := range have {
		if have[i] == orig[i] || have[i] == 0 {
			continue
		}
		free := false
		for at := max(0, i-3); at <= i && !free; at++ {
			free = bytes.HasPrefix(have[at:], []byte("free"))
		}
		if !free {
			return false
		}
	}
	return true
}

// restoreOriginal writes the original next to the file and swaps it in. The media row, its faces,
// albums and thumbnails stay: the picture is the same.
func (s *Server) restoreOriginal(r *http.Request, it *library.Item, abs string, in *placeIn, differ []int) (bool, error) {
	src, err := os.Open(abs)
	if err != nil {
		return false, nil
	}
	defer src.Close()
	st, err := src.Stat()
	if err != nil || !st.Mode().IsRegular() || st.Size() != in.Size {
		return false, nil
	}
	have := make([]byte, in.BlockSize)
	for _, b := range differ {
		h := have[:len(in.Data[b])]
		if _, err := src.ReadAt(h, int64(b)*in.BlockSize); err != nil && err != io.EOF {
			return false, nil
		}
		if !onlyBlanked(h, in.Data[b]) {
			return false, nil
		}
	}
	if err := s.checkFreeDisk(r.Context(), in.Size); err != nil {
		return false, err
	}
	tmp := filepath.Join(s.tmpDir(), "place-"+auth.RandomHex(8)+"."+it.Ext)
	defer os.Remove(tmp)
	if err := writePatched(r.Context(), src, tmp, in, differ); err != nil {
		return false, err
	}
	if sum, err := media.SHA1File(r.Context(), tmp); err != nil {
		return false, err
	} else if sum != in.SHA1 {
		return false, nil // changed while it was read, or the app's sums do not fit together
	}
	os.Chmod(tmp, st.Mode().Perm())
	// The time stays, so that for a scan the file is the one it knows.
	if err := os.Chtimes(tmp, st.ModTime(), st.ModTime()); err != nil {
		return false, err
	}
	if now, err := os.Lstat(abs); err != nil || !os.SameFile(st, now) || !now.ModTime().Equal(st.ModTime()) || now.Size() != st.Size() {
		return false, nil
	}
	fp, err := media.Fingerprint(tmp, in.Size)
	if err != nil {
		return false, err
	}
	s.keepDerived(it.FP, fp)
	if err := os.Rename(tmp, abs); err != nil {
		return false, err
	}
	// Written although the app hung up meanwhile: the file is changed already.
	ctx := context.WithoutCancel(r.Context())
	if err := s.Scan.ContentRestored(ctx, it.ID, it.FP, fp, in.SHA1); err != nil {
		return false, err
	}
	s.Jobs.MetaNow(ctx, it.ID)
	s.Jobs.Wake()
	s.mergeUpload(it.ID, it.Path, in.SHA1)
	rq := getReq(r)
	s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "place_restored", it.Path, "")
	return true, nil
}

func writePatched(ctx context.Context, src *os.File, tmp string, in *placeIn, differ []int) error {
	out, err := os.OpenFile(tmp, os.O_CREATE|os.O_EXCL|os.O_RDWR, 0o640)
	if err != nil {
		return err
	}
	defer out.Close()
	if _, err := src.Seek(0, io.SeekStart); err != nil {
		return err
	}
	if _, err := io.Copy(out, src); err != nil { // shares the blocks where the filesystem can
		return err
	}
	for _, b := range differ {
		if _, err := out.WriteAt(in.Data[b], int64(b)*in.BlockSize); err != nil {
			return err
		}
	}
	if err := ctx.Err(); err != nil {
		return err
	}
	return out.Sync()
}

// keepDerived gives the thumbnails and the converted video of a file to its new fingerprint.
func (s *Server) keepDerived(old, now string) {
	if old == "" || old == now {
		return
	}
	link := func(from, to string) {
		if fileExists(from) && !fileExists(to) {
			os.MkdirAll(filepath.Dir(to), 0o755)
			os.Link(from, to)
		}
	}
	if s.Thumbs != nil {
		for size := range media.ThumbSizes {
			link(s.Thumbs.Path(old, size), s.Thumbs.Path(now, size))
		}
	}
	if s.Trans != nil {
		link(s.Trans.Path(old), s.Trans.Path(now))
	}
}
