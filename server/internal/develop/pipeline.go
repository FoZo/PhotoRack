package develop

import (
	"image"
	"math"
	"runtime"
	"sort"
	"sync"
)

// Image is linear RGB (camera white balance, sRGB primaries), interleaved, 1.0 = sensor white.
type Image struct {
	W, H int
	Pix  []float32
}

// Baseline is the gain that brings a linear image to a normal brightness before any setting
// (like LibRaw's automatic brightness): the brightest 1% of pixels end up at white or above.
func Baseline(img *Image) float32 {
	n := img.W * img.H
	if n == 0 {
		return 1
	}
	step := max(1, n/200000) // a sample is enough
	ys := make([]float32, 0, n/step+1)
	for i := 0; i < n; i += step {
		p := img.Pix[i*3:]
		ys = append(ys, 0.2126*p[0]+0.7152*p[1]+0.0722*p[2])
	}
	sort.Slice(ys, func(a, b int) bool { return ys[a] < ys[b] })
	p99 := ys[len(ys)*99/100]
	if p99 <= 0 {
		return 1
	}
	return float32(math.Min(32, math.Max(1, 1/float64(p99))))
}

// Render applies s to img (which it does not change) and returns 8-bit sRGB.
func Render(img *Image, s Settings, baseline float32) *image.NRGBA {
	out := image.NewNRGBA(image.Rect(0, 0, img.W, img.H))
	gain := baseline * float32(math.Exp2(s.Exposure))
	wbR, wbG, wbB := whiteBalance(s.Temperature, s.Tint)
	mask := localMask(img, gain)
	contrast := float32(s.Contrast) / 100 * 0.6
	sh := float32(s.Shadows) / 100 * 1.6
	hl := float32(s.Highlights) / 100 * 1.6
	black := -float32(s.Blacks) / 100 * 0.1
	white := 1 - float32(s.Whites)/100*0.15
	curveAll, curveR, curveG, curveB := newLUT(s.Curves.RGB), newLUT(s.Curves.R), newLUT(s.Curves.G), newLUT(s.Curves.B)
	hsl := newHSLAdjust(s.HSL)
	var film float32
	if s.LUT != nil {
		film = float32(s.FilmAmount) / 100
	}
	sat, vib := float32(s.Saturation)/100, float32(s.Vibrance)/100
	parallelRows(img.H, func(y0, y1 int) {
		for y := y0; y < y1; y++ {
			for x := 0; x < img.W; x++ {
				i := (y*img.W + x) * 3
				r, g, b := img.Pix[i]*gain*wbR, img.Pix[i+1]*gain*wbG, img.Pix[i+2]*gain*wbB
				lum := 0.2126*r + 0.7152*g + 0.0722*b
				if lum > 1e-6 {
					// Shadows and highlights brighten or darken by the neighbourhood, not the pixel,
					// so local contrast survives; contrast is an S-curve in stops around middle grey.
					m := mask.at(x, y)
					ws, wh := (1-m)*(1-m)*(1-m), m*m*m
					stops := sh*ws + hl*wh
					l2 := lum * float32(math.Exp2(float64(stops)))
					if contrast != 0 {
						l2 = 0.18 * float32(math.Pow(float64(l2/0.18), float64(1+contrast)))
					}
					l2 = shoulder(l2)
					k := l2 / lum
					r, g, b = r*k, g*k, b*k
				}
				r, g, b = clipColor(r, g, b)
				v := [3]float32{oetf(r), oetf(g), oetf(b)}
				if film > 0 {
					// The film sees the developed light; everything after it works on its colors.
					fr, fg, fb := s.LUT.At(v[0], v[1], v[2])
					v[0] += (fr - v[0]) * film
					v[1] += (fg - v[1]) * film
					v[2] += (fb - v[2]) * film
				}
				for c := range 3 {
					v[c] = clamp01((v[c] - black) / (white - black))
					v[c] = curveAll.at(v[c])
				}
				v[0], v[1], v[2] = curveR.at(v[0]), curveG.at(v[1]), curveB.at(v[2])
				if hsl != nil {
					v[0], v[1], v[2] = hsl.apply(v[0], v[1], v[2])
				}
				if sat != 0 || vib != 0 {
					v = presence(v, sat, vib)
				}
				o := out.PixOffset(x, y)
				out.Pix[o], out.Pix[o+1], out.Pix[o+2], out.Pix[o+3] = to8(v[0]), to8(v[1]), to8(v[2]), 255
			}
		}
	})
	if s.Sharpen > 0 {
		sharpen(out, float32(s.Sharpen)/100)
	}
	return out
}

