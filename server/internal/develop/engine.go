package develop

import (
	"bytes"
	"container/list"
	"context"
	"errors"
	"image"
	"image/jpeg"
	"os"
	"sync"
	"time"
)

// PreviewEdge is the longer edge of preview renders.
const PreviewEdge = 1600

// Engine decodes and renders, keeping the last few decoded previews in memory so that moving a
// slider only re-renders.
type Engine struct {
	Decode Decoder    // nil = no decoder: everything fails with ErrNoDecoder
	Disk   *DiskCache // nil = decoded images are kept in memory only

	mu    sync.Mutex
	cache map[string]*list.Element
	order *list.List // front = most recent
	full  chan struct{}
	quick chan struct{}

	// The last full-size decode, for detail views at 100%: one image (a 24 MP one takes about
	// 300 MB), dropped after FullIdle without use.
	big     *bigImage
	bigDrop *time.Timer
}

type bigImage struct {
	key string
	img *Image
}

// FullIdle is how long the full-size image of a detail view stays in memory after its last use.
var FullIdle = 3 * time.Minute

// MaxDetail is the largest region (pixels on each side) a detail view renders.
const MaxDetail = 4096

// Region is a part of the image, in fractions of its width and height (0..1).
type Region struct {
	X, Y, W, H float64
}

// ErrBadRegion is returned for a region outside the image or larger than MaxDetail.
var ErrBadRegion = errors.New("develop: bad detail region")

type cached struct {
	key          string
	img          *Image
	baseline     float32
	geom, noise  float32 // for Denoise
	fullW, fullH int     // the full-size image's (twice the half-size decode's)
}

const cacheEntries = 4

// NewEngine returns an engine using dec (nil when no decoder is installed).
func NewEngine(dec Decoder) *Engine {
	return &Engine{Decode: dec, cache: map[string]*list.Element{}, order: list.New(),
		full: make(chan struct{}, 1), quick: make(chan struct{}, 2)}
}

// Available reports whether RAW files can be developed.
func (e *Engine) Available() bool { return e != nil && e.Decode != nil }

func acquire(ctx context.Context, sem chan struct{}) (func(), error) {
	select {
	case sem <- struct{}{}:
		return func() { <-sem }, nil
	case <-ctx.Done():
		return nil, ctx.Err()
	}
}

// preview returns the decoded preview of src; key identifies its content (the fingerprint).
func (e *Engine) preview(ctx context.Context, key, src string) (*cached, error) {
	e.mu.Lock()
	if el, ok := e.cache[key]; ok {
		e.order.MoveToFront(el)
		c := el.Value.(*cached)
		e.mu.Unlock()
		return c, nil
	}
	e.mu.Unlock()
	release, err := acquire(ctx, e.quick)
	if err != nil {
		return nil, err
	}
	defer release()
	if c := e.Disk.load(key, "half"); c != nil {
		return e.keep(c), nil
	}
	img, err := e.Decode(ctx, src, Decode{Half: true})
	if err != nil {
		return nil, err
	}
	halfW, halfH := img.W, img.H
	img = Downscale(img, PreviewEdge)
	// A half-size decode has one sample per color for every four sensor pixels and Downscale
	// averages further: the preview's noise is weaker and finer than the full image's.
	c := &cached{key: key, img: img, baseline: Baseline(img),
		geom: float32(img.W) / float32(2*halfW), noise: float32(img.W) / float32(halfW),
		fullW: 2 * halfW, fullH: 2 * halfH}
	go e.Disk.store(c, "half") // the picture need not wait; c.img never changes
	return e.keep(c), nil
}

// keep puts c into the memory cache and returns the entry to use.
func (e *Engine) keep(c *cached) *cached {
	e.mu.Lock()
	defer e.mu.Unlock()
	if el, ok := e.cache[c.key]; ok { // decoded twice at the same time
		return el.Value.(*cached)
	}
	e.cache[c.key] = e.order.PushFront(c)
	for e.order.Len() > cacheEntries {
		old := e.order.Back()
		e.order.Remove(old)
		delete(e.cache, old.Value.(*cached).key)
	}
	return c
}

// Forget drops everything kept of the file key (it moved into a vault).
func (e *Engine) Forget(key string) {
	if e == nil {
		return
	}
	e.mu.Lock()
	if el, ok := e.cache[key]; ok {
		e.order.Remove(el)
		delete(e.cache, key)
	}
	if e.big != nil && e.big.key == key {
		e.big = nil
	}
	e.mu.Unlock()
	e.Disk.Remove(key)
}

// decodeFull returns the full-size image of src, from the disk when it is kept there.
func (e *Engine) decodeFull(ctx context.Context, key, src string) (*Image, error) {
	if c := e.Disk.load(key, "full"); c != nil {
		return c.img, nil
	}
	img, err := e.Decode(ctx, src, Decode{})
	if err != nil {
		return nil, err
	}
	e.Disk.store(&cached{key: key, img: img}, "full") // before the caller changes it
	return img, nil
}

// FullSize returns the size of the full image of a file previewed recently (about: a half-size
// decode doubled), or 0, 0.
func (e *Engine) FullSize(key string) (w, h int) {
	e.mu.Lock()
	defer e.mu.Unlock()
	if el, ok := e.cache[key]; ok {
		c := el.Value.(*cached)
		return c.fullW, c.fullH
	}
	return 0, 0
}

// Preview renders src with s at PreviewEdge as a JPEG.
func (e *Engine) Preview(ctx context.Context, key, src string, s Settings) ([]byte, error) {
	if !e.Available() {
		return nil, ErrNoDecoder
	}
	c, err := e.preview(ctx, key, src)
	if err != nil {
		return nil, err
	}
	img := c.img
	if s.Denoise > 0 {
		img = img.Clone() // the cached preview stays as decoded
		Denoise(img, s.Denoise, c.geom, c.noise)
	}
	var buf bytes.Buffer
	if err := jpeg.Encode(&buf, Render(img, s, c.baseline), &jpeg.Options{Quality: 85}); err != nil {
		return nil, err
	}
	return buf.Bytes(), nil
}

