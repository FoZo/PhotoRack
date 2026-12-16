package geo

import (
	"math"
	"math/rand"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func writeDataset(t *testing.T, withAlt bool) string {
	dir := t.TempDir()
	cities := "" +
		"727011\tSofia\tSofia\tSofiya,Sofia\t42.69751\t23.32415\tP\tPPLC\tBG\t\t42\t\t\t\t1000000\t\t550\tEurope/Sofia\t2020-01-01\n" +
		"728193\tPlovdiv\tPlovdiv\t\t42.15\t24.75\tP\tPPLA\tBG\t\t56\t\t\t\t300000\t\t160\tEurope/Sofia\t2020-01-01\n" +
		"264371\tAthens\tAthens\t\t37.98376\t23.72784\tP\tPPLC\tGR\t\tESYE31\t\t\t\t600000\t\t50\tEurope/Athens\t2020-01-01\n" +
		"2988507\tParis\tParis\t\t48.85341\t2.3488\tP\tPPLC\tFR\t\t11\t\t\t\t2000000\t\t40\tEurope/Paris\t2020-01-01\n"
	os.WriteFile(filepath.Join(dir, FileCities), []byte(cities), 0o644)
	os.WriteFile(filepath.Join(dir, FileAdmin1), []byte("BG.42\tSofia-Capital\tSofia-Capital\t727011\nBG.56\tPlovdiv\tPlovdiv\t728193\nGR.ESYE31\tAttica\tAttica\t6697800\nFR.11\tIle-de-France\tIle-de-France\t3012874\n"), 0o644)
	os.WriteFile(filepath.Join(dir, FileCountries), []byte("# comment\nBG\tBGR\t100\tBU\tBulgaria\tSofia\t110910\t7000000\tEU\t.bg\tBGN\tLev\t359\t####\t^(\\d{4})$\tbg\t732800\tTR,RO\t\nGR\tGRC\t300\tGR\tGreece\tAthens\t131990\t11000000\tEU\t.gr\tEUR\tEuro\t30\t#####\t\tel\t390903\tAL\t\nFR\tFRA\t250\tFR\tFrance\tParis\t547030\t67000000\tEU\t.fr\tEUR\tEuro\t33\t#####\t\tfr\t3017382\tAD\t\n"), 0o644)
	if withAlt {
		alt := "1\t727011\tbg\tСофия\t1\t\t\t\t\t\n2\t727011\ten\tSofia\t1\t\t\t\t\t\n3\t732800\tbg\tБългария\t1\t\t\t\t\t\n4\t999\tbg\tIgnored\t1\t\t\t\t\t\n5\t727011\tbg\tColloq\t1\t\t1\t\t\t\n"
		os.WriteFile(filepath.Join(dir, FileAltNames), []byte(alt), 0o644)
	}
	return dir
}

func TestLoadAndLookup(t *testing.T) {
	ix, err := Load(writeDataset(t, true))
	if err != nil {
		t.Fatal(err)
	}
	if ix.Len() != 4 {
		t.Fatalf("cities=%d", ix.Len())
	}
	p, ok := ix.Lookup(42.70, 23.32)
	if !ok || p.City != "Sofia" || p.CountryCode != "BG" || p.Region != "Sofia-Capital" || p.Country != "Bulgaria" {
		t.Fatalf("sofia: %+v %v", p, ok)
	}
	if p.CityBG != "София" || p.CountryBG != "България" {
		t.Fatalf("bg names: %+v", p)
	}
	// 40 km from Sofia: still Sofia; 120 km west of Plovdiv inside the country radius: country only.
	if p, _ := ix.Lookup(42.69, 23.9); p.City != "Sofia" && p.City != "Plovdiv" {
		t.Fatalf("nearest: %+v", p)
	}
	p, ok = ix.Lookup(37.9, 22.0) // west of Athens, ~140 km
	if !ok || p.CountryCode != "GR" || p.City != "" {
		t.Fatalf("country only: %+v %v", p, ok)
	}
	if _, ok := ix.Lookup(0, -30); ok {
		t.Fatal("ocean must not resolve")
	}
	if _, ok := ix.Lookup(91, 0); ok {
		t.Fatal("invalid lat must not resolve")
	}
}

func TestLoadWithoutAlt(t *testing.T) {
	ix, err := Load(writeDataset(t, false))
	if err != nil {
		t.Fatal(err)
	}
	p, _ := ix.Lookup(42.70, 23.32)
	if p.City != "Sofia" || p.CityBG != "" {
		t.Fatalf("%+v", p)
	}
}

func TestKDTreeMatchesBruteForce(t *testing.T) {
	r := rand.New(rand.NewSource(1))
	ix := &Index{countries: []country{{code: "XX", name: "X"}}}
	for i := 0; i < 3000; i++ {
		lat, lon := r.Float64()*180-90, r.Float64()*360-180
		ix.nodes = append(ix.nodes, city{pt: toXYZ(lat, lon), lat: float32(lat), lon: float32(lon), name: "c", admin1: -1})
	}
	pts := append([]city(nil), ix.nodes...)
	build(ix.nodes, 0, len(ix.nodes), 0)
	for q := 0; q < 500; q++ {
		lat, lon := r.Float64()*180-90, r.Float64()*360-180
		qp := toXYZ(lat, lon)
		bi, bd := -1, math.Inf(1)
		for i := range pts {
			if d := dist2(qp, pts[i].pt); d < bd {
				bi, bd = i, d
			}
		}
		i, d := ix.nearest(qp)
		if math.Abs(d-bd) > 1e-12 {
			t.Fatalf("query %d: kd %v (%d) brute %v (%d)", q, d, i, bd, bi)
		}
	}
}

func TestBGNamesPreferred(t *testing.T) {
	in := "1\t10\tbg\tstale\t0\t\t\t\n2\t10\tbg\tpreferred\t1\t\t\t\n3\t11\tbg\tother\t0\t\t\t\n4\t10\tru\tx\t1\t\t\t\n"
	m, err := bgNames(strings.NewReader(in), map[string]bool{"10": true})
	if err != nil || len(m) != 1 || m["10"] != "preferred" {
		t.Fatalf("%v %v", m, err)
	}
}

func TestAggregate(t *testing.T) {
	bg := Place{Country: "Bulgaria", CountryCode: "BG", Region: "Sofia-Capital", City: "Sofia", CountryBG: "B", CityBG: "S"}
	pl := Place{Country: "Bulgaria", CountryCode: "BG", Region: "Plovdiv", City: "Plovdiv", CountryBG: "B", CityBG: "P"}
	gr := Place{Country: "Greece", CountryCode: "GR", Region: "Attica", City: "Athens"}
	only := Place{Country: "Bulgaria", CountryCode: "BG"}
	rows := []PlaceRow{
		{Place: bg, MediaID: 1, ThumbFP: "a", TakenAt: 10, Lat: 42, Lon: 23},
		{Place: bg, MediaID: 2, ThumbFP: "b", TakenAt: 30, Lat: 44, Lon: 25},
		{Place: pl, MediaID: 3, ThumbFP: "c", TakenAt: 20, Lat: 42, Lon: 24},
		{Place: only, MediaID: 4, ThumbFP: "d", TakenAt: 5, Lat: 43, Lon: 25},
		{Place: gr, MediaID: 5, ThumbFP: "e", TakenAt: 1, Lat: 38, Lon: 23},
		{MediaID: 6},
	}
	out := Aggregate(rows, "en")
	if len(out) != 2 || out[0].CountryCode != "BG" || out[0].Count != 4 || out[1].Count != 1 {
		t.Fatalf("%+v", out)
	}
	b := out[0]
	if b.CoverID != 2 || len(b.Cities) != 2 || b.Cities[0].City != "Sofia" || b.Cities[0].Count != 2 || b.Cities[0].CoverID != 2 {
		t.Fatalf("%+v", b)
	}
	if math.Abs(b.Cities[0].Lat-43) > 1e-9 || math.Abs(b.Cities[0].Lon-24) > 1e-9 {
		t.Fatalf("centroid %+v", b.Cities[0])
	}
	if got := Aggregate(rows, "bg"); got[0].Country != "B" || got[0].Cities[0].City != "S" || got[1].Country != "Greece" {
		t.Fatalf("bg: %+v", got)
	}
}

func TestFindDirAndVersion(t *testing.T) {
	state := t.TempDir()
	bundled := writeDataset(t, false)
	if FindDir(state, bundled) != bundled {
		t.Fatal("bundled expected")
	}
	if FindDir(state, "") != "" {
		t.Fatal("none expected")
	}
	v1 := DatasetVersion(bundled)
	os.WriteFile(filepath.Join(bundled, FileAltNames), []byte("x"), 0o644)
	if DatasetVersion(bundled) == v1 {
		t.Fatal("version must change")
	}
}

// The cover is the newest item whose thumbnail works; one without is used only when no other exists.
func TestAggregateCoverSkipsFailedThumbnails(t *testing.T) {
	es := Place{Country: "Spain", CountryCode: "ES", City: "Madrid"}
	hr := Place{Country: "Croatia", CountryCode: "HR", City: "Split"}
	rows := []PlaceRow{
		{Place: es, MediaID: 1, ThumbFP: "a", TakenAt: 10},
		{Place: es, MediaID: 2, ThumbFP: "b", TakenAt: 30, NoThumb: true},
		{Place: es, MediaID: 3, ThumbFP: "c", TakenAt: 20},
		{Place: hr, MediaID: 4, ThumbFP: "d", TakenAt: 5, NoThumb: true},
		{Place: hr, MediaID: 5, ThumbFP: "e", TakenAt: 9, NoThumb: true},
	}
	out := Aggregate(rows, "en")
	if len(out) != 2 || out[0].CountryCode != "ES" || out[0].CoverID != 3 || out[0].Cities[0].CoverID != 3 {
		t.Fatalf("spain: %+v", out)
	}
	if out[1].CoverID != 5 {
		t.Fatalf("croatia: %+v", out[1])
	}
}