// whiteBalance returns the channel gains for temperature and tint (-100..100) on top of the
// camera's white balance; they keep the brightness of a grey the same.
func whiteBalance(temperature, tint int) (float32, float32, float32) {
	t, u := float64(temperature)/100, float64(tint)/100
	r, g, b := math.Exp2(0.5*t), math.Exp2(-0.35*u), math.Exp2(-0.5*t)
	y := 0.2126*r + 0.7152*g + 0.0722*b
	return float32(r / y), float32(g / y), float32(b / y)
}

// presence applies saturation (all colors alike) and vibrance (mostly the dull ones, so skin and
// already strong colors are spared) to a display-space color.
func presence(v [3]float32, sat, vib float32) [3]float32 {
	mx, mn := max(v[0], v[1], v[2]), min(v[0], v[1], v[2])
	if mx <= 0 || mx == mn {
		return v
	}
	cs := (mx - mn) / mx // how colorful, 0..1
	f := (1 + sat) * (1 + vib*(1-cs)*(1-cs))
	l := 0.2126*v[0] + 0.7152*v[1] + 0.0722*v[2]
	for c := range 3 {
		v[c] = clamp01(l + (v[c]-l)*f)
	}
	return v
}

// sharpen is an unsharp mask on the brightness with a radius of about one pixel; differences
// smaller than a small threshold are left alone so that noise is not sharpened.
func sharpen(img *image.NRGBA, amount float32) {
	w, h := img.Rect.Dx(), img.Rect.Dy()
	if w < 3 || h < 3 {
		return
	}
	l := make([]float32, w*h)
	parallelRows(h, func(y0, y1 int) {
		for y := y0; y < y1; y++ {
			for x := range w {
				o := img.PixOffset(x, y)
				l[y*w+x] = 0.2126*float32(img.Pix[o]) + 0.7152*float32(img.Pix[o+1]) + 0.0722*float32(img.Pix[o+2])
			}
		}
	})
	const threshold = 2 // of 255
	k := amount * 1.5
	at := func(x, y int) float32 { return l[min(h-1, max(0, y))*w+min(w-1, max(0, x))] }
	parallelRows(h, func(y0, y1 int) {
		for y := y0; y < y1; y++ {
			for x := range w {
				blur := (4*at(x, y) + 2*(at(x-1, y)+at(x+1, y)+at(x, y-1)+at(x, y+1)) +
					at(x-1, y-1) + at(x+1, y-1) + at(x-1, y+1) + at(x+1, y+1)) / 16
				d := at(x, y) - blur
				switch {
				case d > threshold:
					d -= threshold
				case d < -threshold:
					d += threshold
				default:
					continue
				}
				add := k * d
				o := img.PixOffset(x, y)
				for c := range 3 {
					img.Pix[o+c] = uint8(min(255, max(0, float32(img.Pix[o+c])+add+0.5)))
				}
			}
		}
	})
}

func parallelRows(h int, f func(y0, y1 int)) {
	n := min(runtime.GOMAXPROCS(0), max(1, h/64))
	var wg sync.WaitGroup
	for k := range n {
		y0, y1 := h*k/n, h*(k+1)/n
		wg.Add(1)
		go func() { defer wg.Done(); f(y0, y1) }()
	}
	wg.Wait()
}

// shoulder rolls bright values off smoothly towards 1 instead of clipping them.
func shoulder(x float32) float32 {
	const k = 0.8
	if x <= k {
		return x
	}
	return k + (1-k)*(1-float32(math.Exp(float64(-(x-k)/(1-k)))))
}

// clipColor brings a color with a channel above 1 back into range, keeping its hue and
// moving it towards white, as overexposed light looks.
func clipColor(r, g, b float32) (float32, float32, float32) {
	m := max(r, g, b)
	if m <= 1 {
		return max(r, 0), max(g, 0), max(b, 0)
	}
	t := (m - 1) / m // how far over, 0..1
	mix := func(c float32) float32 { return clamp01(max(c, 0)/m*(1-t) + t) }
	return mix(r), mix(g), mix(b)
}

func oetf(x float32) float32 { // sRGB transfer function
	if x <= 0.0031308 {
		return 12.92 * x
	}
	return 1.055*float32(math.Pow(float64(x), 1/2.4)) - 0.055
}

func clamp01(x float32) float32 { return min(1, max(0, x)) }

func to8(x float32) uint8 { return uint8(clamp01(x)*255 + 0.5) }

