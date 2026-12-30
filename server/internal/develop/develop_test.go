package develop

import (
	"bytes"
	"context"
	"errors"
	"image/jpeg"
	"math"
	"os"
	"path/filepath"
	"sync/atomic"
	"testing"
)

// gradient is a linear test image: brightness grows from left to right, a red stripe on top.
func gradient(w, h int) *Image {
	img := &Image{W: w, H: h, Pix: make([]float32, w*h*3)}
	for y := range h {
		for x := range w {
			v := float32(x) / float32(w-1)
			i := (y*w + x) * 3
			if y < h/4 {
				img.Pix[i], img.Pix[i+1], img.Pix[i+2] = v, v*0.1, v*0.1
			} else {
				img.Pix[i], img.Pix[i+1], img.Pix[i+2] = v, v, v
			}
		}
	}
	return img
}

func luma(t *testing.T, s Settings, img *Image, x, y int) float64 {
	t.Helper()
	out := Render(img, s, Baseline(img))
	o := out.PixOffset(x, y)
	return 0.2126*float64(out.Pix[o]) + 0.7152*float64(out.Pix[o+1]) + 0.0722*float64(out.Pix[o+2])
}

func TestValidate(t *testing.T) {
	ok := Settings{Exposure: 1.5, Shadows: 50, Curves: Curves{RGB: []Point{{0, 0}, {0.5, 0.6}, {1, 1}}}}
	if err := ok.Validate(); err != nil {
		t.Fatal(err)
	}
	for _, s := range []Settings{
		{Exposure: 6},
		{Contrast: 101},
		{Curves: Curves{R: []Point{{0, 0}}}},
		{Curves: Curves{G: []Point{{0.5, 0}, {0.4, 1}}}},
		{Curves: Curves{B: []Point{{0, 0}, {1, 1.2}}}},
		{HSL: HSL{Hue: [8]int{0, 0, 0, -101}}},
	} {
		if err := s.Validate(); !errors.Is(err, ErrBad) {
			t.Errorf("%+v accepted", s)
		}
	}
}

func TestReadPPM(t *testing.T) {
	data := append([]byte("P6\n# comment\n2 1\n65535\n"), 0xff, 0xff, 0, 0, 0x80, 0, 0, 0, 0, 0, 0xff, 0xff)
	img, err := ReadPPM(bytes.NewReader(data))
	if err != nil {
		t.Fatal(err)
	}
	if img.W != 2 || img.H != 1 || img.Pix[0] != 1 || img.Pix[1] != 0 || img.Pix[5] != 1 || img.Pix[2] < 0.49 || img.Pix[2] > 0.51 {
		t.Fatalf("%+v", img)
	}
	if _, err := ReadPPM(bytes.NewReader([]byte("P5\n1 1\n255\n\x00"))); err == nil {
		t.Fatal("P5 accepted")
	}
	if _, err := ReadPPM(bytes.NewReader([]byte("P6\n2 2\n255\n\x00\x00"))); err == nil {
		t.Fatal("short data accepted")
	}
}

func TestCurveLUT(t *testing.T) {
	if newLUT([]Point{{0, 0}, {1, 1}}) != nil || newLUT(nil) != nil {
		t.Fatal("identity curve must be nil")
	}
	l := newLUT([]Point{{0, 0}, {0.25, 0.4}, {1, 1}})
	if v := l.at(0.25); v < 0.39 || v > 0.41 {
		t.Fatalf("curve misses its point: %v", v)
	}
	for i := 1; i < lutSize; i++ {
		if l[i] < l[i-1] {
			t.Fatalf("curve not monotone at %d", i)
		}
	}
}

