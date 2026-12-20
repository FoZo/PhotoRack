package faces

import (
	"context"
	"database/sql"
	"fmt"
	"math"
	"os"
	"path/filepath"
	"strconv"
	"strings"
	"time"

	"photorack/internal/media"
)

// CropSize is the edge of the square face thumbnail.
const CropSize = 256

func (s *Service) cropDir() string { return filepath.Join(s.StateDir, "facethumbs") }

func (s *Service) cropPath(fp string, faceID int64) string {
	prefix := "xx"
	if len(fp) >= 2 {
		prefix = fp[:2]
	}
	return filepath.Join(s.cropDir(), prefix, fp+"-"+strconv.FormatInt(faceID, 10)+".webp")
}

// CropFile returns the cached 256x256 WebP crop of a face, creating it when missing. The
// cache key is the face id plus the content fingerprint of the media, so a changed file
// never serves a stale crop. The caller must have verified access to the face's media.
func (s *Service) CropFile(ctx context.Context, faceID int64) (string, error) {
	var ref MediaRef
	var x, y, w, h float64
	var ffp string
	var frame sql.NullInt64
	err := s.DB.R.QueryRowContext(ctx, `SELECT f.fp,f.x,f.y,f.w,f.h,f.frame_ms,m.id,m.fp,m.path,m.ext,m.category,COALESCE(m.duration_ms,0)
		FROM faces f JOIN media m ON m.id=f.media_id WHERE f.id=?`, faceID).Scan(&ffp, &x, &y, &w, &h, &frame, &ref.ID, &ref.FP, &ref.Path, &ref.Ext, &ref.Category, &ref.DurationMs)
	if err == sql.ErrNoRows || (err == nil && ffp != ref.FP) {
		return "", ErrNotFound
	}
	if err != nil {
		return "", err
	}
	out := s.cropPath(ref.FP, faceID)
	if _, err := os.Stat(out); err == nil {
		return out, nil
	}
	select {
	case s.cropSem <- struct{}{}:
		defer func() { <-s.cropSem }()
	case <-ctx.Done():
		return "", ctx.Err()
	}
	var thumb string
	if frame.Valid {
		// a face of a video: its box belongs to the frame it was found in
		if thumb, err = s.frameFile(ctx, ref, frame.Int64); err != nil {
			return "", err
		}
		defer os.Remove(thumb)
	} else if thumb, err = s.Thumb(ctx, ref, "md"); err != nil {
		return "", err
	}
	if s.Magick == "" {
		return "", media.ErrToolMissing
	}
	so, _, err := media.Run(ctx, 30*time.Second, s.Magick, append(append([]string{}, media.MagickLimits...), thumb+"[0]", "-format", "%w %h", "info:")...)
	if err != nil {
		return "", err
	}
	var iw, ih int
	if _, err := fmt.Sscanf(strings.TrimSpace(string(so)), "%d %d", &iw, &ih); err != nil || iw < 1 || ih < 1 {
		return "", fmt.Errorf("cannot read thumbnail size")
	}
	cx, cy, side := cropSquare(x, y, w, h, iw, ih)
	if err := os.MkdirAll(filepath.Dir(out), 0o750); err != nil {
		return "", err
	}
	tmp, err := os.CreateTemp(filepath.Dir(out), ".crop-*.webp")
	if err != nil {
		return "", err
	}
	tmp.Close()
	defer os.Remove(tmp.Name())
	args := append([]string{}, media.MagickLimits...)
	args = append(args, thumb+"[0]", "-crop", fmt.Sprintf("%dx%d+%d+%d", side, side, cx, cy), "+repage",
		"-resize", fmt.Sprintf("%dx%d!", CropSize, CropSize), "-strip", "-quality", "82", "webp:"+tmp.Name())
	if _, _, err := media.Run(ctx, 30*time.Second, s.Magick, args...); err != nil {
		return "", err
	}
	if err := os.Rename(tmp.Name(), out); err != nil {
		return "", err
	}
	return out, nil
}

// cropSquare computes a square pixel crop around a normalized face box with 50% padding,
// clamped to the image.
func cropSquare(x, y, w, h float64, iw, ih int) (left, top, side int) {
	cxp := (x + w/2) * float64(iw)
	cyp := (y + h/2) * float64(ih)
	sd := math.Max(w*float64(iw), h*float64(ih)) * 1.5
	sd = math.Max(sd, 16)
	sd = math.Min(sd, math.Min(float64(iw), float64(ih)))
	l := math.Min(math.Max(cxp-sd/2, 0), float64(iw)-sd)
	t := math.Min(math.Max(cyp-sd/2, 0), float64(ih)-sd)
	return int(math.Round(l)), int(math.Round(t)), int(math.Round(sd))
}

// SweepCrops removes cached crops whose face no longer exists or whose content changed.
func (s *Service) SweepCrops(ctx context.Context) {
	filepath.WalkDir(s.cropDir(), func(p string, d os.DirEntry, err error) error {
		if err != nil || d.IsDir() || ctx.Err() != nil {
			return nil
		}
		name := strings.TrimSuffix(d.Name(), ".webp")
		i := strings.LastIndexByte(name, '-')
		if i < 0 {
			os.Remove(p)
			return nil
		}
		id, perr := strconv.ParseInt(name[i+1:], 10, 64)
		var fp string
		qerr := sql.ErrNoRows
		if perr == nil {
			qerr = s.DB.R.QueryRowContext(ctx, `SELECT fp FROM faces WHERE id=?`, id).Scan(&fp)
		}
		if qerr == sql.ErrNoRows || (qerr == nil && fp != name[:i]) {
			if info, err := d.Info(); err == nil && time.Since(info.ModTime()) > time.Hour {
				os.Remove(p)
			}
		}
		return nil
	})
}
