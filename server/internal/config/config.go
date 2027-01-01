// Package config loads the server configuration from environment variables.
package config

import (
	"crypto/rand"
	"encoding/base64"
	"encoding/hex"
	"fmt"
	"log/slog"
	"net"
	"net/url"
	"os"
	"path/filepath"
	"runtime"
	"runtime/debug"
	"sort"
	"strconv"
	"strings"
	"time"
)

// Build information, set at link time (see the Dockerfile):
//
//	-X photorack/internal/config.Version=1.3.0 -X photorack/internal/config.Commit=abc1234 -X photorack/internal/config.BuildDate=2026-01-31T12:00:00Z
//
// The single source of truth for the version is the VERSION file at the repository root. A plain
// `go build` reports "dev".
var (
	Version   = "dev"
	Commit    = ""
	BuildDate = ""
)

// APIMajor is the major version of the HTTP API (docs/API.md); bumped only for breaking changes.
const APIMajor = 1

// BuildInfo returns version, commit and build date. When the commit was not set at link time it is
// taken from the VCS data the Go toolchain embeds (short hash), if any.
func BuildInfo() (version, commit, buildDate string) {
	commit = Commit
	if commit == "" {
		if bi, ok := debug.ReadBuildInfo(); ok {
			for _, s := range bi.Settings {
				if s.Key == "vcs.revision" && s.Value != "" {
					commit = s.Value
					if len(commit) > 7 {
						commit = commit[:7]
					}
				}
			}
		}
	}
	return Version, commit, BuildDate
}

// Config holds all runtime settings.
type Config struct {
	Listen           string
	BaseURL          string
	BaseOrigin       string // scheme://host[:port] derived from BaseURL
	DataDir          string
	StateDir         string
	BackupDir        string // where folder backups are written (a mount), see internal/backup
	EgressProxy      string // proxy for backups to other hosts; "" = direct
	WebDir           string
	SecretKey        []byte
	SecretKeyFromEnv bool // PHOTORACK_SECRET_KEY is set
	AdminUsername    string
	AdminPassword    string
	ScanInterval     time.Duration
	Workers          int
	TranscodeOnScan  bool
	RawCacheBytes    int64  // decoded RAW images kept on disk for the RAW editor (0 = none)
	HWAccel          string // "" (software) or "vaapi"
	HWAccelDevice    string
	Require2FA       bool
	TrustedProxies   []*net.IPNet
	InsecureCookies  bool
	TrashDays        int
	MaxUploadBytes   int64
	MinFreeBytes     int64 // free space on the data volume that uploads must leave untouched (0 = no check)
	LogLevel         slog.Level
	ExtraOrigins     []string // additional allowed Origin values (dev servers)

	// Faces (optional ML service); MLURL empty = feature disabled.
	MLURL          string
	MLToken        string
	FaceThreshold  float64
	FaceMinPx      int // smallest face (px) grouped automatically
	FaceMinCluster int
	// GeodataBundledDir holds the GeoNames files shipped in the Docker image (fallback when
	// $PHOTORACK_STATE_DIR/geonames has none).
	GeodataBundledDir string
	AppDir            string // directory with the Android APK and its .json version file
	IOSAppURL         string // optional TestFlight/App Store link

	// BundledAppDir holds the APK shipped inside the image (preferred over AppDir when newer).
	BundledAppDir string

	// Upgrade and storage safety.
	SkipMigrationBackup  bool    // start even when the pre-migration backup fails
	AllowNewDB           bool    // allow creating an empty DB although markers show one existed
	StorageWarnFreePct   float64 // warn below this free percentage
	StorageWarnFreeBytes int64   // warn below this many free bytes
	ScanMaxMissingPct    int     // a scan removing more than this percent of the index needs confirmation (0 = off)

	// Vaults: plaintext scratch directory (recommended tmpfs) and Argon2id memory in MiB.
	VaultTmp          string
	VaultKDFMemoryMiB int
}

