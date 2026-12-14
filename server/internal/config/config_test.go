package config

import (
	"bytes"
	"log/slog"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func TestLegacyEnvFallback(t *testing.T) {
	t.Setenv("PHOTORACK_DATA_DIR", "")
	t.Setenv("PF_DATA_DIR", "/old/data")
	t.Setenv("PHOTORACK_STATE_DIR", "/new/state")
	t.Setenv("PF_STATE_DIR", "/old/state") // the new name wins
	if got := Getenv("PHOTORACK_DATA_DIR"); got != "/old/data" {
		t.Fatalf("fallback: %q", got)
	}
	if got := Getenv("PHOTORACK_STATE_DIR"); got != "/new/state" {
		t.Fatalf("new name must win: %q", got)
	}
	var buf bytes.Buffer
	names := WarnLegacyEnv(slog.New(slog.NewTextHandler(&buf, nil)))
	if len(names) < 2 || !strings.Contains(buf.String(), "PF_DATA_DIR") || !strings.Contains(buf.String(), "PF_STATE_DIR") {
		t.Fatalf("warning: %v %q", names, buf.String())
	}
	if strings.Count(buf.String(), "level=WARN") != 1 {
		t.Fatalf("expected one warning: %q", buf.String())
	}
}

func TestLoadAcceptsLegacyNames(t *testing.T) {
	t.Setenv("PF_BASE_URL", "http://127.0.0.1:9999")
	t.Setenv("PHOTORACK_BASE_URL", "")
	t.Setenv("PF_LISTEN", ":9999")
	c, err := Load()
	if err != nil {
		t.Fatal(err)
	}
	if c.BaseURL != "http://127.0.0.1:9999" || c.Listen != ":9999" {
		t.Fatalf("%+v", c)
	}
}

func TestBuildInfo(t *testing.T) {
	ov, oc, ob := Version, Commit, BuildDate
	defer func() { Version, Commit, BuildDate = ov, oc, ob }()
	Version, Commit, BuildDate = "1.3.0", "abc1234", "2026-01-01T00:00:00Z"
	v, c, b := BuildInfo()
	if v != "1.3.0" || c != "abc1234" || b != "2026-01-01T00:00:00Z" {
		t.Fatalf("%q %q %q", v, c, b)
	}
	Version = "dev"
	if v, _, _ := BuildInfo(); v != "dev" {
		t.Fatal("unversioned build must report dev")
	}
	if APIMajor != 1 {
		t.Fatal("api major")
	}
}

func TestHWAccelSetting(t *testing.T) {
	t.Setenv("PHOTORACK_BASE_URL", "http://127.0.0.1:9999")
	for in, want := range map[string]string{"": "", "off": "", "VAAPI": "vaapi"} {
		t.Setenv("PHOTORACK_HWACCEL", in)
		c, err := Load()
		if err != nil || c.HWAccel != want || c.HWAccelDevice != "/dev/dri/renderD128" {
			t.Fatalf("%q: %v %+v", in, err, c)
		}
	}
	t.Setenv("PHOTORACK_HWACCEL", "nvenc")
	if _, err := Load(); err == nil {
		t.Fatal("unsupported value accepted")
	}
}

func TestBaseURLFromDomain(t *testing.T) {
	t.Setenv("PHOTORACK_DOMAIN", "photos.example.com")
	t.Setenv("PHOTORACK_BASE_URL", "")
	c, err := Load()
	if err != nil || c.BaseURL != "https://photos.example.com" || c.BaseOrigin != "https://photos.example.com" {
		t.Fatalf("%+v %v", c, err)
	}
	t.Setenv("PHOTORACK_BASE_URL", "https://other.example.com:8443/") // an explicit URL wins
	if c, err = Load(); err != nil || c.BaseURL != "https://other.example.com:8443" {
		t.Fatalf("%+v %v", c, err)
	}
}

func TestMLTokenFile(t *testing.T) {
	f := filepath.Join(t.TempDir(), "token")
	t.Setenv("PHOTORACK_ML_URL", "http://ml:8090")
	t.Setenv("PHOTORACK_ML_TOKEN", "")
	t.Setenv("PHOTORACK_ML_TOKEN_FILE", f)
	if _, err := Load(); err == nil {
		t.Fatal("a missing token file must be an error")
	}
	if err := os.WriteFile(f, []byte("0123456789abcdef-file\n"), 0o600); err != nil {
		t.Fatal(err)
	}
	if c, err := Load(); err != nil || c.MLToken != "0123456789abcdef-file" {
		t.Fatalf("%+v %v", c, err)
	}
	t.Setenv("PHOTORACK_ML_TOKEN", "0123456789abcdef-env") // the variable wins
	if c, err := Load(); err != nil || c.MLToken != "0123456789abcdef-env" {
		t.Fatalf("%+v %v", c, err)
	}
}
