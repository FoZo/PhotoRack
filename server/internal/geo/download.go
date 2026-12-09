package geo

import (
	"archive/zip"
	"bufio"
	"context"
	"errors"
	"fmt"
	"io"
	"net"
	"net/http"
	"net/url"
	"os"
	"path/filepath"
	"strings"
	"time"
)

// DefaultBaseURL is the GeoNames export directory.
const DefaultBaseURL = "https://download.geonames.org/export/dump/"

// Size limits (compressed download / uncompressed entry).
const (
	maxSmallDownload   = 20 << 20
	maxCitiesZip       = 100 << 20
	maxCitiesText      = 400 << 20
	maxAltZip          = 700 << 20
	maxAltUncompressed = 6 << 30 // bound on the decompressed alternateNamesV2.txt
)

// UpdateOptions controls Update.
type UpdateOptions struct {
	Dir     string // target directory
	BaseURL string // default DefaultBaseURL (must be https)
	NoAlt   bool   // skip the optional alternate names (Bulgarian) file
	Log     func(format string, args ...any)
	Client  *http.Client
}

func httpClient() *http.Client {
	tr := &http.Transport{
		Proxy:                 http.ProxyFromEnvironment,
		DialContext:           (&net.Dialer{Timeout: 30 * time.Second}).DialContext,
		TLSHandshakeTimeout:   30 * time.Second,
		ResponseHeaderTimeout: 60 * time.Second,
	}
	return &http.Client{
		Transport: tr,
		Timeout:   45 * time.Minute,
		CheckRedirect: func(req *http.Request, via []*http.Request) error {
			if req.URL.Scheme != "https" || len(via) > 5 {
				return errors.New("refusing redirect")
			}
			return nil
		},
	}
}

// download fetches url into a new temporary file inside dir, never exceeding limit bytes.
func download(ctx context.Context, c *http.Client, u string, dir string, limit int64) (string, error) {
	pu, err := url.Parse(u)
	if err != nil || pu.Scheme != "https" {
		return "", fmt.Errorf("only https URLs are allowed: %s", u)
	}
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, u, nil)
	if err != nil {
		return "", err
	}
	req.Header.Set("User-Agent", "photorack-geodata/1")
	resp, err := c.Do(req)
	if err != nil {
		return "", err
	}
	defer resp.Body.Close()
	if resp.StatusCode != 200 {
		return "", fmt.Errorf("%s: HTTP %d", u, resp.StatusCode)
	}
	if resp.ContentLength > limit {
		return "", fmt.Errorf("%s: too large (%d bytes)", u, resp.ContentLength)
	}
	f, err := os.CreateTemp(dir, ".dl-*")
	if err != nil {
		return "", err
	}
	n, err := io.Copy(f, io.LimitReader(resp.Body, limit+1))
	cerr := f.Close()
	if err == nil {
		err = cerr
	}
	if err == nil && n > limit {
		err = fmt.Errorf("%s: exceeds %d bytes", u, limit)
	}
	if err != nil {
		os.Remove(f.Name())
		return "", err
	}
	return f.Name(), nil
}

// openZipEntry opens name inside the zip at path; the caller must read it to EOF (the
// zip reader verifies the CRC there).
func openZipEntry(path, name string) (*zip.ReadCloser, io.ReadCloser, uint64, error) {
	zr, err := zip.OpenReader(path)
	if err != nil {
		return nil, nil, 0, err
	}
	for _, f := range zr.File {
		if f.Name == name {
			rc, err := f.Open()
			if err != nil {
				zr.Close()
				return nil, nil, 0, err
			}
			return zr, rc, f.UncompressedSize64, nil
		}
	}
	zr.Close()
	return nil, nil, 0, fmt.Errorf("%s not found in archive", name)
}

// extractZipEntry copies a zip entry to dst, verifying CRC and the uncompressed size limit.
func extractZipEntry(zipPath, name, dst string, limit int64) error {
	zr, rc, size, err := openZipEntry(zipPath, name)
	if err != nil {
		return err
	}
	defer zr.Close()
	defer rc.Close()
	if size > uint64(limit) {
		return fmt.Errorf("%s: uncompressed size too large", name)
	}
	f, err := os.Create(dst)
	if err != nil {
		return err
	}
	n, err := io.Copy(f, io.LimitReader(rc, limit+1))
	if cerr := f.Close(); err == nil {
		err = cerr
	}
	if err == nil && n > limit {
		err = fmt.Errorf("%s: exceeds %d bytes", name, limit)
	}
	if err != nil {
		os.Remove(dst)
	}
	return err
}