// ---- local brightness for shadows and highlights ----

// mask is the blurred perceptual brightness of the image at low resolution.
type mask struct {
	w, h   int
	v      []float32
	sx, sy float32
}

func localMask(img *Image, gain float32) *mask {
	const edge = 384
	f := max(1, max(img.W, img.H)/edge)
	w, h := max(1, img.W/f), max(1, img.H/f)
	v := make([]float32, w*h)
	for y := range h {
		for x := range w {
			var sum float32
			n := 0
			for yy := y * f; yy < min(img.H, (y+1)*f); yy++ {
				for xx := x * f; xx < min(img.W, (x+1)*f); xx++ {
					p := img.Pix[(yy*img.W+xx)*3:]
					sum += 0.2126*p[0] + 0.7152*p[1] + 0.0722*p[2]
					n++
				}
			}
			v[y*w+x] = oetf(clamp01(sum / float32(max(1, n)) * gain))
		}
	}
	r := max(1, max(w, h)/40)
	for range 3 { // three box blurs approximate a Gaussian
		v = boxBlur(v, w, h, r)
	}
	return &mask{w: w, h: h, v: v, sx: float32(w) / float32(img.W), sy: float32(h) / float32(img.H)}
}

func boxBlur(src []float32, w, h, r int) []float32 {
	tmp := make([]float32, len(src))
	dst := make([]float32, len(src))
	pass := func(in, out []float32, n, stride, count, step int) {
		for line := range count {
			base := line * step
			var sum float32
			cnt := 0
			for i := -r; i <= r; i++ {
				if i >= 0 && i < n {
					sum += in[base+i*stride]
					cnt++
				}
			}
			for i := range n {
				out[base+i*stride] = sum / float32(cnt)
				if j := i - r; j >= 0 {
					sum -= in[base+j*stride]
					cnt--
				}
				if j := i + r + 1; j < n {
					sum += in[base+j*stride]
					cnt++
				}
			}
		}
	}
	pass(src, tmp, w, 1, h, w) // rows
	pass(tmp, dst, h, w, w, 1) // columns
	return dst
}

// at samples the mask bilinearly at a full-resolution pixel.
func (m *mask) at(x, y int) float32 {
	fx := (float32(x)+0.5)*m.sx - 0.5
	fy := (float32(y)+0.5)*m.sy - 0.5
	x0, y0 := int(math.Floor(float64(fx))), int(math.Floor(float64(fy)))
	tx, ty := fx-float32(x0), fy-float32(y0)
	get := func(x, y int) float32 {
		return m.v[min(m.h-1, max(0, y))*m.w+min(m.w-1, max(0, x))]
	}
	top := get(x0, y0)*(1-tx) + get(x0+1, y0)*tx
	bot := get(x0, y0+1)*(1-tx) + get(x0+1, y0+1)*tx
	return top*(1-ty) + bot*ty
}

// ---- tone curves ----

type lut []float32 // nil = identity

const lutSize = 4096

func (l lut) at(x float32) float32 {
	if l == nil {
		return x
	}
	f := clamp01(x) * (lutSize - 1)
	i := int(f)
	if i >= lutSize-1 {
		return l[lutSize-1]
	}
	t := f - float32(i)
	return l[i]*(1-t) + l[i+1]*t
}

// newLUT samples a monotone cubic (Fritsch-Carlson) through the points; outside them the curve
// is flat. Points on the diagonal only give nil.
func newLUT(pts []Point) lut {
	if len(pts) < 2 {
		return nil
	}
	identity := true
	for _, p := range pts {
		if math.Abs(p[0]-p[1]) > 1e-6 {
			identity = false
		}
	}
	if identity && pts[0][0] == 0 && pts[len(pts)-1][0] == 1 {
		return nil
	}
	n := len(pts)
	d := make([]float64, n-1) // secant slopes
	for i := range n - 1 {
		d[i] = (pts[i+1][1] - pts[i][1]) / (pts[i+1][0] - pts[i][0])
	}
	m := make([]float64, n) // tangents
	m[0], m[n-1] = d[0], d[n-2]
	for i := 1; i < n-1; i++ {
		if d[i-1]*d[i] <= 0 {
			m[i] = 0
		} else {
			m[i] = (d[i-1] + d[i]) / 2
		}
	}
	for i := range n - 1 {
		if d[i] == 0 {
			m[i], m[i+1] = 0, 0
			continue
		}
		a, b := m[i]/d[i], m[i+1]/d[i]
		if s := a*a + b*b; s > 9 {
			t := 3 / math.Sqrt(s)
			m[i], m[i+1] = t*a*d[i], t*b*d[i]
		}
	}
	out := make(lut, lutSize)
	seg := 0
	for k := range lutSize {
		x := float64(k) / (lutSize - 1)
		var y float64
		switch {
		case x <= pts[0][0]:
			y = pts[0][1]
		case x >= pts[n-1][0]:
			y = pts[n-1][1]
		default:
			for seg < n-2 && x > pts[seg+1][0] {
				seg++
			}
			x0, x1 := pts[seg][0], pts[seg+1][0]
			hh := x1 - x0
			t := (x - x0) / hh
			t2, t3 := t*t, t*t*t
			y = (2*t3-3*t2+1)*pts[seg][1] + (t3-2*t2+t)*hh*m[seg] + (-2*t3+3*t2)*pts[seg+1][1] + (t3-t2)*hh*m[seg+1]
		}
		out[k] = float32(math.Min(1, math.Max(0, y)))
	}
	return out
}

