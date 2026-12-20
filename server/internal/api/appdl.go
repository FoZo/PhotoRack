package api

import (
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"io"
	"net/http"
	"os"
	"path/filepath"
	"sync"
	"time"
)

const apkName = "photorack.apk"

// legacyAPKName is the pre-rename download name; its route redirects to apkName.
const legacyAPKName = "photofolder.apk"

// appCache remembers the sha256 of the APK and recomputes it only when the file's
// size or modification time changes.
type appCache struct {
	mu     sync.Mutex
	path   string
	size   int64
	mtime  time.Time
	sha    string
	loaded bool
}

type appVersion struct {
	Version     *string
	VersionCode *int64
}

// apkDir picks the directory the APK is served from: $PHOTORACK_APP_DIR or the directory bundled in
// the image, whichever holds the APK with the higher versionCode (a tie goes to AppDir, so an
// explicitly published APK of the same version wins). A missing file never wins.
func (s *Server) apkDir() string {
	b := s.Cfg.BundledAppDir
	if b == "" || b == s.Cfg.AppDir {
		return s.Cfg.AppDir
	}
	code := func(dir string) int64 {
		st, err := os.Stat(filepath.Join(dir, apkName))
		if err != nil || !st.Mode().IsRegular() {
			return -2
		}
		if v := readVersionFile(filepath.Join(dir, apkName) + ".json"); v.VersionCode != nil {
			return *v.VersionCode
		}
		return -1
	}
	if code(b) > code(s.Cfg.AppDir) {
		return b
	}
	return s.Cfg.AppDir
}

func (s *Server) apkPath() string { return filepath.Join(s.apkDir(), apkName) }

// apkInfo returns the file's stat and sha256 (ok=false when there is no APK).
func (s *Server) apkInfo() (os.FileInfo, string, bool) {
	st, err := os.Stat(s.apkPath())
	if err != nil || !st.Mode().IsRegular() {
		return nil, "", false
	}
	c := &s.app
	c.mu.Lock()
	defer c.mu.Unlock()
	if c.loaded && c.path == s.apkPath() && c.size == st.Size() && c.mtime.Equal(st.ModTime()) {
		return st, c.sha, true
	}
	f, err := os.Open(s.apkPath())
	if err != nil {
		return nil, "", false
	}
	defer f.Close()
	h := sha256.New()
	if _, err := io.Copy(h, f); err != nil {
		return nil, "", false
	}
	c.path, c.size, c.mtime, c.sha, c.loaded = s.apkPath(), st.Size(), st.ModTime(), hex.EncodeToString(h.Sum(nil)), true
	return st, c.sha, true
}

// WarmAppInfo computes the APK hash at start so the first request is fast.
func (s *Server) WarmAppInfo() { go s.apkInfo() }

func (s *Server) readAppVersion() appVersion { return readVersionFile(s.apkPath() + ".json") }

func readVersionFile(path string) appVersion {
	var v struct {
		Version     *string `json:"version"`
		VersionCode *int64  `json:"versionCode"`
	}
	b, err := os.ReadFile(path)
	if err != nil || len(b) > 64<<10 || json.Unmarshal(b, &v) != nil {
		return appVersion{}
	}
	return appVersion{v.Version, v.VersionCode}
}

func (s *Server) metaApp(w http.ResponseWriter, r *http.Request) error {
	android := map[string]any{"available": false, "version": nil, "versionCode": nil, "size": nil, "sha256": nil, "url": nil}
	if st, sha, ok := s.apkInfo(); ok {
		v := s.readAppVersion()
		android = map[string]any{"available": true, "version": v.Version, "versionCode": v.VersionCode, "size": st.Size(), "sha256": sha, "url": "/download/" + apkName}
	}
	var ios any
	if s.Cfg.IOSAppURL != "" {
		ios = s.Cfg.IOSAppURL
	}
	w.Header().Set("Cache-Control", "no-cache")
	writeJSON(w, 200, map[string]any{"android": android, "ios": map[string]any{"url": ios}})
	return nil
}

// downloadAPK streams the APK with Range support.
func (s *Server) downloadAPK(w http.ResponseWriter, r *http.Request) {
	st, sha, ok := s.apkInfo()
	if !ok {
		s.writeErr(w, r, errNotFound())
		return
	}
	f, err := os.Open(s.apkPath())
	if err != nil {
		s.writeErr(w, r, errNotFound())
		return
	}
	defer f.Close()
	h := w.Header()
	h.Set("Content-Type", "application/vnd.android.package-archive")
	h.Set("Content-Disposition", `attachment; filename="`+apkName+`"`)
	h.Set("X-Content-Type-Options", "nosniff")
	h.Set("Cache-Control", "no-cache")
	h.Set("ETag", `"`+sha[:32]+`"`)
	http.ServeContent(w, r, apkName, st.ModTime(), f)
}

// featureFlags is the "features" object of /meta/info. It is extensible: every optional
// subsystem adds its own key here (faces = ML service configured).
func (s *Server) featureFlags() map[string]any {
	return map[string]any{"faces": s.Faces != nil, "places": s.Geo != nil && s.Geo.Ready(), "rawEditor": s.Develop.Available(),
		"emailCodes": s.mailCodesAvailable(), "passkeys": s.passkeyHost(), "cast": true, "folderRecursive": true}
}
