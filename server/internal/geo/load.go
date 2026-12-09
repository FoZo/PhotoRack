package geo

import (
	"bufio"
	"crypto/sha1"
	"encoding/hex"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"strconv"
	"strings"
)

// Dataset file names inside a geonames directory.
const (
	FileCities    = "cities1000.txt"
	FileAdmin1    = "admin1CodesASCII.txt"
	FileCountries = "countryInfo.txt"
	FileAltNames  = "alternateNamesV2.txt" // optional; only Bulgarian rows are used
)

func hasRequired(dir string) bool {
	for _, f := range []string{FileCities, FileAdmin1, FileCountries} {
		if st, err := os.Stat(filepath.Join(dir, f)); err != nil || !st.Mode().IsRegular() {
			return false
		}
	}
	return true
}

// FindDir returns the first directory containing the required dataset files:
// stateDir/geonames, then the bundled directory (shipped in the Docker image).
func FindDir(stateDir, bundled string) string {
	for _, d := range []string{filepath.Join(stateDir, "geonames"), bundled} {
		if d != "" && hasRequired(d) {
			return d
		}
	}
	return ""
}

// DatasetVersion identifies the dataset in dir by names, sizes and modification times.
func DatasetVersion(dir string) string {
	h := sha1.New()
	for _, f := range []string{FileCities, FileAdmin1, FileCountries, FileAltNames} {
		if st, err := os.Stat(filepath.Join(dir, f)); err == nil {
			fmt.Fprintf(h, "%s|%d|%d\n", f, st.Size(), st.ModTime().Unix())
		}
	}
	return hex.EncodeToString(h.Sum(nil))[:12]
}

func eachLine(path string, fn func(f []string) bool) error {
	fh, err := os.Open(path)
	if err != nil {
		return err
	}
	defer fh.Close()
	return eachLineReader(fh, fn)
}

func eachLineReader(r io.Reader, fn func(f []string) bool) error {
	br := bufio.NewReaderSize(r, 256<<10)
	for {
		line, err := br.ReadString('\n')
		if line = strings.TrimRight(line, "\r\n"); line != "" && !strings.HasPrefix(line, "#") {
			if !fn(strings.Split(line, "\t")) {
				return nil
			}
		}
		if err != nil {
			if err == io.EOF {
				return nil
			}
			return err
		}
	}
}

func field(f []string, i int) string {
	if i < len(f) {
		return f[i]
	}
	return ""
}

// WantedIDs returns the geoname ids whose Bulgarian names are worth keeping: cities,
// admin1 divisions and countries of the dataset in dir.
func WantedIDs(dir string) (map[string]bool, error) {
	ids := map[string]bool{}
	if err := eachLine(filepath.Join(dir, FileCities), func(f []string) bool { ids[f[0]] = true; return true }); err != nil {
		return nil, err
	}
	if err := eachLine(filepath.Join(dir, FileAdmin1), func(f []string) bool {
		if id := field(f, 3); id != "" {
			ids[id] = true
		}
		return true
	}); err != nil {
		return nil, err
	}
	if err := eachLine(filepath.Join(dir, FileCountries), func(f []string) bool {
		if id := field(f, 16); id != "" {
			ids[id] = true
		}
		return true
	}); err != nil {
		return nil, err
	}
	return ids, nil
}

// bgNames streams the alternate names file keeping the best Bulgarian name per wanted id.
func bgNames(r io.Reader, wanted map[string]bool) (map[string]string, error) {
	type cand struct {
		name string
		pref bool
	}
	best := map[string]cand{}
	err := eachLineReader(r, func(f []string) bool {
		if len(f) < 4 || f[2] != "bg" || !wanted[f[1]] {
			return true
		}
		if field(f, 6) == "1" || field(f, 7) == "1" { // colloquial or historic
			return true
		}
		name := strings.TrimSpace(f[3])
		if name == "" {
			return true
		}
		pref := field(f, 4) == "1"
		if c, ok := best[f[1]]; !ok || (pref && !c.pref) {
			best[f[1]] = cand{name, pref}
		}
		return true
	})
	out := make(map[string]string, len(best))
	for k, v := range best {
		out[k] = v.name
	}
	return out, err
}

// Load builds an Index from the dataset files in dir.
func Load(dir string) (*Index, error) {
	ix := &Index{version: DatasetVersion(dir)}
	wanted, err := WantedIDs(dir)
	if err != nil {
		return nil, err
	}
	var bg map[string]string
	if fh, err := os.Open(filepath.Join(dir, FileAltNames)); err == nil {
		bg, err = bgNames(fh, wanted)
		fh.Close()
		if err != nil {
			return nil, fmt.Errorf("%s: %w", FileAltNames, err)
		}
	}
	// countries
	ccIdx := map[string]uint16{}
	if err := eachLine(filepath.Join(dir, FileCountries), func(f []string) bool {
		if len(f) < 5 || len(f[0]) != 2 || len(ix.countries) >= 65000 {
			return true
		}
		ccIdx[f[0]] = uint16(len(ix.countries))
		ix.countries = append(ix.countries, country{code: f[0], name: f[4], nameBG: bg[field(f, 16)]})
		return true
	}); err != nil {
		return nil, err
	}
	// admin1
	regIdx := map[string]int32{}
	if err := eachLine(filepath.Join(dir, FileAdmin1), func(f []string) bool {
		if len(f) < 3 {
			return true
		}
		name := f[2]
		if name == "" {
			name = f[1]
		}
		regIdx[f[0]] = int32(len(ix.regions))
		ix.regions = append(ix.regions, region{name: name, nameBG: bg[field(f, 3)]})
		return true
	}); err != nil {
		return nil, err
	}
	// cities
	if err := eachLine(filepath.Join(dir, FileCities), func(f []string) bool {
		if len(f) < 11 {
			return true
		}
		lat, e1 := strconv.ParseFloat(f[4], 64)
		lon, e2 := strconv.ParseFloat(f[5], 64)
		ci, ok := ccIdx[f[8]]
		if e1 != nil || e2 != nil || !ok {
			return true
		}
		name := f[2]
		if name == "" {
			name = f[1]
		}
		a1 := int32(-1)
		if r, ok := regIdx[f[8]+"."+f[10]]; ok {
			a1 = r
		}
		ix.nodes = append(ix.nodes, city{pt: toXYZ(lat, lon), lat: float32(lat), lon: float32(lon), name: name, nameBG: bg[f[0]], cc: ci, admin1: a1})
		return true
	}); err != nil {
		return nil, err
	}
	if len(ix.nodes) == 0 {
		return nil, fmt.Errorf("%s contains no cities", FileCities)
	}
	build(ix.nodes, 0, len(ix.nodes), 0)
	return ix, nil
}