// ---- hue, saturation and luminance per color ----

type hslAdjust struct{ hue, sat, lum [8]float32 }

func newHSLAdjust(h HSL) *hslAdjust {
	a := &hslAdjust{}
	used := false
	for i := range 8 {
		a.hue[i] = float32(h.Hue[i]) / 100 * 30 // degrees
		a.sat[i] = float32(h.Saturation[i]) / 100
		a.lum[i] = float32(h.Luminance[i]) / 100
		used = used || h.Hue[i] != 0 || h.Saturation[i] != 0 || h.Luminance[i] != 0
	}
	if !used {
		return nil
	}
	return a
}

// weights returns the two bands around hue h (degrees) and the weight of the first.
func bandWeights(h float32) (int, int, float32) {
	for i := range 8 {
		j := (i + 1) % 8
		a, b := float32(bandHue[i]), float32(bandHue[j])
		if j == 0 {
			b = 360
		}
		if h >= a && h < b {
			return i, j, 1 - (h-a)/(b-a)
		}
	}
	return 0, 1, 1
}

func (a *hslAdjust) apply(r, g, b float32) (float32, float32, float32) {
	h, s, l := rgbToHSL(r, g, b)
	if s < 1e-4 {
		return r, g, b // grey: no color to adjust
	}
	i, j, w := bandWeights(h)
	dh := a.hue[i]*w + a.hue[j]*(1-w)
	ds := a.sat[i]*w + a.sat[j]*(1-w)
	dl := a.lum[i]*w + a.lum[j]*(1-w)
	// Near white the HSL saturation of a barely tinted pixel is high: without fading out there,
	// highlights would get dark or colorful patches.
	fade := min(1, 4*(1-l))
	dl *= fade
	if ds > 0 {
		ds *= fade
	}
	h = float32(math.Mod(float64(h+dh)+360, 360))
	s = clamp01(s * (1 + ds))
	// Luminance acts in proportion to how colorful the pixel is, so near-greys stay put.
	if dl > 0 {
		l += (1 - l) * dl * 0.5 * s
	} else {
		l += l * dl * 0.5 * s
	}
	return hslToRGB(h, s, clamp01(l))
}

func rgbToHSL(r, g, b float32) (h, s, l float32) {
	mx, mn := max(r, g, b), min(r, g, b)
	l = (mx + mn) / 2
	d := mx - mn
	if d == 0 {
		return 0, 0, l
	}
	if l > 0.5 {
		s = d / (2 - mx - mn)
	} else {
		s = d / (mx + mn)
	}
	switch mx {
	case r:
		h = (g - b) / d
		if g < b {
			h += 6
		}
	case g:
		h = (b-r)/d + 2
	default:
		h = (r-g)/d + 4
	}
	return h * 60, s, l
}

func hslToRGB(h, s, l float32) (float32, float32, float32) {
	if s == 0 {
		return l, l, l
	}
	var q float32
	if l < 0.5 {
		q = l * (1 + s)
	} else {
		q = l + s - l*s
	}
	p := 2*l - q
	hk := h / 360
	conv := func(t float32) float32 {
		if t < 0 {
			t++
		}
		if t > 1 {
			t--
		}
		switch {
		case t < 1.0/6:
			return p + (q-p)*6*t
		case t < 0.5:
			return q
		case t < 2.0/3:
			return p + (q-p)*(2.0/3-t)*6
		}
		return p
	}
	return conv(hk + 1.0/3), conv(hk), conv(hk - 1.0/3)
}