// fullImage returns the full-size decode of src, keeping it for the next detail views.
func (e *Engine) fullImage(ctx context.Context, key, src string) (*Image, error) {
	if img := e.cachedFull(key); img != nil {
		return img, nil
	}
	release, err := acquire(ctx, e.full) // a full-size image takes a lot of memory: one at a time
	if err != nil {
		return nil, err
	}
	defer release()
	if img := e.cachedFull(key); img != nil { // decoded while this one waited
		return img, nil
	}
	e.dropFull() // never two full-size images at once
	img, err := e.decodeFull(ctx, key, src)
	if err != nil {
		return nil, err
	}
	e.mu.Lock()
	e.big = &bigImage{key: key, img: img}
	e.mu.Unlock()
	e.touchFull()
	return img, nil
}

func (e *Engine) cachedFull(key string) *Image {
	e.mu.Lock()
	defer e.mu.Unlock()
	if e.big == nil || e.big.key != key {
		return nil
	}
	if e.bigDrop != nil {
		e.bigDrop.Reset(FullIdle)
	}
	return e.big.img
}

// touchFull (re)starts the idle timer of the full-size image.
func (e *Engine) touchFull() {
	e.mu.Lock()
	defer e.mu.Unlock()
	if e.bigDrop == nil {
		e.bigDrop = time.AfterFunc(FullIdle, e.dropFull)
	} else {
		e.bigDrop.Reset(FullIdle)
	}
}

// dropFull forgets the full-size image.
func (e *Engine) dropFull() {
	e.mu.Lock()
	e.big = nil
	e.mu.Unlock()
}

// takeFull returns the kept full-size image of key and forgets it (the caller may change it).
func (e *Engine) takeFull(key string) *Image {
	e.mu.Lock()
	defer e.mu.Unlock()
	if e.big == nil || e.big.key != key {
		return nil
	}
	img := e.big.img
	e.big = nil
	return img
}

// detailPad is the margin rendered around a detail region, so that noise reduction and
// sharpening see the pixels next to its edges as they do in the full image.
const detailPad = 64

// Detail renders region r of src at full size (one image pixel per output pixel) with s as a
// JPEG, as the saved photo will look there. The first call for a file decodes it at full size
// (seconds); the next ones only render.
func (e *Engine) Detail(ctx context.Context, key, src string, s Settings, r Region) ([]byte, error) {
	if !e.Available() {
		return nil, ErrNoDecoder
	}
	if r.W <= 0 || r.H <= 0 || r.X < 0 || r.Y < 0 || r.X+r.W > 1.0001 || r.Y+r.H > 1.0001 {
		return nil, ErrBadRegion
	}
	c, err := e.preview(ctx, key, src) // its baseline, so that the brightness matches
	if err != nil {
		return nil, err
	}
	full, err := e.fullImage(ctx, key, src)
	if err != nil {
		return nil, err
	}
	x0, y0 := int(r.X*float64(full.W)), int(r.Y*float64(full.H))
	x1, y1 := min(full.W, int((r.X+r.W)*float64(full.W)+0.5)), min(full.H, int((r.Y+r.H)*float64(full.H)+0.5))
	if x1-x0 < 1 || y1-y0 < 1 || x1-x0 > MaxDetail || y1-y0 > MaxDetail {
		return nil, ErrBadRegion
	}
	px0, py0 := max(0, x0-detailPad), max(0, y0-detailPad)
	px1, py1 := min(full.W, x1+detailPad), min(full.H, y1+detailPad)
	crop := &Image{W: px1 - px0, H: py1 - py0}
	crop.Pix = make([]float32, crop.W*crop.H*3)
	for y := py0; y < py1; y++ {
		copy(crop.Pix[(y-py0)*crop.W*3:(y-py0+1)*crop.W*3], full.Pix[(y*full.W+px0)*3:(y*full.W+px1)*3])
	}
	Denoise(crop, s.Denoise, 1, 1)
	out := Render(crop, s, c.baseline).SubImage(image.Rect(x0-px0, y0-py0, x1-px0, y1-py0))
	var buf bytes.Buffer
	if err := jpeg.Encode(&buf, out, &jpeg.Options{Quality: 90}); err != nil {
		return nil, err
	}
	return buf.Bytes(), nil
}

// RenderFile renders src at full size with s into the JPEG file out. The brightness baseline comes
// from the preview, so the result looks like what was shown while editing.
func (e *Engine) RenderFile(ctx context.Context, key, src string, s Settings, out string) error {
	if !e.Available() {
		return ErrNoDecoder
	}
	c, err := e.preview(ctx, key, src)
	if err != nil {
		return err
	}
	release, err := acquire(ctx, e.full) // a full-size image takes a lot of memory: one at a time
	if err != nil {
		return err
	}
	defer release()
	// The image of the detail views is used (and changed) when it is this file's; any other one
	// is dropped first, so that there are never two full-size images in memory.
	img := e.takeFull(key)
	e.dropFull()
	if img == nil {
		if img, err = e.decodeFull(ctx, key, src); err != nil {
			return err
		}
	}
	Denoise(img, s.Denoise, 1, 1)
	f, err := os.Create(out)
	if err != nil {
		return err
	}
	if err := jpeg.Encode(f, Render(img, s, c.baseline), &jpeg.Options{Quality: 93}); err != nil {
		f.Close()
		return err
	}
	return f.Close()
}