// SecureCookies reports whether cookies get the Secure attribute (and __Host- prefix).
func (c *Config) SecureCookies() bool { return !c.InsecureCookies }

// SessionCookieName returns the session cookie name.
func (c *Config) SessionCookieName() string {
	if c.InsecureCookies {
		return "photorack_session"
	}
	return "__Host-photorack_session"
}

// IsHTTPS reports whether the public base URL uses https.
func (c *Config) IsHTTPS() bool { return strings.HasPrefix(c.BaseURL, "https://") }

const (
	envPrefix       = "PHOTORACK_"
	legacyEnvPrefix = "PF_" // pre-rename prefix, still accepted as a fallback
)

// LookupEnv reads a PHOTORACK_* variable. When it is unset or blank the legacy PF_* name of the
// same setting (e.g. PF_DATA_DIR for PHOTORACK_DATA_DIR) is used as a fallback, so existing
// deployments keep working across the rename. This is the single place where old names are
// resolved; use it instead of os.Getenv for every PHOTORACK_* setting.
func LookupEnv(key string) (string, bool) {
	if v, ok := os.LookupEnv(key); ok && strings.TrimSpace(v) != "" {
		return v, true
	}
	if strings.HasPrefix(key, envPrefix) {
		if v, ok := os.LookupEnv(legacyEnvPrefix + strings.TrimPrefix(key, envPrefix)); ok && strings.TrimSpace(v) != "" {
			return v, true
		}
	}
	return "", false
}

// Getenv is LookupEnv returning "" when the variable is unset.
func Getenv(key string) string {
	v, _ := LookupEnv(key)
	return v
}

// LegacyEnvNames returns the deprecated PF_* variables present in the environment, sorted.
func LegacyEnvNames() []string {
	var out []string
	for _, kv := range os.Environ() {
		name, _, _ := strings.Cut(kv, "=")
		if strings.HasPrefix(name, legacyEnvPrefix) {
			out = append(out, name)
		}
	}
	sort.Strings(out)
	return out
}

// WarnLegacyEnv logs a single deprecation warning listing the old PF_* names found.
// It returns the names (nil when there are none).
func WarnLegacyEnv(log *slog.Logger) []string {
	names := LegacyEnvNames()
	if len(names) > 0 {
		log.Warn("deprecated PF_* environment variables are still accepted but will be removed in a future release; rename them to PHOTORACK_*",
			"variables", strings.Join(names, ","))
	}
	return names
}

func env(key, def string) string {
	if v, ok := LookupEnv(key); ok {
		return strings.TrimSpace(v)
	}
	return def
}

func envBool(key string, def bool) bool {
	v := strings.ToLower(env(key, ""))
	switch v {
	case "1", "true", "yes", "on":
		return true
	case "0", "false", "no", "off":
		return false
	}
	return def
}

