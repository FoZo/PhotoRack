package develop

import (
	"bufio"
	"encoding/binary"
	"errors"
	"io"
	"math"
	"os"
	"path/filepath"
	"sort"
	"strings"
	"sync"
	"syscall"
	"time"
)

// DiskCache keeps decoded RAW images between uses and restarts: reading one back takes a fraction
// of the time LibRaw needs. The values are what LibRaw delivers, 16 bit linear, so a full-size
// image comes back exactly as it was decoded. The least recently used files go when the cache is
// full. A nil cache keeps nothing.
type DiskCache struct {
	dir string
	max int64
	mu  sync.Mutex // one writer at a time
}

// The magic changes when the decoding or the format does: older files then do not match.
const diskMagic = "PRRAW01\n"

// diskReserve is the free space the cache leaves on the volume.
const diskReserve = 2 << 30

const diskExt = ".raw16"

type diskHeader struct {
	Magic                 [8]byte
	W, H, FullW, FullH    uint32
	Baseline, Geom, Noise float32
}

// NewDiskCache returns a cache in dir of at most max bytes, or nil when max is 0.
func NewDiskCache(dir string, max int64) *DiskCache {
	if max <= 0 {
		os.RemoveAll(dir) // turned off: what it kept goes
		return nil
	}
	return &DiskCache{dir: dir, max: max}
}

func (d *DiskCache) path(key, kind string) string {
	return filepath.Join(d.dir, key+"-"+kind+diskExt)
}

func okKey(key string) bool { return key != "" && !strings.ContainsAny(key, "/\\.") }

// load returns the kept image of key ("half" or "full"), or nil.
func (d *DiskCache) load(key, kind string) *cached {
	if d == nil || !okKey(key) {
		return nil
	}
	p := d.path(key, kind)
	f, err := os.Open(p)
	if err != nil {
		return nil
	}
	defer f.Close()
	c, err := readCached(f)
	if err != nil {
		os.Remove(p)
		return nil
	}
	c.key = key
	now := time.Now()
	os.Chtimes(p, now, now) // last use
	return c
}

func readCached(f *os.File) (*cached, error) {
	var h diskHeader
	if err := binary.Read(f, binary.LittleEndian, &h); err != nil {
		return nil, err
	}
	n := int64(h.W) * int64(h.H) * 3
	st, err := f.Stat()
	if err != nil {
		return nil, err
	}
	if string(h.Magic[:]) != diskMagic || n <= 0 || n > 600_000_000 || st.Size() != int64(binary.Size(h))+2*n {
		return nil, errors.New("not a kept image")
	}
	img := &Image{W: int(h.W), H: int(h.H), Pix: make([]float32, n)}
	row := make([]byte, 256<<10)
	for i := 0; i < len(img.Pix); {
		b := row[:min(len(row), 2*(len(img.Pix)-i))]
		if _, err := io.ReadFull(f, b); err != nil {
			return nil, err
		}
		dst := img.Pix[i : i+len(b)/2]
		for j := range dst {
			dst[j] = float32(uint16(b[2*j])|uint16(b[2*j+1])<<8) * (1.0 / 65535)
		}
		i += len(dst)
	}
	return &cached{img: img, baseline: h.Baseline, geom: h.Geom, noise: h.Noise, fullW: int(h.FullW), fullH: int(h.FullH)}, nil
}

// store keeps c; failures only mean that the file is decoded again next time.
func (d *DiskCache) store(c *cached, kind string) {
	if d == nil || !okKey(c.key) {
		return
	}
	size := int64(len(c.img.Pix)) * 2
	d.mu.Lock()
	defer d.mu.Unlock()
	if size > d.max || os.MkdirAll(d.dir, 0o700) != nil {
		return
	}
	d.trim(d.max - size)
	var fs syscall.Statfs_t
	if syscall.Statfs(d.dir, &fs) != nil || int64(fs.Bavail)*int64(fs.Bsize) < size+diskReserve {
		return
	}
	f, err := os.CreateTemp(d.dir, "new-*.part")
	if err != nil {
		return
	}
	w := bufio.NewWriterSize(f, 1<<20)
	h := diskHeader{W: uint32(c.img.W), H: uint32(c.img.H), FullW: uint32(c.fullW), FullH: uint32(c.fullH),
		Baseline: c.baseline, Geom: c.geom, Noise: c.noise}
	copy(h.Magic[:], diskMagic)
	err = binary.Write(w, binary.LittleEndian, h)
	var two [2]byte
	for _, v := range c.img.Pix {
		if err != nil {
			break
		}
		binary.LittleEndian.PutUint16(two[:], uint16(math.Round(float64(clamp01(v))*65535)))
		_, err = w.Write(two[:])
	}
	if err == nil {
		err = w.Flush()
	}
	if cerr := f.Close(); err == nil {
		err = cerr
	}
	if err == nil {
		err = os.Rename(f.Name(), d.path(c.key, kind))
	}
	if err != nil {
		os.Remove(f.Name())
	}
}

// trim removes the least recently used files until at most max bytes are kept.
func (d *DiskCache) trim(max int64) {
	ents, err := os.ReadDir(d.dir)
	if err != nil {
		return
	}
	type file struct {
		path string
		size int64
		used time.Time
	}
	var files []file
	var sum int64
	for _, e := range ents {
		info, err := e.Info()
		if err != nil || e.IsDir() {
			continue
		}
		p := filepath.Join(d.dir, e.Name())
		if !strings.HasSuffix(p, diskExt) { // left by a crash: there is only one writer
			os.Remove(p)
			continue
		}
		files = append(files, file{p, info.Size(), info.ModTime()})
		sum += info.Size()
	}
	sort.Slice(files, func(i, j int) bool { return files[i].used.Before(files[j].used) })
	for _, f := range files {
		if sum <= max {
			return
		}
		if os.Remove(f.path) == nil {
			sum -= f.size
		}
	}
}

// Remove forgets the images of key.
func (d *DiskCache) Remove(key string) {
	if d == nil || !okKey(key) {
		return
	}
	d.mu.Lock()
	defer d.mu.Unlock()
	os.Remove(d.path(key, "half"))
	os.Remove(d.path(key, "full"))
}

// Sweep removes the images whose key is no longer in use.
func (d *DiskCache) Sweep(keep func(key string) bool) {
	if d == nil {
		return
	}
	ents, _ := os.ReadDir(d.dir)
	for _, e := range ents {
		if i := strings.LastIndexByte(e.Name(), '-'); strings.HasSuffix(e.Name(), diskExt) && i > 0 && !keep(e.Name()[:i]) {
			os.Remove(filepath.Join(d.dir, e.Name()))
		}
	}
}
