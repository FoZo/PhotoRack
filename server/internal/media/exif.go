package media

import (
	"bufio"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"math"
	"os/exec"
	"regexp"
	"strconv"
	"strings"
	"time"
	"unicode"
	"unicode/utf8"
)

// Meta is the extracted metadata of a media file.
type Meta struct {
	Width, Height int
	DurationMs    int64
	TakenAt       int64 // unix seconds, 0 if unknown
	Make, Model   string
	Lens          string
	ISO           int
	Exposure      string
	FNumber       float64
	Focal         float64
	Lat, Lon      *float64
	Orientation   int
	VCodec        string
	ACodec        string
}

type exifProc struct {
	cmd    *exec.Cmd
	stdin  io.WriteCloser
	stdout *bufio.Reader
}

// ExifPool runs a few exiftool -stay_open processes.
type ExifPool struct {
	bin   string
	procs chan *exifProc
}

// NewExifPool creates a pool with n processes (started lazily).
func NewExifPool(bin string, n int) *ExifPool {
	p := &ExifPool{bin: bin, procs: make(chan *exifProc, n)}
	for i := 0; i < n; i++ {
		p.procs <- nil
	}
	return p
}

func (p *ExifPool) start() (*exifProc, error) {
	cmd := exec.Command(p.bin, "-stay_open", "True", "-@", "-")
	in, err := cmd.StdinPipe()
	if err != nil {
		return nil, err
	}
	out, err := cmd.StdoutPipe()
	if err != nil {
		return nil, err
	}
	if err := cmd.Start(); err != nil {
		return nil, err
	}
	return &exifProc{cmd: cmd, stdin: in, stdout: bufio.NewReaderSize(out, 1<<20)}, nil
}

func (e *exifProc) kill() {
	if e == nil {
		return
	}
	e.stdin.Close()
	if e.cmd.Process != nil {
		e.cmd.Process.Kill()
	}
	go e.cmd.Wait()
}

// Close terminates all processes.
func (p *ExifPool) Close() {
	for i := 0; i < cap(p.procs); i++ {
		select {
		case e := <-p.procs:
			if e != nil {
				fmt.Fprint(e.stdin, "-stay_open\nFalse\n")
				e.stdin.Close()
				go e.cmd.Wait()
			}
		case <-time.After(2 * time.Second):
		}
	}
}

var tagArgs = []string{
	"-json", "-n", "-fast2",
	"-DateTimeOriginal", "-SubSecDateTimeOriginal", "-CreateDate", "-MediaCreateDate", "-TrackCreateDate",
	"-ImageWidth", "-ImageHeight", "-ExifImageWidth", "-ExifImageHeight", "-RawImageFullWidth", "-RawImageFullHeight",
	"-Orientation", "-Make", "-Model", "-LensModel", "-LensID", "-Lens", "-ISO", "-ExposureTime", "-FNumber",
	"-FocalLength", "-GPSLatitude", "-GPSLongitude", "-Duration", "-Rotation",
}

// Read extracts metadata for the given absolute paths in one batch.
func (p *ExifPool) Read(ctx context.Context, paths []string) (map[string]*Meta, error) {
	if p.bin == "" {
		return nil, ErrToolMissing
	}
	var e *exifProc
	select {
	case e = <-p.procs:
	case <-ctx.Done():
		return nil, ctx.Err()
	}
	var bad bool
	defer func() {
		if bad {
			e.kill()
			e = nil
		}
		p.procs <- e
	}()
	if e == nil {
		var err error
		if e, err = p.start(); err != nil {
			bad = false
			return nil, err
		}
	}
	var sb strings.Builder
	for _, a := range tagArgs {
		sb.WriteString(a + "\n")
	}
	for _, f := range paths {
		if strings.ContainsAny(f, "\n\r") {
			continue
		}
		sb.WriteString(f + "\n")
	}
	sb.WriteString("-execute\n")
	if _, err := io.WriteString(e.stdin, sb.String()); err != nil {
		bad = true
		return nil, err
	}
	timer := time.AfterFunc(120*time.Second, func() { e.kill() })
	defer timer.Stop()
	var body strings.Builder
	for {
		line, err := e.stdout.ReadString('\n')
		if err != nil {
			bad = true
			return nil, fmt.Errorf("exiftool read: %w", err)
		}
		if strings.HasPrefix(line, "{ready}") {
			break
		}
		if body.Len() < 64<<20 {
			body.WriteString(line)
		}
	}
	res := map[string]*Meta{}
	s := strings.TrimSpace(body.String())
	if s == "" {
		return res, nil
	}
	var arr []map[string]any
	if err := json.Unmarshal([]byte(s), &arr); err != nil {
		return res, nil
	}
	for _, m := range arr {
		src, _ := m["SourceFile"].(string)
		if src == "" {
			continue
		}
		res[src] = metaFromTags(m)
	}
	return res, nil
}

