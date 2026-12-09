package geo

import (
	"context"
	"database/sql"
	"log/slog"
	"strings"
	"sync/atomic"
	"time"

	"photorack/internal/db"
)

// Service owns the loaded index, stores places per media item and back-fills old rows.
type Service struct {
	DB         *db.DB
	StateDir   string
	BundledDir string
	Log        *slog.Logger

	idx atomic.Pointer[Index]
}

// Index returns the current index (nil when no dataset is available).
func (s *Service) Index() *Index { return s.idx.Load() }

// Ready reports whether a dataset is loaded.
func (s *Service) Ready() bool { return s.idx.Load() != nil }

// Reload (re)loads the dataset when it appeared or changed. It returns true when a new
// index was installed.
func (s *Service) Reload() bool {
	dir := FindDir(s.StateDir, s.BundledDir)
	if dir == "" {
		return false
	}
	if cur := s.idx.Load(); cur != nil && cur.version == DatasetVersion(dir) {
		return false
	}
	ix, err := Load(dir)
	if err != nil {
		s.Log.Warn("geodata load failed", "dir", dir, "err", err)
		return false
	}
	s.idx.Store(ix)
	s.Log.Info("geodata loaded", "dir", dir, "cities", ix.Len(), "version", ix.version)
	return true
}

// Apply stores (or clears) the place of one media item inside tx. Without a loaded dataset
// nothing is written; the back-fill picks the row up once the dataset appears.
func (s *Service) Apply(ctx context.Context, tx *sql.Tx, mediaID int64, lat, lon *float64) error {
	ix := s.idx.Load()
	if lat == nil || lon == nil {
		_, err := tx.ExecContext(ctx, `DELETE FROM media_place WHERE media_id=?`, mediaID)
		return err
	}
	if ix == nil {
		return nil
	}
	return storePlace(ctx, tx, ix, mediaID, *lat, *lon)
}

func nullable(s string) any {
	if s == "" {
		return nil
	}
	return s
}

func storePlace(ctx context.Context, tx *sql.Tx, ix *Index, id int64, lat, lon float64) error {
	p, ok := ix.Lookup(lat, lon)
	if !ok {
		_, err := tx.ExecContext(ctx, `INSERT OR REPLACE INTO media_place(media_id,ver) VALUES(?,?)`, id, ix.version)
		return err
	}
	search := strings.ToLower(strings.Join([]string{p.City, p.CityBG, p.Region, p.RegionBG, p.Country, p.CountryBG}, " "))
	_, err := tx.ExecContext(ctx, `INSERT OR REPLACE INTO media_place(media_id,ver,country_code,country,region,city,country_bg,region_bg,city_bg,search) VALUES(?,?,?,?,?,?,?,?,?,?)`,
		id, ix.version, p.CountryCode, p.Country, nullable(p.Region), nullable(p.City), nullable(p.CountryBG), nullable(p.RegionBG), nullable(p.CityBG), search)
	return err
}

// BackfillBatch resolves up to n media rows whose place is missing or from another dataset
// version. It returns the number processed.
func (s *Service) BackfillBatch(ctx context.Context, n int) (int, error) {
	ix := s.idx.Load()
	if ix == nil {
		return 0, nil
	}
	rows, err := s.DB.R.QueryContext(ctx, `SELECT m.id, m.lat, m.lon FROM media m LEFT JOIN media_place p ON p.media_id=m.id
		WHERE m.lat IS NOT NULL AND m.lon IS NOT NULL AND (p.media_id IS NULL OR p.ver<>?) LIMIT ?`, ix.version, n)
	if err != nil {
		return 0, err
	}
	type row struct {
		id       int64
		lat, lon float64
	}
	var list []row
	for rows.Next() {
		var r row
		if err := rows.Scan(&r.id, &r.lat, &r.lon); err != nil {
			rows.Close()
			return 0, err
		}
		list = append(list, r)
	}
	rows.Close()
	if len(list) == 0 {
		return 0, nil
	}
	err = s.DB.Tx(ctx, func(tx *sql.Tx) error {
		for _, r := range list {
			if err := storePlace(ctx, tx, ix, r.id, r.lat, r.lon); err != nil {
				return err
			}
		}
		return nil
	})
	return len(list), err
}

// Run loads the dataset, back-fills existing rows and watches for dataset changes
// (for example after `photorack geodata update`) until ctx is cancelled.
func (s *Service) Run(ctx context.Context) {
	s.Reload()
	t := time.NewTicker(2 * time.Minute)
	defer t.Stop()
	for {
		for {
			n, err := s.BackfillBatch(ctx, 1000)
			if err != nil {
				s.Log.Warn("places back-fill failed", "err", err)
				break
			}
			if n == 0 || ctx.Err() != nil {
				break
			}
			select {
			case <-ctx.Done():
				return
			case <-time.After(20 * time.Millisecond):
			}
		}
		select {
		case <-ctx.Done():
			return
		case <-t.C:
			s.Reload()
		}
	}
}

// PlaceFor returns the stored place of a media item (ok=false when it has none).
func (s *Service) PlaceFor(ctx context.Context, mediaID int64) (Place, bool) {
	var p Place
	var cc, c, r, ci, cbg, rbg, cibg sql.NullString
	err := s.DB.R.QueryRowContext(ctx, `SELECT country_code,country,region,city,country_bg,region_bg,city_bg FROM media_place WHERE media_id=?`, mediaID).
		Scan(&cc, &c, &r, &ci, &cbg, &rbg, &cibg)
	if err != nil || !cc.Valid {
		return p, false
	}
	return Place{Country: c.String, CountryCode: cc.String, Region: r.String, City: ci.String, CountryBG: cbg.String, RegionBG: rbg.String, CityBG: cibg.String}, true
}
