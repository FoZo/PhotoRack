package develop

import (
	"math"
	"sync"
)

// Clone returns a copy of img.
func (img *Image) Clone() *Image {
	return &Image{W: img.W, H: img.H, Pix: append([]float32(nil), img.Pix...)}
}

// Denoise reduces noise in img in place; strength is 0..100. It works on square-root values,
// where the noise of a sensor is about equally strong in dark and bright parts:
//   - color noise (blotches of color) by smoothing the color, at reduced resolution, over a
//     radius that grows with the strength, but only where the color differs a little from the
//     smoothed one: a real color edge (a red bauble against green needles) keeps its color;
//   - brightness noise by pulling every pixel towards the mean of its neighbourhood when it
//     differs by little (noise) and leaving it when it differs by much (an edge or detail).
//
// geom is the image width divided by the full-size width; noise is how strong the noise of this
// image is compared with the full-size image (a reduced image averages pixels and is less noisy).
func Denoise(img *Image, strength int, geom, noise float32) {
	if strength <= 0 || img.W < 4 || img.H < 4 {
		return
	}
	amt := float32(min(strength, 100)) / 100
	w, h := img.W, img.H

	// Brightness and color (offset of each channel from the brightness), square-root values.
	y := make([]float32, w*h)
	parallelRows(h, func(y0, y1 int) {
		for yy := y0; yy < y1; yy++ {
			for x := range w {
				i := yy*w + x
				p := img.Pix[i*3:]
				y[i] = 0.2126*sqrt0(p[0]) + 0.7152*sqrt0(p[1]) + 0.0722*sqrt0(p[2])
			}
		}
	})
	// Color at reduced resolution: the smoothing radius is in full-size pixels.
	radius := (2 + 14*amt) * geom
	f := max(1, int(radius/2)) // the blur itself then spans about two cells
	cw, ch := max(1, w/f), max(1, h/f)
	var chroma [3][]float32
	for c := range 3 {
		chroma[c] = make([]float32, cw*ch)
	}
	parallelRows(ch, func(cy0, cy1 int) {
		for cy := cy0; cy < cy1; cy++ {
			for cx := range cw {
				var sum [3]float32
				n := 0
				for yy := cy * f; yy < min(h, (cy+1)*f); yy++ {
					for xx := cx * f; xx < min(w, (cx+1)*f); xx++ {
						i := yy*w + xx
						p := img.Pix[i*3 : i*3+3]
						sum[0] += sqrt0(p[0]) - y[i]
						sum[1] += sqrt0(p[1]) - y[i]
						sum[2] += sqrt0(p[2]) - y[i]
						n++
					}
				}
				for c := range 3 {
					chroma[c][cy*cw+cx] = sum[c] / float32(max(1, n))
				}
			}
		}
	})
	r := max(1, int(math.Round(float64(radius/float32(f)))))
	var wg sync.WaitGroup
	for c := range 3 {
		wg.Add(1)
		go func() {
			defer wg.Done()
			for range 3 {
				chroma[c] = boxBlur(chroma[c], cw, ch, r)
			}
		}()
	}
	wg.Wait()
	sx, sy := float32(cw)/float32(w), float32(ch)/float32(h)

	// Brightness: a soft threshold against the neighbourhood mean (3x3 for a reduced image, 5x5
	// at full size).
	lr := 1
	if geom > 0.6 {
		lr = 2
	}
	sigma := 0.012 * amt * noise
	s2 := sigma * sigma
	c2 := 4 * s2 // color noise is stronger than brightness noise
	at := func(x, yy int) float32 { return y[min(h-1, max(0, yy))*w+min(w-1, max(0, x))] }
	inv := 1 / float32((2*lr+1)*(2*lr+1))
	parallelRows(h, func(y0, y1 int) {
		for yy := y0; yy < y1; yy++ {
			// Where this row falls in the color planes (bilinear, as mask.at).
			fy := (float32(yy)+0.5)*sy - 0.5
			cy0 := int(fy+1) - 1 // floor for fy >= -1
			ty := fy - float32(cy0)
			r0, r1 := min(ch-1, max(0, cy0))*cw, min(ch-1, max(0, cy0+1))*cw
			inner := yy >= lr && yy < h-lr
			for x := range w {
				var sum float32
				if inner && x >= lr && x < w-lr {
					for dy := -lr; dy <= lr; dy++ {
						row := y[(yy+dy)*w+x-lr : (yy+dy)*w+x+lr+1]
						for _, v := range row {
							sum += v
						}
					}
				} else {
					for dy := -lr; dy <= lr; dy++ {
						for dx := -lr; dx <= lr; dx++ {
							sum += at(x+dx, yy+dy)
						}
					}
				}
				mean := sum * inv
				i := yy*w + x
				d := y[i] - mean
				yn := mean + d*d*d/(d*d+s2+1e-12)
				fx := (float32(x)+0.5)*sx - 0.5
				cx0 := int(fx+1) - 1
				tx := fx - float32(cx0)
				a, b := min(cw-1, max(0, cx0)), min(cw-1, max(0, cx0+1))
				p := img.Pix[i*3 : i*3+3]
				for c := range 3 {
					pl := chroma[c]
					smooth := (pl[r0+a]*(1-tx)+pl[r0+b]*tx)*(1-ty) + (pl[r1+a]*(1-tx)+pl[r1+b]*tx)*ty
					own := sqrt0(p[c]) - y[i]
					dc := own - smooth
					col := smooth + dc*dc*dc/(dc*dc+c2+1e-12)
					q := max(0, yn+col)
					p[c] = q * q
				}
			}
		}
	})
}

func sqrt0(x float32) float32 {
	if x <= 0 {
		return 0
	}
	return float32(math.Sqrt(float64(x)))
}
