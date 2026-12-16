package develop

import (
	"bytes"
	"container/list"
	"context"
	"image/jpeg"
	"os"
	"sync"
)

// PreviewEdge is the longer edge of preview renders.
const PreviewEdge = 1600

// Engine decodes and renders, keeping the last few decoded previews in memory so that moving a
// slider only re-renders.
type Engine struct {
	Decode Decoder // nil = no decoder: everything fails with ErrNoDecoder

	mu    sync.Mutex
	cache map[string]*list.Element
	order *list.List // front = most recent
	full  chan struct{}
	quick chan struct{}
}

type cached struct {
	key         string
	img         *Image
	baseline    float32
	geom, noise float32 // for Denoise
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
	img, err := e.Decode(ctx, src, Decode{Half: true})
	if err != nil {
		return nil, err
	}
	halfW := img.W
	img = Downscale(img, PreviewEdge)
	// A half-size decode has one sample per color for every four sensor pixels and Downscale
	// averages further: the preview's noise is weaker and finer than the full image's.
	c := &cached{key: key, img: img, baseline: Baseline(img),
		geom: float32(img.W) / float32(2*halfW), noise: float32(img.W) / float32(halfW)}
	e.mu.Lock()
	defer e.mu.Unlock()
	if el, ok := e.cache[key]; ok { // decoded twice at the same time
		return el.Value.(*cached), nil
	}
	e.cache[key] = e.order.PushFront(c)
	for e.order.Len() > cacheEntries {
		old := e.order.Back()
		e.order.Remove(old)
		delete(e.cache, old.Value.(*cached).key)
	}
	return c, nil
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
	img, err := e.Decode(ctx, src, Decode{})
	if err != nil {
		return err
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
