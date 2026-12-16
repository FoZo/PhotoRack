package api

import (
	"bytes"
	"context"
	"fmt"
	"image/jpeg"
	"os"
	"path/filepath"
	"testing"

	"photorack/internal/develop"
)

// fakeRaw stands in for LibRaw: a small grey image, half as big for previews.
func fakeRaw(ctx context.Context, src string, o develop.Decode) (*develop.Image, error) {
	w, h := 64, 48
	if o.Half {
		w, h = 32, 24
	}
	img := &develop.Image{W: w, H: h, Pix: make([]float32, w*h*3)}
	for i := range img.Pix {
		img.Pix[i] = float32(i%(w*3)) / float32(w*3)
	}
	return img, nil
}

func TestRawDevelop(t *testing.T) {
	e := newEnv(t)
	e.srv.Develop = develop.NewEngine(fakeRaw)
	alice, bob := e.login("alice"), e.login("bob")
	alice.mustJSON("POST", "/fs/mkdir", map[string]any{"path": "/personal/Raws"}, 201)
	_, out := alice.upload("/personal/Raws", "DSC_1.nef", append([]byte("II*\x00"), make([]byte, 200)...), nil)
	id := int64(out["media"].(map[string]any)["id"].(float64))
	_, out = alice.upload("/personal/Raws", "photo.jpg", jpegBytes(), nil)
	jpgID := int64(out["media"].(map[string]any)["id"].(float64))
	base := fmt.Sprintf("/media/%d/develop", id)

	if info := alice.mustJSON("GET", "/meta/info", nil, 200); info["features"].(map[string]any)["rawEditor"] != true {
		t.Fatalf("rawEditor feature not reported: %v", info["features"])
	}
	got := alice.mustJSON("GET", base, nil, 200)
	if got["name"] != "DSC_1.nef" || got["saved"] != false || got["output"] != nil || got["settings"].(map[string]any)["exposure"].(float64) != 0 ||
		fmt.Sprint(got["settings"].(map[string]any)["curves"]) != "map[b:[] g:[] r:[] rgb:[]]" {
		t.Fatalf("fresh develop state: %v", got)
	}
	// Preview: a JPEG of the preview size.
	code, b := alice.do("POST", base+"/preview", map[string]any{"settings": map[string]any{"exposure": 1, "shadows": 40}}, nil)
	if code != 200 {
		t.Fatalf("preview %d %s", code, b)
	}
	if cfg, err := jpeg.DecodeConfig(bytes.NewReader(b)); err != nil || cfg.Width != 32 {
		t.Fatalf("preview image %+v %v", cfg, err)
	}
	if code, _ := alice.do("POST", base+"/preview", map[string]any{"settings": map[string]any{"exposure": 9}}, nil); code != 400 {
		t.Errorf("bad settings: %d", code)
	}
	if code, _ := alice.do("POST", fmt.Sprintf("/media/%d/develop/preview", jpgID), map[string]any{"settings": map[string]any{}}, nil); code != 400 {
		t.Errorf("JPEG accepted for RAW development: %d", code)
	}
	if code, _ := bob.do("POST", base+"/preview", map[string]any{"settings": map[string]any{}}, nil); code != 404 {
		t.Errorf("bob previewed alice's RAW: %d", code)
	}

	// Save: a full-size JPEG next to the RAW; the settings are remembered.
	saved := alice.mustJSON("POST", base, map[string]any{"settings": map[string]any{"temperature": 20, "sharpen": 30}}, 200)
	m := saved["media"].(map[string]any)
	if m["name"] != "DSC_1_edited.jpg" || saved["replaced"] != false {
		t.Fatalf("saved %v", saved)
	}
	outAbs := filepath.Join(e.root, "users/alice/Raws/DSC_1_edited.jpg")
	f, err := os.Open(outAbs)
	if err != nil {
		t.Fatal(err)
	}
	cfg, err := jpeg.DecodeConfig(f)
	f.Close()
	if err != nil || cfg.Width != 64 || cfg.Height != 48 {
		t.Fatalf("saved image %+v %v", cfg, err)
	}
	got = alice.mustJSON("GET", base, nil, 200)
	if got["saved"] != true || got["settings"].(map[string]any)["temperature"].(float64) != 20 || got["output"].(map[string]any)["id"] != m["id"] {
		t.Fatalf("remembered state: %v", got)
	}
	// Saving again replaces that JPEG (same file, same item) instead of adding another.
	again := alice.mustJSON("POST", base, map[string]any{"settings": map[string]any{"temperature": -20}}, 200)
	if again["replaced"] != true || again["media"].(map[string]any)["id"] != m["id"] {
		t.Fatalf("second save %v", again)
	}
	if _, err := os.Stat(filepath.Join(e.root, "users/alice/Raws/DSC_1_edited_1.jpg")); err == nil {
		t.Fatal("a second copy was made")
	}
	// Once that JPEG is deleted, the next save makes a new one.
	alice.mustJSON("POST", "/fs/delete", map[string]any{"paths": []string{"/personal/Raws/DSC_1_edited.jpg"}}, 200)
	third := alice.mustJSON("POST", base, map[string]any{"settings": map[string]any{}}, 200)
	if third["replaced"] != false || third["media"].(map[string]any)["name"] != "DSC_1_edited.jpg" {
		t.Fatalf("save after delete %v", third)
	}

	// Without a decoder the feature is off and the endpoints say so.
	e.srv.Develop = develop.NewEngine(nil)
	if code, _ := alice.do("GET", base, nil, nil); code != 501 {
		t.Errorf("no decoder: %d", code)
	}
}
