package api

import (
	"net/http"
	"strings"

	"photorack/internal/geo"
)

// Places (offline reverse geocoding) endpoints and helpers.

type placeJSON struct {
	Country     string  `json:"country"`
	CountryCode string  `json:"countryCode"`
	Region      *string `json:"region"`
	City        *string `json:"city"`
}

func strPtr(s string) *string {
	if s == "" {
		return nil
	}
	return &s
}

func pickName(lang, en, bg string) string {
	if lang == "bg" && bg != "" {
		return bg
	}
	return en
}

// placeOf returns the place of a media item for the caller's language, nil when unknown.
func (s *Server) placeOf(r *http.Request, mediaID int64) *placeJSON {
	if s.Geo == nil {
		return nil
	}
	p, ok := s.Geo.PlaceFor(r.Context(), mediaID)
	if !ok {
		return nil
	}
	lang := getReq(r).User.Settings.Language
	return &placeJSON{Country: pickName(lang, p.Country, p.CountryBG), CountryCode: p.CountryCode,
		Region: strPtr(pickName(lang, p.Region, p.RegionBG)), City: strPtr(pickName(lang, p.City, p.CityBG))}
}

// placeSearchCond matches media whose place names contain the (already lower-cased) term.
func placeSearchCond(term string) (string, []any) {
	return `m.id IN (SELECT media_id FROM media_place WHERE search LIKE ? ESCAPE '\')`, []any{"%" + likeEscape(term) + "%"}
}

// placeParamCond builds the countryCode/city search filters; ok=false when none are given.
func placeParamCond(countryCode, city string) (string, []any, error) {
	countryCode, city = strings.TrimSpace(countryCode), strings.TrimSpace(city)
	if countryCode == "" && city == "" {
		return "", nil, nil
	}
	conds := []string{}
	var args []any
	if countryCode != "" {
		if len(countryCode) != 2 {
			return "", nil, errBad("countryCode must be a 2-letter ISO code")
		}
		conds = append(conds, "country_code=?")
		args = append(args, strings.ToUpper(countryCode))
	}
	if city != "" {
		if len(city) > 100 {
			return "", nil, errBad("city too long")
		}
		conds = append(conds, "(city=? OR city_bg=?)")
		args = append(args, city, city)
	}
	return "m.id IN (SELECT media_id FROM media_place WHERE " + strings.Join(conds, " AND ") + ")", args, nil
}

type cityJSON struct {
	City              string  `json:"city"`
	Region            string  `json:"region"`
	Count             int     `json:"count"`
	CoverID           int64   `json:"coverId"`
	CoverThumbVersion string  `json:"coverThumbVersion"`
	Lat               float64 `json:"lat"`
	Lon               float64 `json:"lon"`
}

type countryJSON struct {
	CountryCode       string     `json:"countryCode"`
	Country           string     `json:"country"`
	Count             int        `json:"count"`
	CoverID           int64      `json:"coverId"`
	CoverThumbVersion string     `json:"coverThumbVersion"`
	Lat               float64    `json:"lat"`
	Lon               float64    `json:"lon"`
	Cities            []cityJSON `json:"cities"`
}

// places groups the caller's geotagged media by country and city, using the same readable
// scope and visibility filter as timeline and map.
func (s *Server) places(w http.ResponseWriter, r *http.Request) error {
	a, err := s.access(r)
	if err != nil {
		return err
	}
	u := getReq(r).User
	which, err := scopeFor(r, a)
	if err != nil {
		return err
	}
	where, args := s.readableWhere(a, filterFor(u), which)
	rows, err := s.DB.R.QueryContext(r.Context(), `SELECT p.country_code, COALESCE(p.country,''), COALESCE(p.region,''), COALESCE(p.city,''),
		COALESCE(p.country_bg,''), COALESCE(p.region_bg,''), COALESCE(p.city_bg,''), m.id, m.fp, m.taken_at, m.lat, m.lon, m.thumb_state=2
		FROM media_place p JOIN media m ON m.id=p.media_id WHERE p.country_code IS NOT NULL AND m.lat IS NOT NULL AND m.lon IS NOT NULL AND (`+where+`)`, args...)
	if err != nil {
		return err
	}
	defer rows.Close()
	var list []geo.PlaceRow
	for rows.Next() {
		var pr geo.PlaceRow
		if err := rows.Scan(&pr.CountryCode, &pr.Country, &pr.Region, &pr.City, &pr.CountryBG, &pr.RegionBG, &pr.CityBG,
			&pr.MediaID, &pr.ThumbFP, &pr.TakenAt, &pr.Lat, &pr.Lon, &pr.NoThumb); err != nil {
			return err
		}
		list = append(list, pr)
	}
	if err := rows.Err(); err != nil {
		return err
	}
	out := []countryJSON{}
	for _, c := range geo.Aggregate(list, u.Settings.Language) {
		cj := countryJSON{CountryCode: c.CountryCode, Country: c.Country, Count: c.Count, CoverID: c.CoverID,
			CoverThumbVersion: thumbVersion(c.CoverFP), Lat: c.Lat, Lon: c.Lon, Cities: []cityJSON{}}
		for _, ci := range c.Cities {
			cj.Cities = append(cj.Cities, cityJSON{City: ci.City, Region: ci.Region, Count: ci.Count, CoverID: ci.CoverID,
				CoverThumbVersion: thumbVersion(ci.CoverFP), Lat: ci.Lat, Lon: ci.Lon})
		}
		out = append(out, cj)
	}
	writeJSON(w, 200, map[string]any{"countries": out})
	return nil
}