// Load reads and validates configuration from the environment.
func Load() (*Config, error) {
	c := &Config{}
	c.Listen = env("PHOTORACK_LISTEN", ":8080")
	// With only a hostname given (the compose file), the public URL is https:// plus that name.
	defaultURL := "http://localhost:8080"
	if d := env("PHOTORACK_DOMAIN", ""); d != "" {
		defaultURL = "https://" + d
	}
	c.BaseURL = strings.TrimRight(env("PHOTORACK_BASE_URL", defaultURL), "/")
	u, err := url.Parse(c.BaseURL)
	if err != nil || (u.Scheme != "http" && u.Scheme != "https") || u.Host == "" {
		return nil, fmt.Errorf("PHOTORACK_BASE_URL must be an absolute http(s) URL")
	}
	c.BaseOrigin = u.Scheme + "://" + u.Host
	c.DataDir = env("PHOTORACK_DATA_DIR", "/photos")
	c.StateDir = env("PHOTORACK_STATE_DIR", "/state")
	c.BackupDir = env("PHOTORACK_BACKUP_DIR", "/backup")
	if c.EgressProxy = env("PHOTORACK_EGRESS_PROXY", ""); c.EgressProxy != "" {
		if u, err := url.Parse(c.EgressProxy); err != nil || u.Scheme != "http" || u.Host == "" {
			return nil, fmt.Errorf("PHOTORACK_EGRESS_PROXY must look like http://host:port")
		}
	}
	c.WebDir = env("PHOTORACK_WEB_DIR", "/app/web")
	c.AdminUsername = env("PHOTORACK_ADMIN_USERNAME", "")
	c.AdminPassword = Getenv("PHOTORACK_ADMIN_PASSWORD")
	c.ScanInterval, err = time.ParseDuration(env("PHOTORACK_SCAN_INTERVAL", "30m"))
	if err != nil {
		return nil, fmt.Errorf("PHOTORACK_SCAN_INTERVAL: %w", err)
	}
	w := runtime.NumCPU() / 2
	if w < 1 {
		w = 1
	}
	if v := env("PHOTORACK_WORKERS", ""); v != "" {
		n, err := strconv.Atoi(v)
		if err != nil || n < 1 || n > 64 {
			return nil, fmt.Errorf("PHOTORACK_WORKERS must be 1..64")
		}
		w = n
	}
	c.Workers = w
	c.TranscodeOnScan = envBool("PHOTORACK_TRANSCODE_ON_SCAN", false)
	switch v := strings.ToLower(env("PHOTORACK_HWACCEL", "")); v {
	case "", "off", "none", "false":
		c.HWAccel = ""
	case "vaapi":
		c.HWAccel = v
	default:
		return nil, fmt.Errorf("PHOTORACK_HWACCEL must be off or vaapi")
	}
	c.HWAccelDevice = env("PHOTORACK_HWACCEL_DEVICE", "/dev/dri/renderD128")
	c.Require2FA = envBool("PHOTORACK_REQUIRE_2FA", false)
	c.InsecureCookies = envBool("PHOTORACK_INSECURE_COOKIES", false)
	c.TrashDays, err = strconv.Atoi(env("PHOTORACK_TRASH_DAYS", "30"))
	if err != nil || c.TrashDays < 0 {
		return nil, fmt.Errorf("PHOTORACK_TRASH_DAYS invalid")
	}
	c.MaxUploadBytes, err = strconv.ParseInt(env("PHOTORACK_MAX_UPLOAD_BYTES", "21474836480"), 10, 64)
	if err != nil || c.MaxUploadBytes < 1 {
		return nil, fmt.Errorf("PHOTORACK_MAX_UPLOAD_BYTES invalid")
	}
	c.MinFreeBytes, err = strconv.ParseInt(env("PHOTORACK_MIN_FREE_BYTES", "1073741824"), 10, 64)
	if err != nil || c.MinFreeBytes < 0 {
		return nil, fmt.Errorf("PHOTORACK_MIN_FREE_BYTES invalid")
	}
	c.RawCacheBytes, err = strconv.ParseInt(env("PHOTORACK_RAW_CACHE_BYTES", "4294967296"), 10, 64)
	if err != nil || c.RawCacheBytes < 0 {
		return nil, fmt.Errorf("PHOTORACK_RAW_CACHE_BYTES invalid")
	}
	switch strings.ToLower(env("PHOTORACK_LOG_LEVEL", "info")) {
	case "debug":
		c.LogLevel = slog.LevelDebug
	case "warn", "warning":
		c.LogLevel = slog.LevelWarn
	case "error":
		c.LogLevel = slog.LevelError
	default:
		c.LogLevel = slog.LevelInfo
	}
	for _, p := range strings.Split(env("PHOTORACK_TRUSTED_PROXIES", "127.0.0.1/32,::1/128"), ",") {
		p = strings.TrimSpace(p)
		if p == "" {
			continue
		}
		if !strings.Contains(p, "/") {
			if strings.Contains(p, ":") {
				p += "/128"
			} else {
				p += "/32"
			}
		}
		_, n, err := net.ParseCIDR(p)
		if err != nil {
			return nil, fmt.Errorf("PHOTORACK_TRUSTED_PROXIES: %w", err)
		}
		c.TrustedProxies = append(c.TrustedProxies, n)
	}
	for _, o := range strings.Split(env("PHOTORACK_ALLOWED_ORIGINS", ""), ",") {
		if o = strings.TrimRight(strings.TrimSpace(o), "/"); o != "" {
			c.ExtraOrigins = append(c.ExtraOrigins, o)
		}
	}
	c.AppDir = env("PHOTORACK_APP_DIR", "")
	c.IOSAppURL = env("PHOTORACK_IOS_APP_URL", "")
	if c.IOSAppURL != "" {
		if iu, err := url.Parse(c.IOSAppURL); err != nil || (iu.Scheme != "https" && iu.Scheme != "http") || iu.Host == "" {
			return nil, fmt.Errorf("PHOTORACK_IOS_APP_URL must be an absolute http(s) URL")
		}
	}
	if v := env("PHOTORACK_ML_URL", ""); v != "" {
		mu, err := url.Parse(v)
		if err != nil || (mu.Scheme != "http" && mu.Scheme != "https") || mu.Host == "" {
			return nil, fmt.Errorf("PHOTORACK_ML_URL must be an absolute http(s) URL")
		}
		c.MLURL = strings.TrimRight(v, "/")
		c.MLToken = env("PHOTORACK_ML_TOKEN", "")
		if f := env("PHOTORACK_ML_TOKEN_FILE", ""); c.MLToken == "" && f != "" {
			b, err := os.ReadFile(f)
			if err != nil {
				return nil, fmt.Errorf("PHOTORACK_ML_TOKEN_FILE: %w", err)
			}
			c.MLToken = strings.TrimSpace(string(b))
		}
		if len(c.MLToken) < 16 {
			return nil, fmt.Errorf("PHOTORACK_ML_TOKEN or PHOTORACK_ML_TOKEN_FILE (at least 16 characters) is required when PHOTORACK_ML_URL is set")
		}
	}
	c.FaceThreshold, err = strconv.ParseFloat(env("PHOTORACK_FACE_THRESHOLD", "0.50"), 64)
	if err != nil || c.FaceThreshold <= 0 || c.FaceThreshold >= 1 {
		return nil, fmt.Errorf("PHOTORACK_FACE_THRESHOLD must be between 0 and 1")
	}
	c.FaceMinCluster, err = strconv.Atoi(env("PHOTORACK_FACE_MIN_CLUSTER", "3"))
	if err != nil || c.FaceMinCluster < 1 || c.FaceMinCluster > 1000 {
		return nil, fmt.Errorf("PHOTORACK_FACE_MIN_CLUSTER must be 1..1000")
	}
	c.FaceMinPx, err = strconv.Atoi(env("PHOTORACK_FACE_MIN_PX", "60"))
	if err != nil || c.FaceMinPx < 0 || c.FaceMinPx > 1000 {
		return nil, fmt.Errorf("PHOTORACK_FACE_MIN_PX must be 0..1000")
	}
	c.BundledAppDir = env("PHOTORACK_BUNDLED_APP_DIR", "/usr/share/photorack/app")
	c.SkipMigrationBackup = envBool("PHOTORACK_SKIP_MIGRATION_BACKUP", false)
	c.AllowNewDB = envBool("PHOTORACK_ALLOW_NEW_DB", false)
	c.StorageWarnFreePct, err = strconv.ParseFloat(env("PHOTORACK_STORAGE_WARN_FREE_PERCENT", "5"), 64)
	if err != nil || c.StorageWarnFreePct < 0 || c.StorageWarnFreePct > 100 {
		return nil, fmt.Errorf("PHOTORACK_STORAGE_WARN_FREE_PERCENT must be 0..100")
	}
	c.StorageWarnFreeBytes, err = strconv.ParseInt(env("PHOTORACK_STORAGE_WARN_FREE_BYTES", "2147483648"), 10, 64)
	if err != nil || c.StorageWarnFreeBytes < 0 {
		return nil, fmt.Errorf("PHOTORACK_STORAGE_WARN_FREE_BYTES invalid")
	}
	c.ScanMaxMissingPct, err = strconv.Atoi(env("PHOTORACK_SCAN_MAX_MISSING_PERCENT", "50"))
	if err != nil || c.ScanMaxMissingPct < 0 || c.ScanMaxMissingPct > 100 {
		return nil, fmt.Errorf("PHOTORACK_SCAN_MAX_MISSING_PERCENT must be 0..100")
	}
	c.GeodataBundledDir = env("PHOTORACK_GEODATA_BUNDLED_DIR", "/usr/share/photorack/geonames")
	c.VaultKDFMemoryMiB, err = strconv.Atoi(env("PHOTORACK_VAULT_KDF_MEMORY_MIB", "256"))
	if err != nil || c.VaultKDFMemoryMiB < 1 || c.VaultKDFMemoryMiB > 4096 {
		return nil, fmt.Errorf("PHOTORACK_VAULT_KDF_MEMORY_MIB must be 1..4096")
	}
	c.VaultTmp = env("PHOTORACK_VAULT_TMP", "")
	if abs, err := filepath.Abs(c.DataDir); err == nil {
		c.DataDir = abs
	}
	if abs, err := filepath.Abs(c.StateDir); err == nil {
		c.StateDir = abs
	}
	if c.VaultTmp == "" {
		c.VaultTmp = filepath.Join(c.StateDir, "vault-tmp")
	} else if abs, err := filepath.Abs(c.VaultTmp); err == nil {
		c.VaultTmp = abs
	}
	if c.AppDir == "" {
		c.AppDir = filepath.Join(c.StateDir, "app")
	} else if abs, err := filepath.Abs(c.AppDir); err == nil {
		c.AppDir = abs
	}
	return c, nil
}

