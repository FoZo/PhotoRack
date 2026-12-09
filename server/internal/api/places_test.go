package api

import (
	"context"
	"fmt"
	"io"
	"log/slog"
	"os"
	"path/filepath"
	"testing"

	"photorack/internal/geo"
)

func writeGeodata(t *testing.T, dir string) {
	t.Helper()
	os.MkdirAll(dir, 0o755)
	cities := "727011\tSofia\tSofia\t\t42.69751\t23.32415\tP\tPPLC\tBG\t\t42\t\t\t\t1000000\t\t550\tEurope/Sofia\t2020-01-01\n" +
		"728193\tPlovdiv\tPlovdiv\t\t42.15\t24.75\tP\tPPLA\tBG\t\t56\t\t\t\t300000\t\t160\tEurope/Sofia\t2020-01-01\n" +
		"264371\tAthens\tAthens\t\t37.98376\t23.72784\tP\tPPLC\tGR\t\tESYE31\t\t\t\t600000\t\t50\tEurope/Athens\t2020-01-01\n"
	files := map[string]string{
		geo.FileCities:    cities,
		geo.FileAdmin1:    "BG.42\tSofia-Capital\tSofia-Capital\t727011\nBG.56\tPlovdiv\tPlovdiv\t728193\nGR.ESYE31\tAttica\tAttica\t6697800\n",
		geo.FileCountries: "BG\tBGR\t100\tBU\tBulgaria\tSofia\t110910\t7000000\tEU\t.bg\tBGN\tLev\t359\t####\t\tbg\t732800\tTR\t\nGR\tGRC\t300\tGR\tGreece\tAthens\t131990\t11000000\tEU\t.gr\tEUR\tEuro\t30\t#####\t\tel\t390903\tAL\t\n",
		geo.FileAltNames:  "1\t727011\tbg\tСофия\t1\t\t\t\n2\t732800\tbg\tБългария\t1\t\t\t\n",
	}
	for n, c := range files {
		if err := os.WriteFile(filepath.Join(dir, n), []byte(c), 0o644); err != nil {
			t.Fatal(err)
		}
	}
}

func fptr(f float64) *float64 { return &f }

