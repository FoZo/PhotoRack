package geo

import (
	"context"
	"database/sql"
	"io"
	"log/slog"
	"os"
	"path/filepath"
	"testing"

	"photorack/internal/db"
)

func TestApplyAndBackfillVersioning(t *testing.T) {
	d, err := db.Open(filepath.Join(t.TempDir(), "t.db"))
	if err != nil {
		t.Fatal(err)
	}
	defer d.Close()
	state := t.TempDir()
	s := &Service{DB: d, StateDir: state, Log: slog.New(slog.NewTextHandler(io.Discard, nil))}
	ctx := context.Background()
	mk := func(name string, lat, lon any) int64 {
		r, err := d.W.Exec(`INSERT INTO media(path,dir,name,stem,ext,category,size,mtime_ns,fp,taken_at,lat,lon,created_at) VALUES(?,?,?,?,?,?,1,1,?,1,?,?,1)`,
			"users/a/"+name, "users/a", name, name, "jpg", "image", name, lat, lon)
		if err != nil {
			t.Fatal(err)
		}
		id, _ := r.LastInsertId()
		return id
	}
	id1 := mk("1.jpg", 42.7, 23.3)
	// Without a dataset nothing is stored and the back-fill is a no-op.
	lat, lon := 42.7, 23.3
	if err := d.Tx(ctx, func(tx *sql.Tx) error { return s.Apply(ctx, tx, id1, &lat, &lon) }); err != nil {
		t.Fatal(err)
	}
	var n int
	d.R.QueryRow(`SELECT COUNT(*) FROM media_place`).Scan(&n)
	if n != 0 {
		t.Fatal("no dataset: nothing may be stored")
	}
	// Dataset appears: back-fill resolves the row.
	dir := writeDataset(t, false)
	s.BundledDir = dir
	if !s.Reload() {
		t.Fatal("reload")
	}
	if got, err := s.BackfillBatch(ctx, 10); err != nil || got != 1 {
		t.Fatalf("backfill %d %v", got, err)
	}
	if p, ok := s.PlaceFor(ctx, id1); !ok || p.City != "Sofia" {
		t.Fatalf("%+v %v", p, ok)
	}
	if got, _ := s.BackfillBatch(ctx, 10); got != 0 {
		t.Fatal("nothing left to back-fill")
	}
	// Dataset changes (new alternate names file): rows are refreshed with the new version.
	os.WriteFile(filepath.Join(dir, FileAltNames), []byte("1\t727011\tbg\t\u0421\u043e\u0444\u0438\u044f\t1\t\t\t\n"), 0o644)
	if !s.Reload() {
		t.Fatal("reload after change")
	}
	if got, _ := s.BackfillBatch(ctx, 10); got != 1 {
		t.Fatal("changed dataset must trigger back-fill")
	}
	if p, _ := s.PlaceFor(ctx, id1); p.CityBG == "" {
		t.Fatalf("bg name expected after refresh: %+v", p)
	}
	// Apply at metadata time stores a new place and clears it when GPS disappears.
	id2 := mk("2.jpg", nil, nil)
	lat, lon = 37.98, 23.73
	d.Tx(ctx, func(tx *sql.Tx) error { return s.Apply(ctx, tx, id2, &lat, &lon) })
	if p, ok := s.PlaceFor(ctx, id2); !ok || p.City != "Athens" {
		t.Fatalf("%+v", p)
	}
	d.Tx(ctx, func(tx *sql.Tx) error { return s.Apply(ctx, tx, id2, nil, nil) })
	if _, ok := s.PlaceFor(ctx, id2); ok {
		t.Fatal("place must be cleared without GPS")
	}
}
