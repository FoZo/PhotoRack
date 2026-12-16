package geo

import (
	"sort"
)

// PlaceRow is one geotagged media item with its stored place, input of Aggregate.
type PlaceRow struct {
	Place
	MediaID  int64
	ThumbFP  string
	TakenAt  int64
	Lat, Lon float64
	// NoThumb: its thumbnail could not be made; it is the cover only when nothing else has one.
	NoThumb bool
}

// CityGroup is one city inside a country.
type CityGroup struct {
	City, Region string
	Count        int
	CoverID      int64
	CoverFP      string
	Lat, Lon     float64
}

// CountryGroup is one country with its cities.
type CountryGroup struct {
	CountryCode, Country string
	Count                int
	CoverID              int64
	CoverFP              string
	Lat, Lon             float64
	Cities               []CityGroup
}

type acc struct {
	count        int
	coverID      int64
	coverFP      string
	coverTaken   int64
	coverBad     bool
	sumLat       float64
	sumLon       float64
	region, name string
}

func (a *acc) add(r PlaceRow) {
	newer := r.TakenAt > a.coverTaken || (r.TakenAt == a.coverTaken && r.MediaID > a.coverID)
	if a.count == 0 || (a.coverBad && !r.NoThumb) || (a.coverBad == r.NoThumb && newer) {
		a.coverID, a.coverFP, a.coverTaken, a.coverBad = r.MediaID, r.ThumbFP, r.TakenAt, r.NoThumb
	}
	a.count++
	a.sumLat += r.Lat
	a.sumLon += r.Lon
}

func pick(lang, en, bg string) string {
	if lang == "bg" && bg != "" {
		return bg
	}
	return en
}

// Aggregate groups rows into countries -> cities sorted by count (desc, then name), with
// the newest item as cover and the mean coordinate as centroid. Names follow lang ("bg" uses
// Bulgarian names where known, anything else English).
func Aggregate(rows []PlaceRow, lang string) []CountryGroup {
	type ckey struct{ cc, city string }
	countries := map[string]*acc{}
	cities := map[ckey]*acc{}
	for _, r := range rows {
		if r.CountryCode == "" {
			continue
		}
		c := countries[r.CountryCode]
		if c == nil {
			c = &acc{name: pick(lang, r.Country, r.CountryBG)}
			countries[r.CountryCode] = c
		}
		c.add(r)
		if r.City == "" {
			continue
		}
		k := ckey{r.CountryCode, r.City}
		ci := cities[k]
		if ci == nil {
			ci = &acc{name: pick(lang, r.City, r.CityBG), region: pick(lang, r.Region, r.RegionBG)}
			cities[k] = ci
		}
		ci.add(r)
	}
	out := make([]CountryGroup, 0, len(countries))
	byCC := map[string]int{}
	for cc, c := range countries {
		byCC[cc] = len(out)
		out = append(out, CountryGroup{CountryCode: cc, Country: c.name, Count: c.count, CoverID: c.coverID, CoverFP: c.coverFP,
			Lat: c.sumLat / float64(c.count), Lon: c.sumLon / float64(c.count), Cities: []CityGroup{}})
	}
	for k, ci := range cities {
		g := &out[byCC[k.cc]]
		g.Cities = append(g.Cities, CityGroup{City: ci.name, Region: ci.region, Count: ci.count, CoverID: ci.coverID, CoverFP: ci.coverFP,
			Lat: ci.sumLat / float64(ci.count), Lon: ci.sumLon / float64(ci.count)})
	}
	sort.Slice(out, func(i, j int) bool {
		if out[i].Count != out[j].Count {
			return out[i].Count > out[j].Count
		}
		return out[i].Country < out[j].Country
	})
	for i := range out {
		cs := out[i].Cities
		sort.Slice(cs, func(a, b int) bool {
			if cs[a].Count != cs[b].Count {
				return cs[a].Count > cs[b].Count
			}
			return cs[a].City < cs[b].City
		})
	}
	return out
}