func TestPlaces(t *testing.T) {
	e := newEnv(t)
	gs := &geo.Service{DB: e.srv.DB, StateDir: e.srv.Cfg.StateDir, Log: slog.New(slog.NewTextHandler(io.Discard, nil))}
	writeGeodata(t, filepath.Join(e.srv.Cfg.StateDir, "geonames"))
	if !gs.Reload() {
		t.Fatal("dataset not loaded")
	}
	e.srv.Geo = gs
	alice, bob := e.login("alice"), e.login("bob")
	for _, c := range []*client{alice, bob} {
		c.do("PUT", "/me/settings", map[string]any{"language": "en"}, nil)
	}

	// Before the dataset existed these rows had no place; the back-fill resolves them.
	sofia1 := e.insertMedia("users/alice/s1.jpg", fptr(42.70), fptr(23.32))
	e.insertMedia("users/alice/s2.jpg", fptr(42.69), fptr(23.33))
	e.insertMedia("users/alice/p1.jpg", fptr(42.15), fptr(24.75))
	e.insertMedia("users/alice/a1.jpg", fptr(37.98), fptr(23.73))
	e.insertMedia("users/alice/sea.jpg", fptr(0), fptr(-30))
	e.insertMedia("users/alice/nogps.jpg", nil, nil)
	e.insertMedia("users/bob/b1.jpg", fptr(37.97), fptr(23.72))
	e.insertMedia("shared/Family/f1.jpg", fptr(42.7), fptr(23.3))
	for {
		n, err := gs.BackfillBatch(context.Background(), 2)
		if err != nil {
			t.Fatal(err)
		}
		if n == 0 {
			break
		}
	}

	countries := func(c *client, q string) []any {
		code, b := c.do("GET", "/places"+q, nil, nil)
		if code != 200 {
			t.Fatalf("places: %d %s", code, b)
		}
		return jsonOf(t, b)["countries"].([]any)
	}
	ac := countries(alice, "")
	// alice (admin): BG 3 media personal + 1 shared = 4, GR 1; sea and no-gps are absent.
	if len(ac) != 2 {
		t.Fatalf("alice countries: %v", ac)
	}
	bg := ac[0].(map[string]any)
	if bg["countryCode"] != "BG" || bg["count"] != float64(4) || bg["country"] != "Bulgaria" {
		t.Fatalf("bg: %v", bg)
	}
	cities := bg["cities"].([]any)
	if len(cities) != 2 || cities[0].(map[string]any)["city"] != "Sofia" || cities[0].(map[string]any)["count"] != float64(3) || cities[0].(map[string]any)["region"] != "Sofia-Capital" {
		t.Fatalf("cities: %v", cities)
	}
	if bg["coverId"] == nil || bg["lat"] == nil || cities[0].(map[string]any)["coverThumbVersion"] == "" {
		t.Fatalf("missing cover/centroid: %v", bg)
	}
	// scope=personal excludes the shared item.
	if p := countries(alice, "?scope=personal"); p[0].(map[string]any)["count"] != float64(3) {
		t.Fatalf("personal scope: %v", p)
	}
	// Bob sees only his own item: Greece, never Alice's Bulgaria.
	bc := countries(bob, "")
	if len(bc) != 1 || bc[0].(map[string]any)["countryCode"] != "GR" || bc[0].(map[string]any)["count"] != float64(1) {
		t.Fatalf("bob countries: %v", bc)
	}
	// The visibility filter applies like in timeline/map: hide jpg for alice.
	if code, b := alice.do("PUT", "/me/settings", map[string]any{"visibleExtensions": []string{"png"}}, nil); code != 200 {
		t.Fatalf("settings %d %s", code, b)
	}
	if got := countries(alice, ""); len(got) != 0 {
		t.Fatalf("hidden extensions must hide places: %v", got)
	}
	alice.do("PUT", "/me/settings", map[string]any{"visibleExtensions": nil, "language": "bg"}, nil)
	if got := countries(alice, ""); got[0].(map[string]any)["country"] != "България" {
		t.Fatalf("bulgarian names: %v", got)
	}
	alice.do("PUT", "/me/settings", map[string]any{"language": "en"}, nil)

	// Search by free text (English and Bulgarian), countryCode and city.
	total := func(c *client, q string) float64 {
		code, b := c.do("GET", "/search?"+q, nil, nil)
		if code != 200 {
			t.Fatalf("search %s: %d %s", q, code, b)
		}
		return jsonOf(t, b)["total"].(float64)
	}
	for q, want := range map[string]float64{
		"q=sofia": 3, "q=Bulgaria": 4, "q=%D1%81%D0%BE%D1%84%D0%B8%D1%8F": 3, "q=athens": 1, "countryCode=gr": 1, "countryCode=BG": 4,
		"countryCode=BG&city=Plovdiv": 1, "city=Sofia": 3, "q=nowhere": 0,
	} {
		if got := total(alice, q); got != want {
			t.Fatalf("search %s: got %v want %v", q, got, want)
		}
	}
	if got := total(bob, "q=bulgaria"); got != 0 {
		t.Fatalf("bob must not find alice's places: %v", got)
	}
	if code, _ := alice.do("GET", "/search?countryCode=BGR", nil, nil); code != 400 {
		t.Fatalf("bad countryCode: %d", code)
	}

	// MediaDetail place.
	_, b := alice.do("GET", fmt.Sprintf("/media/%d", sofia1), nil, nil)
	pl := jsonOf(t, b)["place"].(map[string]any)
	if pl["city"] != "Sofia" || pl["countryCode"] != "BG" || pl["country"] != "Bulgaria" || pl["region"] != "Sofia-Capital" {
		t.Fatalf("place: %v", pl)
	}
	// Info exposes the attribution and the feature flag.
	_, b = alice.do("GET", "/meta/info", nil, nil)
	info := jsonOf(t, b)
	if info["geodataAttribution"] == "" || info["features"].(map[string]any)["places"] != true {
		t.Fatalf("info: %v", info)
	}
}