// LoadSecretKey resolves the 32-byte encryption key from PHOTORACK_SECRET_KEY or a key
// file inside the state directory (generated on first use, mode 0600).
func (c *Config) LoadSecretKey() error {
	if v := env("PHOTORACK_SECRET_KEY", ""); v != "" {
		k, err := decodeKey(v)
		if err != nil {
			return fmt.Errorf("PHOTORACK_SECRET_KEY: %w", err)
		}
		c.SecretKey, c.SecretKeyFromEnv = k, true
		return nil
	}
	p := filepath.Join(c.StateDir, "secret.key")
	if b, err := os.ReadFile(p); err == nil {
		k, err := decodeKey(strings.TrimSpace(string(b)))
		if err != nil {
			return fmt.Errorf("%s: %w", p, err)
		}
		c.SecretKey = k
		return nil
	}
	k := make([]byte, 32)
	if _, err := rand.Read(k); err != nil {
		return err
	}
	if err := os.MkdirAll(c.StateDir, 0o750); err != nil {
		return err
	}
	if err := os.WriteFile(p, []byte(hex.EncodeToString(k)+"\n"), 0o600); err != nil {
		return err
	}
	c.SecretKey = k
	return nil
}

func decodeKey(s string) ([]byte, error) {
	if b, err := hex.DecodeString(s); err == nil && len(b) == 32 {
		return b, nil
	}
	for _, enc := range []*base64.Encoding{base64.StdEncoding, base64.RawStdEncoding, base64.URLEncoding, base64.RawURLEncoding} {
		if b, err := enc.DecodeString(s); err == nil && len(b) == 32 {
			return b, nil
		}
	}
	return nil, fmt.Errorf("must be 32 bytes encoded as hex or base64")
}