// Update downloads the dataset into o.Dir. Everything is fetched and verified in a staging
// directory first and only then renamed into place, so a failed update never leaves a
// half-written dataset. The alternate names file is reduced to Bulgarian rows of the ids
// that matter, so the result stays small.
func Update(ctx context.Context, o UpdateOptions) error {
	logf := o.Log
	if logf == nil {
		logf = func(string, ...any) {}
	}
	base := o.BaseURL
	if base == "" {
		base = DefaultBaseURL
	}
	if !strings.HasSuffix(base, "/") {
		base += "/"
	}
	c := o.Client
	if c == nil {
		c = httpClient()
	}
	if err := os.MkdirAll(o.Dir, 0o755); err != nil {
		return err
	}
	stage, err := os.MkdirTemp(o.Dir, ".stage-")
	if err != nil {
		return err
	}
	defer os.RemoveAll(stage)

	logf("downloading cities1000.zip")
	zp, err := download(ctx, c, base+"cities1000.zip", stage, maxCitiesZip)
	if err != nil {
		return err
	}
	if err := extractZipEntry(zp, FileCities, filepath.Join(stage, FileCities), maxCitiesText); err != nil {
		return fmt.Errorf("cities1000.zip: %w", err)
	}
	os.Remove(zp)
	for _, name := range []string{FileAdmin1, FileCountries} {
		logf("downloading %s", name)
		p, err := download(ctx, c, base+name, stage, maxSmallDownload)
		if err != nil {
			return err
		}
		if err := os.Rename(p, filepath.Join(stage, name)); err != nil {
			return err
		}
	}
	// Sanity check: the files must parse into a usable index.
	if _, err := Load(stage); err != nil {
		return fmt.Errorf("downloaded dataset is not usable: %w", err)
	}
	if !o.NoAlt {
		if err := fetchAltNames(ctx, c, base, stage, logf); err != nil {
			logf("warning: alternate names skipped: %v", err)
		}
	}
	for _, name := range []string{FileCities, FileAdmin1, FileCountries, FileAltNames} {
		src := filepath.Join(stage, name)
		if _, err := os.Stat(src); err != nil {
			continue
		}
		if err := os.Chmod(src, 0o644); err != nil {
			return err
		}
		if err := os.Rename(src, filepath.Join(o.Dir, name)); err != nil {
			return err
		}
	}
	if o.NoAlt {
		// A stale alternate names file would not match the new ids; keep the old one only if present.
		logf("alternate names not refreshed (--no-alt)")
	}
	logf("geodata updated in %s", o.Dir)
	return nil
}

func fetchAltNames(ctx context.Context, c *http.Client, base, stage string, logf func(string, ...any)) error {
	logf("downloading alternateNamesV2.zip (large, filtered to Bulgarian names)")
	zp, err := download(ctx, c, base+"alternateNamesV2.zip", stage, maxAltZip)
	if err != nil {
		return err
	}
	defer os.Remove(zp)
	wanted, err := WantedIDs(stage)
	if err != nil {
		return err
	}
	zr, rc, usize, err := openZipEntry(zp, "alternateNamesV2.txt")
	if err != nil {
		return err
	}
	if usize > maxAltUncompressed {
		zr.Close()
		return fmt.Errorf("alternateNamesV2.txt too large (%d bytes)", usize)
	}
	defer zr.Close()
	defer rc.Close()
	tmp := filepath.Join(stage, FileAltNames+".part")
	out, err := os.Create(tmp)
	if err != nil {
		return err
	}
	bw := bufio.NewWriter(out)
	br := bufio.NewReaderSize(io.LimitReader(rc, maxAltUncompressed+1), 1<<20)
	var kept int
	for {
		line, rerr := br.ReadString('\n')
		if line != "" {
			f := strings.SplitN(line, "\t", 4)
			if len(f) == 4 && f[2] == "bg" && wanted[f[1]] {
				bw.WriteString(line)
				if !strings.HasSuffix(line, "\n") {
					bw.WriteByte('\n')
				}
				kept++
			}
		}
		if rerr != nil {
			if rerr == io.EOF {
				break
			}
			out.Close()
			os.Remove(tmp)
			return rerr
		}
	}
	if err := bw.Flush(); err != nil {
		out.Close()
		return err
	}
	if err := out.Close(); err != nil {
		return err
	}
	if kept == 0 {
		os.Remove(tmp)
		return errors.New("no Bulgarian names found")
	}
	logf("kept %d Bulgarian names", kept)
	return os.Rename(tmp, filepath.Join(stage, FileAltNames))
}