func TestRenderAdjustments(t *testing.T) {
	img := gradient(400, 200)
	base := Settings{}
	dark, mid, bright := luma(t, base, img, 40, 150), luma(t, base, img, 200, 150), luma(t, base, img, 390, 150)
	if !(dark < mid && mid < bright) {
		t.Fatalf("neutral render not ordered: %v %v %v", dark, mid, bright)
	}
	if v := luma(t, Settings{Exposure: 1}, img, 200, 150); v <= mid {
		t.Errorf("exposure +1 did not brighten: %v <= %v", v, mid)
	}
	if v := luma(t, Settings{Shadows: 100}, img, 40, 150); v <= dark+3 {
		t.Errorf("shadows +100 did not lift the dark side: %v vs %v", v, dark)
	}
	if v := luma(t, Settings{Highlights: -100}, img, 390, 150); v >= bright-3 {
		t.Errorf("highlights -100 did not darken the bright side: %v vs %v", v, bright)
	}
	if v := luma(t, Settings{Blacks: -100}, img, 40, 150); v >= dark {
		t.Errorf("blacks -100 did not deepen the dark side: %v vs %v", v, dark)
	}
	if v := luma(t, Settings{Curves: Curves{RGB: []Point{{0, 0}, {0.5, 0.75}, {1, 1}}}}, img, 200, 150); v <= mid {
		t.Errorf("raised curve did not brighten: %v <= %v", v, mid)
	}
	// Saturation -100 on red makes the red stripe grey; the grey part stays as it was.
	s := Settings{HSL: HSL{Saturation: [8]int{-100}}}
	out := Render(img, s, Baseline(img))
	o := out.PixOffset(300, 10)
	if r, g := int(out.Pix[o]), int(out.Pix[o+1]); r-g > 4 {
		t.Errorf("red still colorful: r=%d g=%d", r, g)
	}
	if v := luma(t, s, img, 200, 150); v != mid {
		t.Errorf("grey changed by a red adjustment: %v vs %v", v, mid)
	}
	// Warmer makes a grey redder and less blue, at about the same brightness.
	warm := Render(img, Settings{Temperature: 60}, Baseline(img))
	o = warm.PixOffset(200, 150)
	if r, b := int(warm.Pix[o]), int(warm.Pix[o+2]); r <= b+10 {
		t.Errorf("temperature +60 not warmer: r=%d b=%d", r, b)
	}
	if v := luma(t, Settings{Temperature: 60}, img, 200, 150); v < mid-12 || v > mid+12 {
		t.Errorf("temperature changed brightness: %v vs %v", v, mid)
	}
	// Saturation -100 makes everything grey; vibrance +100 makes the red stripe stronger.
	grey := Render(img, Settings{Saturation: -100}, Baseline(img))
	o = grey.PixOffset(300, 10)
	if r, g := int(grey.Pix[o]), int(grey.Pix[o+1]); r-g > 2 {
		t.Errorf("saturation -100 left color: r=%d g=%d", r, g)
	}
	// Sharpening raises the contrast at an edge and leaves flat areas alone.
	edge := &Image{W: 40, H: 20, Pix: make([]float32, 40*20*3)}
	for y := range 20 {
		for x := 20; x < 40; x++ {
			for c := range 3 {
				edge.Pix[(y*40+x)*3+c] = 0.5
			}
		}
		for x := range 20 {
			for c := range 3 {
				edge.Pix[(y*40+x)*3+c] = 0.1
			}
		}
	}
	plain, sharp := Render(edge, Settings{}, 1), Render(edge, Settings{Sharpen: 100}, 1)
	if a, b := sharp.Pix[sharp.PixOffset(20, 10)], plain.Pix[plain.PixOffset(20, 10)]; a <= b {
		t.Errorf("edge not sharpened: %d <= %d", a, b)
	}
	if a, b := sharp.Pix[sharp.PixOffset(5, 10)], plain.Pix[plain.PixOffset(5, 10)]; a != b {
		t.Errorf("flat area changed by sharpening: %d vs %d", a, b)
	}
}

// A barely tinted white stays white, whatever the color mixer does to its color.
func TestHSLNearWhite(t *testing.T) {
	all := func(v int) (a [8]int) {
		for i := range a {
			a[i] = v
		}
		return a
	}
	a := newHSLAdjust(HSL{Saturation: all(100), Luminance: all(-100)})
	for _, c := range [][3]float32{{0.97, 0.97, 1}, {1, 0.97, 0.97}, {0.97, 1, 0.98}} {
		r, g, b := a.apply(c[0], c[1], c[2])
		if min(r, g, b) < 0.88 {
			t.Errorf("%v became %.2f %.2f %.2f", c, r, g, b)
		}
	}
	// A real color still gets much darker.
	if r, g, b := a.apply(0.2, 0.4, 0.8); max(r, g, b) > 0.7 {
		t.Errorf("blue became %.2f %.2f %.2f", r, g, b)
	}
}

