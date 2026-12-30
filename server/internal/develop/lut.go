package develop

import (
	"bufio"
	"bytes"
	"encoding/binary"
	"errors"
	"fmt"
	"image"
	"image/png"
	"math"
	"strconv"
	"strings"
)

// LUT is a color table (a film look): N colors a side for red, green and blue, red changing
// fastest, sRGB in and out, 0..1.
type LUT struct {
	N   int
	Pix []float32 // N*N*N*3
}

// MaxLUT is the size tables are reduced to; larger ones look the same and only take space.
const MaxLUT = 36

// ErrBadLUT marks a file that is not a usable color table.
var ErrBadLUT = errors.New("not a supported color table")

func badLUT(f string, a ...any) error {
	return fmt.Errorf("%w: %s", ErrBadLUT, fmt.Sprintf(f, a...))
}

// ParseLUT reads a .cube file (3D) or a HaldCLUT picture (PNG).
func ParseLUT(b []byte) (*LUT, error) {
	var l *LUT
	var err error
	if bytes.HasPrefix(b, []byte("\x89PNG")) {
		l, err = parseHald(b)
	} else {
		l, err = parseCube(b)
	}
	if err != nil {
		return nil, err
	}
	if l.N > MaxLUT {
		l = l.resize(MaxLUT)
	}
	return l, nil
}

func parseHald(b []byte) (*LUT, error) {
	cfg, err := png.DecodeConfig(bytes.NewReader(b))
	if err != nil {
		return nil, badLUT("%v", err)
	}
	level := int(math.Round(math.Cbrt(float64(cfg.Width))))
	if cfg.Width != cfg.Height || level < 2 || level > 16 || level*level*level != cfg.Width {
		return nil, badLUT("a %dx%d picture is not a HaldCLUT", cfg.Width, cfg.Height)
	}
	img, err := png.Decode(bytes.NewReader(b))
	if err != nil {
		return nil, badLUT("%v", err)
	}
	n := level * level
	l := &LUT{N: n, Pix: make([]float32, 0, n*n*n*3)}
	r := img.Bounds()
	for y := r.Min.Y; y < r.Max.Y; y++ {
		for x := r.Min.X; x < r.Max.X; x++ {
			cr, cg, cb, _ := img.At(x, y).RGBA()
			l.Pix = append(l.Pix, float32(cr)/65535, float32(cg)/65535, float32(cb)/65535)
		}
	}
	return l, nil
}

func parseCube(b []byte) (*LUT, error) {
	l := &LUT{}
	sc := bufio.NewScanner(bytes.NewReader(bytes.TrimPrefix(b, []byte("\xef\xbb\xbf"))))
	for sc.Scan() {
		line := strings.TrimSpace(sc.Text())
		if line == "" || line[0] == '#' {
			continue
		}
		f := strings.Fields(line)
		switch c := line[0]; {
		case f[0] == "LUT_3D_SIZE":
			if len(f) != 2 || l.N != 0 {
				return nil, badLUT("bad size")
			}
			n, err := strconv.Atoi(f[1])
			if err != nil || n < 2 || n > 128 {
				return nil, badLUT("size %q", f[1])
			}
			l.N = n
			l.Pix = make([]float32, 0, n*n*n*3)
		case f[0] == "LUT_1D_SIZE":
			return nil, badLUT("a 1D table")
		case f[0] == "DOMAIN_MIN" || f[0] == "DOMAIN_MAX":
			want := 0.0
			if f[0] == "DOMAIN_MAX" {
				want = 1
			}
			for _, x := range f[1:] {
				if v, err := strconv.ParseFloat(x, 64); err != nil || v != want {
					return nil, badLUT("%s must be %v", f[0], want)
				}
			}
		case c >= 'A' && c <= 'Z' || c >= 'a' && c <= 'z':
			// TITLE and other keywords
		default:
			if l.N == 0 || len(f) != 3 || len(l.Pix) >= l.N*l.N*l.N*3 {
				return nil, badLUT("unexpected line")
			}
			for _, x := range f {
				v, err := strconv.ParseFloat(x, 32)
				if err != nil || math.IsNaN(v) {
					return nil, badLUT("bad number")
				}
				l.Pix = append(l.Pix, clamp01(float32(v)))
			}
		}
	}
	if err := sc.Err(); err != nil {
		return nil, badLUT("%v", err)
	}
	if l.N == 0 || len(l.Pix) != l.N*l.N*l.N*3 {
		return nil, badLUT("incomplete table")
	}
	return l, nil
}