func num(v any) (float64, bool) {
	switch x := v.(type) {
	case float64:
		return x, true
	case string:
		f, err := strconv.ParseFloat(strings.TrimSpace(x), 64)
		return f, err == nil
	}
	return 0, false
}

// maxMetaString bounds every metadata string taken from file content.
const maxMetaString = 128

// CleanMeta strips control and bidi-override characters and truncates to maxMetaString runes.
func CleanMeta(s string) string {
	var b strings.Builder
	n := 0
	for _, r := range s {
		if r == utf8.RuneError || unicode.IsControl(r) || r == 0x2028 || r == 0x2029 || (r >= 0x202a && r <= 0x202e) || (r >= 0x2066 && r <= 0x2069) {
			continue
		}
		if n >= maxMetaString {
			break
		}
		b.WriteRune(r)
		n++
	}
	return strings.TrimSpace(b.String())
}

func str(v any) string {
	switch x := v.(type) {
	case string:
		return CleanMeta(x)
	case float64:
		return strconv.FormatFloat(x, 'f', -1, 64)
	}
	return ""
}

// ParseExifDate parses exiftool date strings. Dates without a zone are treated as UTC
// (wall clock time is preserved for display).
func ParseExifDate(s string) int64 {
	s = strings.TrimSpace(s)
	if len(s) < 10 || strings.HasPrefix(s, "0000") {
		return 0
	}
	layouts := []string{
		"2006:01:02 15:04:05.999999999Z07:00", "2006:01:02 15:04:05Z07:00",
		"2006:01:02 15:04:05.999999999", "2006:01:02 15:04:05", "2006-01-02T15:04:05Z07:00", "2006-01-02 15:04:05", "2006:01:02",
	}
	for _, l := range layouts {
		if t, err := time.Parse(l, s); err == nil {
			if t.Year() < 1971 || t.Year() > time.Now().Year()+1 {
				return 0
			}
			return t.Unix()
		}
	}
	return 0
}

func metaFromTags(m map[string]any) *Meta {
	md := &Meta{}
	for _, k := range []string{"SubSecDateTimeOriginal", "DateTimeOriginal", "CreateDate", "MediaCreateDate", "TrackCreateDate"} {
		if v, ok := m[k]; ok {
			if t := ParseExifDate(str(v)); t > 0 {
				md.TakenAt = t
				break
			}
		}
	}
	pick := func(wk, hk string) (int, int) {
		w, ok1 := num(m[wk])
		h, ok2 := num(m[hk])
		if ok1 && ok2 && w > 0 && h > 0 {
			return int(w), int(h)
		}
		return 0, 0
	}
	bw, bh := 0, 0
	for _, pair := range [][2]string{{"ImageWidth", "ImageHeight"}, {"ExifImageWidth", "ExifImageHeight"}, {"RawImageFullWidth", "RawImageFullHeight"}} {
		w, h := pick(pair[0], pair[1])
		if w*h > bw*bh {
			bw, bh = w, h
		}
	}
	md.Width, md.Height = bw, bh
	if o, ok := num(m["Orientation"]); ok {
		md.Orientation = int(o)
		if o >= 5 && o <= 8 {
			md.Width, md.Height = md.Height, md.Width
		}
	}
	if r, ok := num(m["Rotation"]); ok && (int(r) == 90 || int(r) == 270) {
		md.Width, md.Height = md.Height, md.Width
	}
	md.Make = str(m["Make"])
	md.Model = str(m["Model"])
	for _, k := range []string{"LensModel", "Lens", "LensID"} {
		if s := str(m[k]); s != "" {
			md.Lens = s
			break
		}
	}
	if v, ok := num(m["ISO"]); ok {
		md.ISO = int(v)
	}
	if v, ok := num(m["ExposureTime"]); ok && v > 0 {
		if v < 1 {
			md.Exposure = fmt.Sprintf("1/%d", int(math.Round(1/v)))
		} else {
			md.Exposure = strconv.FormatFloat(v, 'f', -1, 64)
		}
	}
	if v, ok := num(m["FNumber"]); ok {
		md.FNumber = math.Round(v*10) / 10
	}
	if v, ok := num(m["FocalLength"]); ok {
		md.Focal = math.Round(v*10) / 10
	}
	lat, ok1 := num(m["GPSLatitude"])
	lon, ok2 := num(m["GPSLongitude"])
	if ok1 && ok2 && math.Abs(lat) <= 90 && math.Abs(lon) <= 180 && !(lat == 0 && lon == 0) {
		md.Lat, md.Lon = &lat, &lon
	}
	if d, ok := num(m["Duration"]); ok && d > 0 {
		md.DurationMs = int64(d * 1000)
	}
	return md
}

