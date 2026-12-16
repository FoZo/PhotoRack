package develop

import (
	"bufio"
	"context"
	"errors"
	"fmt"
	"io"
	"os"
	"os/exec"
	"path/filepath"
	"strconv"
	"time"
)

// ErrNoDecoder means dcraw_emu (LibRaw) is not installed.
var ErrNoDecoder = errors.New("RAW decoder (dcraw_emu) not available")

// Decode says how to decode: Half gives half the width and height, quickly. (LibRaw's own noise
// reduction, -n, crashes dcraw_emu 0.22; noise is reduced by Denoise instead.)
type Decode struct {
	Half bool
}

// Decoder turns a RAW file into a linear image.
type Decoder func(ctx context.Context, src string, o Decode) (*Image, error)

// LibRaw returns a Decoder that runs dcraw_emu, or nil when dcraw_emu is not installed. The image
// comes through a pipe: no temporary file (a full-size 16-bit image is about 150 MB).
func LibRaw() Decoder {
	bin, err := exec.LookPath("dcraw_emu")
	if err != nil {
		return nil
	}
	return func(ctx context.Context, src string, o Decode) (*Image, error) {
		if !filepath.IsAbs(src) { // dcraw_emu has no "--": never a leading "-"
			return nil, errors.New("develop: the path must be absolute")
		}
		// Camera white balance, sRGB primaries, linear 16 bit without automatic brightness (the
		// baseline is ours), rotated as the camera says; AHD demosaicing for the full size.
		args := []string{"-w", "-o", "1", "-4", "-q", "3"}
		if o.Half {
			args = append(args, "-h")
		}
		args = append(args, "-Z", "-", src)
		cctx, cancel := context.WithTimeout(ctx, 3*time.Minute)
		defer cancel()
		cmd := exec.CommandContext(cctx, bin, args...)
		cmd.Env = append(os.Environ(), "LC_ALL=C.UTF-8")
		cmd.WaitDelay = 5 * time.Second
		var stderr limited
		cmd.Stderr = &stderr
		out, err := cmd.StdoutPipe()
		if err != nil {
			return nil, err
		}
		if err := cmd.Start(); err != nil {
			return nil, err
		}
		img, rerr := ReadPPM(out)
		if rerr != nil {
			io.Copy(io.Discard, out) // let it finish writing so that Wait reports its own error
		}
		werr := cmd.Wait()
		if werr != nil {
			return nil, fmt.Errorf("dcraw_emu: %w: %s", werr, stderr.String())
		}
		if rerr != nil {
			return nil, fmt.Errorf("dcraw_emu output: %w", rerr)
		}
		return img, nil
	}
}

// limited keeps the first 300 bytes written to it.
type limited struct{ b []byte }

func (l *limited) Write(p []byte) (int, error) {
	if n := 300 - len(l.b); n > 0 {
		l.b = append(l.b, p[:min(n, len(p))]...)
	}
	return len(p), nil
}

func (l *limited) String() string { return string(l.b) }

// ReadPPM reads a binary PPM (P6) with 8 or 16 bits per channel into a linear image (1.0 = max).
func ReadPPM(r io.Reader) (*Image, error) {
	br := bufio.NewReaderSize(r, 1<<20)
	var magic string
	var w, h, maxv int
	fields := []any{&magic, &w, &h, &maxv}
	for i := 0; i < len(fields); {
		tok, err := ppmToken(br)
		if err != nil {
			return nil, fmt.Errorf("ppm header: %w", err)
		}
		switch p := fields[i].(type) {
		case *string:
			*p = tok
		case *int:
			if *p, err = strconv.Atoi(tok); err != nil {
				return nil, fmt.Errorf("ppm header: %w", err)
			}
		}
		i++
	}
	if magic != "P6" || w <= 0 || h <= 0 || maxv <= 0 || maxv > 65535 || int64(w)*int64(h) > 200_000_000 {
		return nil, errors.New("not a supported PPM")
	}
	bpc := 1
	if maxv > 255 {
		bpc = 2
	}
	img := &Image{W: w, H: h, Pix: make([]float32, w*h*3)}
	row := make([]byte, w*3*bpc)
	scale := 1 / float32(maxv)
	for y := range h {
		if _, err := io.ReadFull(br, row); err != nil {
			return nil, fmt.Errorf("ppm data: %w", err)
		}
		dst := img.Pix[y*w*3 : (y+1)*w*3]
		if bpc == 1 {
			for i, b := range row {
				dst[i] = float32(b) * scale
			}
		} else {
			for i := range dst {
				dst[i] = float32(uint16(row[2*i])<<8|uint16(row[2*i+1])) * scale
			}
		}
	}
	return img, nil
}

// ppmToken reads one header token, skipping whitespace and comments, and the single whitespace
// byte after it.
func ppmToken(br *bufio.Reader) (string, error) {
	var tok []byte
	for {
		c, err := br.ReadByte()
		if err != nil {
			return "", err
		}
		switch {
		case c == '#' && len(tok) == 0:
			if _, err := br.ReadString('\n'); err != nil {
				return "", err
			}
		case c == ' ' || c == '\t' || c == '\n' || c == '\r':
			if len(tok) > 0 {
				return string(tok), nil
			}
		default:
			tok = append(tok, c)
			if len(tok) > 16 {
				return "", errors.New("token too long")
			}
		}
	}
}

// Downscale returns img reduced so that its longer edge is at most edge (box filter), or img
// itself when it is already that small.
func Downscale(img *Image, edge int) *Image {
	f := (max(img.W, img.H) + edge - 1) / edge
	if f <= 1 {
		return img
	}
	w, h := img.W/f, img.H/f
	out := &Image{W: w, H: h, Pix: make([]float32, w*h*3)}
	inv := 1 / float32(f*f)
	parallelRows(h, func(y0, y1 int) {
		for y := y0; y < y1; y++ {
			for x := range w {
				var s [3]float32
				for yy := y * f; yy < (y+1)*f; yy++ {
					p := img.Pix[(yy*img.W+x*f)*3:]
					for k := 0; k < f*3; k += 3 {
						s[0] += p[k]
						s[1] += p[k+1]
						s[2] += p[k+2]
					}
				}
				o := (y*w + x) * 3
				out.Pix[o], out.Pix[o+1], out.Pix[o+2] = s[0]*inv, s[1]*inv, s[2]*inv
			}
		}
	})
	return out
}
