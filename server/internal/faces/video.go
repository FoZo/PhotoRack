package faces

import (
	"context"
	"errors"
	"io"
	"math"
	"os"
	"path/filepath"
	"sort"
)

// KVVideos is the kv key of the admin setting that turns face detection in videos on ("true").
// It is off by default: every video costs about as much as VideoFrames photos.
const KVVideos = "setting_face_videos"

// VideoFrames is the most frames of one video that are searched for faces.
const VideoFrames = 6

// VideosOn reports whether videos are searched for faces (admin setting).
func (s *Service) VideosOn(ctx context.Context) bool {
	var v string
	return s.DB.R.QueryRowContext(ctx, `SELECT value FROM kv WHERE key=?`, KVVideos).Scan(&v) == nil && v == "true"
}

// VideoFrameTimes returns the moments (ms) of the frames searched for faces: up to VideoFrames,
// one per two seconds of video, each in the middle of an equal part of it. Without a known
// duration the frame at one second and the first frame are used.
func VideoFrameTimes(durationMs int64) []int64 {
	if durationMs <= 0 {
		return []int64{1000, 0}
	}
	n := min(int64(VideoFrames), max(1, durationMs/2000))
	out := make([]int64, n)
	for i := range out {
		out[i] = durationMs * int64(2*i+1) / (2 * n)
	}
	return out
}

// videoFace is a face found in one frame of a video.
type videoFace struct {
	DetectedFace
	frameMs int64
}

// quality ranks the faces of one person in a video: certain faces first, then the larger and
// more certain ones.
func (f videoFace) quality() float64 {
	q := f.Score * math.Sqrt(math.Max(0, f.Box[2]*f.Box[3]))
	if f.Score >= MinScore {
		q++
	}
	return q
}

// pickVideoFaces keeps one face per person of a video: the faces of all frames are taken best
// first, and a face as similar to a kept one as clustering requires to join a person is the
// same person again. Two faces of one video are otherwise never the same person (see Cluster).
func pickVideoFaces(found []videoFace, threshold float32) []videoFace {
	sort.SliceStable(found, func(i, j int) bool { return found[i].quality() > found[j].quality() })
	var keep []videoFace
	for _, f := range found {
		dup := false
		for _, k := range keep {
			if Dot(f.Embedding, k.Embedding) >= threshold {
				dup = true
				break
			}
		}
		if !dup {
			keep = append(keep, f)
		}
	}
	return keep
}

func (s *Service) frameDir() string { return filepath.Join(s.StateDir, "faceframes") }

// frameFile writes the frame at atMs of a video to a temporary file; the caller removes it.
func (s *Service) frameFile(ctx context.Context, ref MediaRef, atMs int64) (string, error) {
	if s.Frame == nil {
		return "", errors.New("no frame extractor")
	}
	if err := os.MkdirAll(s.frameDir(), 0o750); err != nil {
		return "", err
	}
	tmp, err := os.CreateTemp(s.frameDir(), "frame-*.webp")
	if err != nil {
		return "", err
	}
	tmp.Close()
	if err := s.Frame(ctx, ref, atMs, tmp.Name()); err != nil {
		os.Remove(tmp.Name())
		return "", err
	}
	return tmp.Name(), nil
}

func (s *Service) frameData(ctx context.Context, ref MediaRef, atMs int64) ([]byte, error) {
	p, err := s.frameFile(ctx, ref, atMs)
	if err != nil {
		return nil, err
	}
	defer os.Remove(p)
	f, err := os.Open(p)
	if err != nil {
		return nil, err
	}
	defer f.Close()
	data, err := io.ReadAll(io.LimitReader(f, maxImageBytes+1))
	if err == nil && len(data) > maxImageBytes {
		err = errors.New("frame too large")
	}
	return data, err
}

// processVideo detects the faces in several frames of a video and stores one face per person,
// each with the moment of its frame. A returned error means "try again later".
func (s *Service) processVideo(ctx context.Context, ref MediaRef) error {
	var found []videoFace
	var model string
	frames := 0
	for _, at := range VideoFrameTimes(ref.DurationMs) {
		data, err := s.frameData(ctx, ref, at)
		if err != nil {
			if ctx.Err() != nil {
				return ctx.Err()
			}
			continue // past the end or an unreadable spot: the other frames still count
		}
		faces, m, err := s.Client.Detect(ctx, data)
		if err != nil {
			var perm *PermanentError
			if errors.As(err, &perm) {
				continue
			}
			return err
		}
		frames++
		model = m
		for _, f := range faces {
			found = append(found, videoFace{f, at})
		}
	}
	if frames == 0 {
		// No usable frame: do not retry until the file changes.
		return s.markScan(ctx, ref, 2, 0)
	}
	s.setModel(model)
	keep := pickVideoFaces(found, s.Threshold)
	faces := make([]DetectedFace, len(keep))
	at := make([]int64, len(keep))
	for i, k := range keep {
		faces[i], at[i] = k.DetectedFace, k.frameMs
	}
	return s.storeFaces(ctx, ref, faces, at, model)
}
