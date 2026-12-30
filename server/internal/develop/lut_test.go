package develop

import (
	"bytes"
	"errors"
	"fmt"
	"image/png"
	"math"
	"strings"
	"testing"
)

func identity(n int) *LUT {
	l := &LUT{N: n}
	for b := range n {
		for g := range n {
			for r := range n {
				for _, v := range []int{r, g, b} {
					l.Pix = append(l.Pix, float32(v)/float32(n-1))
				}
			}
		}
	}
	return l
}

func near(a, b, eps float32) bool { return math.Abs(float64(a-b)) <= float64(eps) }

func isIdentity(t *testing.T, l *LUT, eps float32) {
	t.Helper()
	for _, c := range [][3]float32{{0, 0, 0}, {1, 1, 1}, {0.1, 0.5, 0.9}, {0.9, 0.2, 0.4}, {0.3, 0.8, 0.31}, {0.55, 0.1, 0.6}, {0.2, 0.7, 0.75}, {0.6, 0.65, 0.1}} {
		r, g, b := l.At(c[0], c[1], c[2])
		if !near(r, c[0], eps) || !near(g, c[1], eps) || !near(b, c[2], eps) {
			t.Errorf("%v became %v %v %v", c, r, g, b)
		}
	}
}

func TestLUTFormats(t *testing.T) {
	id := identity(16)
	isIdentity(t, id, 1e-5)
	// .cube
	var sb strings.Builder
	sb.WriteString("# comment\r\nTITLE \"x\"\r\nLUT_3D_SIZE 16\r\nDOMAIN_MIN 0.0 0.0 0.0\r\nDOMAIN_MAX 1 1 1\r\n\r\n")
	for i := 0; i < len(id.Pix); i += 3 {
		fmt.Fprintf(&sb, "%.5f %.5f %.5f\r\n", id.Pix[i], id.Pix[i+1], id.Pix[i+2])
	}
	l, err := ParseLUT([]byte(sb.String()))
	if err != nil {
		t.Fatal(err)
	}
	isIdentity(t, l, 1e-3)
	// HaldCLUT, there and back; one larger than MaxLUT is reduced.
	for _, n := range []int{16, 64} {
		var buf bytes.Buffer
		if err := png.Encode(&buf, identity(n).Hald()); err != nil {
			t.Fatal(err)
		}
		if l, err = ParseLUT(buf.Bytes()); err != nil {
			t.Fatal(err)
		}
		if l.N != min(n, MaxLUT) {
			t.Errorf("size %d -> %d", n, l.N)
		}
		isIdentity(t, l, 0.004)
	}
	// storage
	if l, err = LUTFromBytes(id.Bytes()); err != nil {
		t.Fatal(err)
	}
	isIdentity(t, l, 1e-4)
	for _, bad := range []string{"", "hello", "LUT_3D_SIZE 2\n0 0 0\n", "LUT_1D_SIZE 2\n0 0 0\n1 1 1\n", "LUT_3D_SIZE 999\n",
		"LUT_3D_SIZE 2\nDOMAIN_MAX 2 2 2\n" + strings.Repeat("0 0 0\n", 8), "LUT_3D_SIZE 2\n" + strings.Repeat("0 0 0\n", 9),
		"LUT_3D_SIZE 2\n" + strings.Repeat("0 NaN 0\n", 8), "\x89PNG"} {
		if _, err := ParseLUT([]byte(bad)); !errors.Is(err, ErrBadLUT) {
			t.Errorf("%.30q: %v", bad, err)
		}
	}
}

// Every built-in film loads, brightens with the light and is grey when it says so.
func TestBuiltinFilms(t *testing.T) {
	for _, f := range Films {
		l, err := BuiltinFilm(f.ID)
		if err != nil || l == nil {
			t.Fatalf("%s: %v", f.ID, err)
		}
		dr, dg, db := l.At(0.05, 0.05, 0.05)
		br, bg, bb := l.At(0.95, 0.95, 0.95)
		if dr+dg+db > 0.9 || br+bg+bb < 2 {
			t.Errorf("%s: dark %.2f, bright %.2f", f.ID, (dr+dg+db)/3, (br+bg+bb)/3)
		}
		if f.BW {
			if r, g, b := l.At(0.8, 0.2, 0.3); !near(r, g, 0.01) || !near(g, b, 0.01) {
				t.Errorf("%s leaves color: %.2f %.2f %.2f", f.ID, r, g, b)
			}
		}
	}
	if l, err := BuiltinFilm("../films/x"); l != nil || err != nil {
		t.Error("unknown film found")
	}
}

func TestRenderFilm(t *testing.T) {
	img := gradient(200, 100)
	inv := identity(4)
	for i := range inv.Pix {
		inv.Pix[i] = 1 - inv.Pix[i]
	}
	at := func(s Settings) int {
		o := Render(img, s, 1)
		return int(o.Pix[o.PixOffset(20, 80)])
	}
	plain := at(Settings{})
	full := at(Settings{Film: "x", FilmAmount: 100, LUT: inv})
	half := at(Settings{Film: "x", FilmAmount: 50, LUT: inv})
	if d := plain + full - 255; d < -1 || d > 1 {
		t.Errorf("plain %d, through the film %d", plain, full)
	}
	if d := 2*half - 255; d < -2 || d > 2 {
		t.Errorf("half amount: %d", half)
	}
	if v := at(Settings{Film: "x", LUT: inv}); v != plain {
		t.Errorf("amount 0 changed the image: %d", v)
	}
}