var iso6709Re = regexp.MustCompile(`^([+-]\d{1,2}(?:\.\d+)?)([+-]\d{1,3}(?:\.\d+)?)(?:[+-]|/|C|$)`)

// parseISO6709 reads the place of a video in decimal degrees, such as "+42.6977+023.3219/".
func parseISO6709(s string) (lat, lon float64, ok bool) {
	m := iso6709Re.FindStringSubmatch(strings.TrimSpace(s))
	if m == nil {
		return 0, 0, false
	}
	lat, _ = strconv.ParseFloat(m[1], 64)
	lon, _ = strconv.ParseFloat(m[2], 64)
	return lat, lon, math.Abs(lat) <= 90 && math.Abs(lon) <= 180 && !(lat == 0 && lon == 0)
}

// ProbeVideo runs ffprobe and merges the result into md. It also finds the place of a video:
// cameras write it behind the picture data, where the quick exiftool pass (-fast2) does not look.
func ProbeVideo(ctx context.Context, tools *Tools, path string, md *Meta) error {
	if tools.FFprobe == "" {
		return ErrToolMissing
	}
	in, err := FFInputArgs(path)
	if err != nil {
		return err
	}
	args := []string{"-v", "error", "-print_format", "json", "-show_format", "-show_streams"}
	args = append(args, in...)
	args = append(args, "--", path)
	out, _, err := Run(ctx, 60*time.Second, tools.FFprobe, args...)
	if err != nil {
		return err
	}
	var pr struct {
		Streams []struct {
			CodecType string `json:"codec_type"`
			CodecName string `json:"codec_name"`
			Width     int    `json:"width"`
			Height    int    `json:"height"`
			Duration  string `json:"duration"`
			Tags      struct {
				Rotate string `json:"rotate"`
			} `json:"tags"`
			SideData []struct {
				Rotation float64 `json:"rotation"`
			} `json:"side_data_list"`
			Disposition struct {
				AttachedPic int `json:"attached_pic"`
			} `json:"disposition"`
		} `json:"streams"`
		Format struct {
			Duration string `json:"duration"`
			Tags     struct {
				CreationTime string `json:"creation_time"`
				Location     string `json:"location"`
				LocationEng  string `json:"location-eng"`
				LocationQT   string `json:"com.apple.quicktime.location.ISO6709"`
			} `json:"tags"`
		} `json:"format"`
	}
	if err := json.Unmarshal(out, &pr); err != nil {
		return err
	}
	gotV, gotA := false, false
	for _, s := range pr.Streams {
		switch s.CodecType {
		case "video":
			if gotV || s.Disposition.AttachedPic == 1 {
				continue
			}
			gotV = true
			md.VCodec = CleanMeta(s.CodecName)
			w, h := s.Width, s.Height
			rot := 0.0
			if s.Tags.Rotate != "" {
				rot, _ = strconv.ParseFloat(s.Tags.Rotate, 64)
			}
			for _, sd := range s.SideData {
				if sd.Rotation != 0 {
					rot = sd.Rotation
				}
			}
			if r := int(math.Abs(rot)) % 180; r == 90 {
				w, h = h, w
			}
			if w > 0 && h > 0 {
				md.Width, md.Height = w, h
			}
		case "audio":
			if !gotA {
				gotA = true
				md.ACodec = CleanMeta(s.CodecName)
			}
		}
	}
	if d, err := strconv.ParseFloat(pr.Format.Duration, 64); err == nil && d > 0 {
		md.DurationMs = int64(d * 1000)
	}
	if md.TakenAt == 0 && pr.Format.Tags.CreationTime != "" {
		if t, err := time.Parse(time.RFC3339Nano, pr.Format.Tags.CreationTime); err == nil && t.Year() > 1971 {
			md.TakenAt = t.Unix()
		}
	}
	if md.Lat == nil {
		for _, loc := range []string{pr.Format.Tags.LocationQT, pr.Format.Tags.Location, pr.Format.Tags.LocationEng} {
			if lat, lon, ok := parseISO6709(loc); ok {
				md.Lat, md.Lon = &lat, &lon
				break
			}
		}
	}
	if !gotV {
		return errors.New("no video stream")
	}
	return nil
}