func (l *LUT) resize(n int) *LUT {
	out := &LUT{N: n, Pix: make([]float32, 0, n*n*n*3)}
	k := 1 / float32(n-1)
	for b := range n {
		for g := range n {
			for r := range n {
				x, y, z := l.At(float32(r)*k, float32(g)*k, float32(b)*k)
				out.Pix = append(out.Pix, x, y, z)
			}
		}
	}
	return out
}

// At looks a color up with tetrahedral interpolation, which keeps greys free of color casts.
func (l *LUT) At(r, g, b float32) (float32, float32, float32) {
	m := float32(l.N - 1)
	r, g, b = clamp01(r)*m, clamp01(g)*m, clamp01(b)*m
	i, j, k := min(int(r), l.N-2), min(int(g), l.N-2), min(int(b), l.N-2)
	fr, fg, fb := r-float32(i), g-float32(j), b-float32(k)
	const dr = 3
	dg, db := l.N*3, l.N*l.N*3
	o := k*db + j*dg + i*dr
	// From the darkest corner to the brightest one, along the largest fraction first.
	var p, q int
	var f1, f2, f3 float32
	switch {
	case fr >= fg && fg >= fb:
		p, q, f1, f2, f3 = dr, dr+dg, fr, fg, fb
	case fr >= fb && fb >= fg:
		p, q, f1, f2, f3 = dr, dr+db, fr, fb, fg
	case fb >= fr && fr >= fg:
		p, q, f1, f2, f3 = db, db+dr, fb, fr, fg
	case fg >= fr && fr >= fb:
		p, q, f1, f2, f3 = dg, dg+dr, fg, fr, fb
	case fg >= fb && fb >= fr:
		p, q, f1, f2, f3 = dg, dg+db, fg, fb, fr
	default:
		p, q, f1, f2, f3 = db, db+dg, fb, fg, fr
	}
	var out [3]float32
	for c := range 3 {
		v0, v1, v2, v3 := l.Pix[o+c], l.Pix[o+p+c], l.Pix[o+q+c], l.Pix[o+dr+dg+db+c]
		out[c] = v0*(1-f1) + v1*(f1-f2) + v2*(f2-f3) + v3*f3
	}
	return out[0], out[1], out[2]
}

// Bytes packs the table for storage; LUTFromBytes reads it back.
func (l *LUT) Bytes() []byte {
	b := make([]byte, 0, len(l.Pix)*2)
	for _, v := range l.Pix {
		b = binary.LittleEndian.AppendUint16(b, uint16(clamp01(v)*65535+0.5))
	}
	return b
}

// LUTFromBytes is the inverse of Bytes.
func LUTFromBytes(b []byte) (*LUT, error) {
	n := int(math.Round(math.Cbrt(float64(len(b) / 6))))
	if n < 2 || n*n*n*6 != len(b) {
		return nil, badLUT("damaged")
	}
	l := &LUT{N: n, Pix: make([]float32, len(b)/2)}
	for i := range l.Pix {
		l.Pix[i] = float32(binary.LittleEndian.Uint16(b[2*i:])) / 65535
	}
	return l, nil
}

// Hald draws the table as a HaldCLUT; N must be a square number.
func (l *LUT) Hald() *image.NRGBA {
	w := int(math.Round(math.Sqrt(float64(l.N * l.N * l.N))))
	img := image.NewNRGBA(image.Rect(0, 0, w, w))
	for i := range l.N * l.N * l.N {
		img.Pix[i*4], img.Pix[i*4+1], img.Pix[i*4+2], img.Pix[i*4+3] = to8(l.Pix[i*3]), to8(l.Pix[i*3+1]), to8(l.Pix[i*3+2]), 255
	}
	return img
}
