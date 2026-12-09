// Package geo implements offline reverse geocoding on the GeoNames cities1000 dataset:
// an in-memory k-d tree over the cities, per-media place storage and the /places aggregation.
package geo

import (
	"math"
	"sort"
)

const (
	// CityRadiusKm is the maximum distance to the nearest city for a full match.
	CityRadiusKm = 50.0
	// CountryRadiusKm is the maximum distance to the nearest city for a country-only match.
	CountryRadiusKm = 250.0

	earthRadiusKm = 6371.0088
)

// Attribution is the text the UI must show wherever place names are displayed.
const Attribution = "Place names: GeoNames (https://www.geonames.org), licensed under CC BY 4.0"

// Place is the reverse geocoding result. City and Region are empty for country-only matches.
// The *BG fields are Bulgarian names, empty when the optional alternate names file is absent.
type Place struct {
	Country     string
	CountryCode string
	Region      string
	City        string
	CountryBG   string
	RegionBG    string
	CityBG      string
}

type city struct {
	pt     [3]float32
	lat    float32
	lon    float32
	name   string
	nameBG string
	cc     uint16 // index into Index.countries
	admin1 int32  // index into Index.regions, -1 none
}

type country struct {
	code, name, nameBG string
}

type region struct {
	name, nameBG string
}

// Index is an immutable k-d tree over cities. It is safe for concurrent use.
type Index struct {
	nodes     []city // implicit balanced tree: node i has median of its range
	countries []country
	regions   []region
	version   string
}

// Len returns the number of cities.
func (ix *Index) Len() int { return len(ix.nodes) }

// Version identifies the dataset files this index was built from.
func (ix *Index) Version() string { return ix.version }

func toXYZ(lat, lon float64) [3]float32 {
	la, lo := lat*math.Pi/180, lon*math.Pi/180
	return [3]float32{float32(math.Cos(la) * math.Cos(lo)), float32(math.Cos(la) * math.Sin(lo)), float32(math.Sin(la))}
}

// build arranges nodes[lo:hi] as a balanced k-d tree (median split, cycling axes).
func build(nodes []city, lo, hi, axis int) {
	if hi-lo <= 1 {
		return
	}
	seg := nodes[lo:hi]
	sort.Slice(seg, func(i, j int) bool { return seg[i].pt[axis] < seg[j].pt[axis] })
	mid := (lo + hi) / 2
	build(nodes, lo, mid, (axis+1)%3)
	build(nodes, mid+1, hi, (axis+1)%3)
}

func dist2(a, b [3]float32) float64 {
	var s float64
	for i := 0; i < 3; i++ {
		d := float64(a[i] - b[i])
		s += d * d
	}
	return s
}

func (ix *Index) nearest(q [3]float32) (best int, bestD float64) {
	best, bestD = -1, math.Inf(1)
	var rec func(lo, hi, axis int)
	rec = func(lo, hi, axis int) {
		if lo >= hi {
			return
		}
		mid := (lo + hi) / 2
		n := &ix.nodes[mid]
		if d := dist2(q, n.pt); d < bestD {
			best, bestD = mid, d
		}
		diff := float64(q[axis] - n.pt[axis])
		na := (axis + 1) % 3
		if diff < 0 {
			rec(lo, mid, na)
			if diff*diff < bestD {
				rec(mid+1, hi, na)
			}
		} else {
			rec(mid+1, hi, na)
			if diff*diff < bestD {
				rec(lo, mid, na)
			}
		}
	}
	rec(0, len(ix.nodes), 0)
	return
}

// HaversineKm returns the great-circle distance in kilometres.
func HaversineKm(lat1, lon1, lat2, lon2 float64) float64 {
	p1, p2 := lat1*math.Pi/180, lat2*math.Pi/180
	dp, dl := p2-p1, (lon2-lon1)*math.Pi/180
	a := math.Sin(dp/2)*math.Sin(dp/2) + math.Cos(p1)*math.Cos(p2)*math.Sin(dl/2)*math.Sin(dl/2)
	return 2 * earthRadiusKm * math.Asin(math.Min(1, math.Sqrt(a)))
}

// Lookup returns the place for a coordinate: the nearest city within CityRadiusKm, else the
// country of the nearest city within CountryRadiusKm, else ok=false.
func (ix *Index) Lookup(lat, lon float64) (Place, bool) {
	if ix == nil || len(ix.nodes) == 0 || math.IsNaN(lat) || math.IsNaN(lon) || lat < -90 || lat > 90 || lon < -180 || lon > 180 {
		return Place{}, false
	}
	i, _ := ix.nearest(toXYZ(lat, lon))
	if i < 0 {
		return Place{}, false
	}
	c := &ix.nodes[i]
	km := HaversineKm(lat, lon, float64(c.lat), float64(c.lon))
	if km > CountryRadiusKm {
		return Place{}, false
	}
	co := ix.countries[c.cc]
	p := Place{Country: co.name, CountryCode: co.code, CountryBG: co.nameBG}
	if km <= CityRadiusKm {
		p.City, p.CityBG = c.name, c.nameBG
		if c.admin1 >= 0 {
			r := ix.regions[c.admin1]
			p.Region, p.RegionBG = r.name, r.nameBG
		}
	}
	return p, true
}
