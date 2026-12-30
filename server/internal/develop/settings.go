// Package develop renders RAW files with adjustable settings, like the Develop module of a RAW
// converter: LibRaw (dcraw_emu) decodes the sensor data to linear 16-bit RGB, and this package
// applies white balance, exposure, tone (contrast, highlights, shadows, whites, blacks), tone
// curves, per-color hue/saturation/luminance, vibrance and saturation and sharpening in floating
// point, with noise reduction before them, and writes an 8-bit JPEG. The RAW file is never
// changed; the settings are stored and can be changed and rendered again at any time.
package develop

import (
	"encoding/json"
	"errors"
	"fmt"
	"math"
)

// Bands are the eight color ranges of the HSL adjustments, in this order.
var Bands = []string{"red", "orange", "yellow", "green", "aqua", "blue", "purple", "magenta"}

// bandHue is the center hue (degrees) of each band.
var bandHue = []float64{0, 30, 60, 120, 180, 225, 270, 315}

// Point is one point of a tone curve: input and output, both 0..1.
type Point [2]float64

// Curves holds the tone curves: rgb applies to all channels, r, g and b to one each. An empty
// curve is the identity.
type Curves struct {
	RGB []Point `json:"rgb"`
	R   []Point `json:"r"`
	G   []Point `json:"g"`
	B   []Point `json:"b"`
}

// HSL holds the per-band adjustments, -100..100, indexed like Bands.
type HSL struct {
	Hue        [8]int `json:"hue"`
	Saturation [8]int `json:"saturation"`
	Luminance  [8]int `json:"luminance"`
}

// Settings is one development of a RAW file.
type Settings struct {
	Temperature int     `json:"temperature"` // -100..100 like the rest: warmer is positive
	Tint        int     `json:"tint"`        // positive is magenta, negative green
	Exposure    float64 `json:"exposure"`    // stops, -5..5
	Contrast    int     `json:"contrast"`
	Highlights  int     `json:"highlights"`
	Shadows     int     `json:"shadows"`
	Whites      int     `json:"whites"`
	Blacks      int     `json:"blacks"`
	Vibrance    int     `json:"vibrance"`
	Saturation  int     `json:"saturation"`
	Sharpen     int     `json:"sharpen"` // 0..100
	Denoise     int     `json:"denoise"` // 0..100
	Curves      Curves  `json:"curves"`
	HSL         HSL     `json:"hsl"`
	// Film is the ID of a film look (a color table), "" = none; FilmAmount its strength, 0..100.
	// The caller of the renderer looks the table up and sets LUT.
	Film       string `json:"film"`
	FilmAmount int    `json:"filmAmount"`
	LUT        *LUT   `json:"-"`
}

// MarshalJSON writes empty curves as [] (not null), so clients need not tell them apart.
func (c Curves) MarshalJSON() ([]byte, error) {
	type plain Curves
	nz := func(p []Point) []Point {
		if p == nil {
			return []Point{}
		}
		return p
	}
	return json.Marshal(plain{RGB: nz(c.RGB), R: nz(c.R), G: nz(c.G), B: nz(c.B)})
}

// ErrBad marks invalid settings.
var ErrBad = errors.New("invalid develop settings")

func bad(f string, a ...any) error { return fmt.Errorf("%w: %s", ErrBad, fmt.Sprintf(f, a...)) }

// Validate checks the ranges.
func (s *Settings) Validate() error {
	if math.IsNaN(s.Exposure) || s.Exposure < -5 || s.Exposure > 5 {
		return bad("exposure must be -5..5")
	}
	for _, v := range []int{s.Temperature, s.Tint, s.Contrast, s.Highlights, s.Shadows, s.Whites, s.Blacks, s.Vibrance, s.Saturation} {
		if v < -100 || v > 100 {
			return bad("temperature, tint, contrast, highlights, shadows, whites, blacks, vibrance and saturation must be -100..100")
		}
	}
	if s.Sharpen < 0 || s.Sharpen > 100 || s.Denoise < 0 || s.Denoise > 100 {
		return bad("sharpen and denoise must be 0..100")
	}
	if len(s.Film) > 80 || s.FilmAmount < 0 || s.FilmAmount > 100 {
		return bad("film amount must be 0..100")
	}
	for _, c := range [][]Point{s.Curves.RGB, s.Curves.R, s.Curves.G, s.Curves.B} {
		if err := validCurve(c); err != nil {
			return err
		}
	}
	for i := range 8 {
		for _, v := range []int{s.HSL.Hue[i], s.HSL.Saturation[i], s.HSL.Luminance[i]} {
			if v < -100 || v > 100 {
				return bad("hsl values must be -100..100")
			}
		}
	}
	return nil
}

func validCurve(c []Point) error {
	if len(c) == 0 {
		return nil
	}
	if len(c) < 2 || len(c) > 16 {
		return bad("a curve has 2 to 16 points")
	}
	for i, p := range c {
		if math.IsNaN(p[0]+p[1]) || p[0] < 0 || p[0] > 1 || p[1] < 0 || p[1] > 1 {
			return bad("curve points must be 0..1")
		}
		if i > 0 && p[0] <= c[i-1][0] {
			return bad("curve points must be in increasing input order")
		}
	}
	return nil
}