func TestEngineCachesPreview(t *testing.T) {
	var calls atomic.Int32
	e := NewEngine(func(ctx context.Context, src string, o Decode) (*Image, error) {
		calls.Add(1)
		if o.Half {
			return gradient(200, 100), nil
		}
		return gradient(400, 200), nil
	})
	ctx := context.Background()
	for i := range 3 {
		b, err := e.Preview(ctx, "fp1", "x.dng", Settings{Exposure: float64(i) / 2})
		if err != nil {
			t.Fatal(err)
		}
		if _, err := jpeg.Decode(bytes.NewReader(b)); err != nil {
			t.Fatal(err)
		}
	}
	if calls.Load() != 1 {
		t.Fatalf("decoded %d times for three previews", calls.Load())
	}
	if w, h := e.FullSize("fp1"); w != 400 || h != 200 {
		t.Fatalf("full size %dx%d", w, h)
	}
	out := filepath.Join(t.TempDir(), "out.jpg")
	if err := e.RenderFile(ctx, "fp1", "x.dng", Settings{}, out); err != nil {
		t.Fatal(err)
	}
	f, _ := os.Open(out)
	defer f.Close()
	cfg, err := jpeg.DecodeConfig(f)
	if err != nil || cfg.Width != 400 || cfg.Height != 200 {
		t.Fatalf("full render %+v %v", cfg, err)
	}
	// A detail view decodes the full size once and renders only the region, pixel for pixel.
	before := calls.Load()
	for range 2 {
		b, err := e.Detail(ctx, "fp1", "x.dng", Settings{Denoise: 30, Sharpen: 20}, Region{X: 0.25, Y: 0.5, W: 0.25, H: 0.5})
		if err != nil {
			t.Fatal(err)
		}
		cfg, err := jpeg.DecodeConfig(bytes.NewReader(b))
		if err != nil || cfg.Width != 100 || cfg.Height != 100 {
			t.Fatalf("detail %+v %v", cfg, err)
		}
	}
	if calls.Load() != before+1 {
		t.Fatalf("%d decodes for two detail views", calls.Load()-before)
	}
	if _, err := e.Detail(ctx, "fp1", "x.dng", Settings{}, Region{X: 0.9, Y: 0, W: 0.5, H: 0.5}); !errors.Is(err, ErrBadRegion) {
		t.Fatalf("region outside the image: %v", err)
	}
	// Saving uses the kept full-size image instead of decoding again, and frees it.
	before = calls.Load()
	if err := e.RenderFile(ctx, "fp1", "x.dng", Settings{}, out); err != nil {
		t.Fatal(err)
	}
	if calls.Load() != before || e.cachedFull("fp1") != nil {
		t.Fatalf("save after detail: %d decodes, kept %v", calls.Load()-before, e.cachedFull("fp1") != nil)
	}
	if NewEngine(nil).Available() {
		t.Fatal("an engine without decoder is available")
	}
	if _, err := NewEngine(nil).Preview(ctx, "k", "x", Settings{}); !errors.Is(err, ErrNoDecoder) {
		t.Fatal(err)
	}
}

func TestDenoise(t *testing.T) {
	// A flat grey with noise and a sharp step in the middle.
	const w, h = 120, 60
	img := &Image{W: w, H: h, Pix: make([]float32, w*h*3)}
	seed := uint32(1)
	rnd := func() float32 { seed = seed*1664525 + 1013904223; return float32(seed>>8)/(1<<24) - 0.5 }
	for y := range h {
		for x := range w {
			base := float32(0.04)
			if x >= w/2 {
				base = 0.3
			}
			for c := range 3 {
				img.Pix[(y*w+x)*3+c] = base * (1 + 0.3*rnd())
			}
		}
	}
	spread := func(im *Image, x0, x1 int) (float64, float64) {
		var s, s2, n float64
		for y := 5; y < h-5; y++ {
			for x := x0; x < x1; x++ {
				for c := range 3 {
					v := float64(im.Pix[(y*w+x)*3+c])
					s += v
					s2 += v * v
					n++
				}
			}
		}
		m := s / n
		return m, math.Sqrt(s2/n - m*m)
	}
	out := img.Clone()
	Denoise(out, 100, 1, 1)
	m0, d0 := spread(img, 5, 50)
	m1, d1 := spread(out, 5, 50)
	if d1 > d0*0.6 {
		t.Errorf("noise not reduced: %.4f -> %.4f", d0, d1)
	}
	if math.Abs(m1-m0) > m0*0.1 {
		t.Errorf("brightness changed: %.4f -> %.4f", m0, m1)
	}
	// The step stays a step: the pixels next to it keep their sides.
	left, right := out.Pix[(30*w+w/2-2)*3], out.Pix[(30*w+w/2+1)*3]
	if left > 0.1 || right < 0.2 {
		t.Errorf("edge blurred: %.3f | %.3f", left, right)
	}
	same := img.Clone()
	Denoise(same, 0, 1, 1)
	for i := range same.Pix {
		if same.Pix[i] != img.Pix[i] {
			t.Fatal("strength 0 changed the image")
		}
	}
}
