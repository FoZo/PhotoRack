package scanner

import (
	"context"
	"fmt"
	"io"
	"log/slog"
	"os"
	"path/filepath"
	"testing"
	"time"

	"photorack/internal/db"
	"photorack/internal/vfs"
)

type fakeGuard struct {
	blocked bool
	allow   bool
	asked   [2]int
}

func (g *fakeGuard) Refresh(context.Context) bool { return !g.blocked }
func (g *fakeGuard) Blocked() bool                { return g.blocked }
func (g *fakeGuard) AllowRemovals(r, t int) bool  { g.asked = [2]int{r, t}; return g.allow }

func TestScanSafeModeAndMassGuard(t *testing.T) {
	data, state := t.TempDir(), t.TempDir()
	os.MkdirAll(filepath.Join(data, "shared", "a"), 0o755)
	d, err := db.Open(filepath.Join(state, "t.db"))
	if err != nil {
		t.Fatal(err)
	}
	defer d.Close()
	res, _ := vfs.NewResolver(data)
	sc := New(d, res, slog.New(slog.NewTextHandler(io.Discard, nil)))
	old := time.Now().Add(-time.Hour)
	for i := 0; i < 12; i++ {
		p := filepath.Join(data, "shared", "a", fmt.Sprintf("p%02d.jpg", i))
		os.WriteFile(p, []byte(fmt.Sprintf("content-%d", i)), 0o644)
		os.Chtimes(p, old, old)
	}
	ctx := context.Background()
	count := func() int {
		var n int
		d.R.QueryRow(`SELECT count(*) FROM media`).Scan(&n)
		return n
	}
	g := &fakeGuard{allow: true}
	sc.Guard = g
	if err := sc.FullScan(ctx); err != nil || count() != 12 {
		t.Fatalf("initial scan: %v, %d rows", err, count())
	}
	// The library disappears (unmounted).
	// Safe mode: nothing is scanned or removed, also not by directory syncs.
	g.blocked = true
	sc.FullScan(ctx)
	a, bak := filepath.Join(data, "shared", "a"), filepath.Join(data, "shared", "a.bak")
	os.Rename(a, bak)
	sc.SyncDir(ctx, "shared/a", true)
	os.Rename(bak, a)
	if count() != 12 {
		t.Fatalf("safe mode removed rows: %d", count())
	}
	g.blocked = false
	for i := 0; i < 9; i++ {
		os.Remove(filepath.Join(data, "shared", "a", fmt.Sprintf("p%02d.jpg", i)))
	}

	// Mass guard refuses: rows stay, favorites are untouched.
	g.allow = false
	sc.FullScan(ctx)
	if count() != 12 || g.asked != [2]int{9, 12} {
		t.Fatalf("guard: rows %d asked %v", count(), g.asked)
	}
	// Confirmed: applied.
	g.allow = true
	sc.FullScan(ctx)
	if count() != 3 {
		t.Fatalf("confirmed scan left %d rows", count())
	}
}
