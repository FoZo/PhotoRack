// Package library contains the read-side queries over the media index,
// including the per-user visibility filter and access scopes.
package library

import (
	"context"
	"database/sql"
	"regexp"
	"strings"

	"photorack/internal/db"
	"photorack/internal/vfs"
)

// Lib provides queries over the media table.
type Lib struct{ DB *db.DB }

// Item is a media row plus per-user computed fields.
type Item struct {
	ID          int64
	Path        string
	Dir         string
	Name        string
	Stem        string
	Ext         string
	Category    string
	Size        int64
	MtimeNs     int64
	FP          string
	SHA1        *string
	Width       *int
	Height      *int
	DurationMs  *int64
	TakenAt     int64
	Make        *string
	Model       *string
	Lens        *string
	ISO         *int
	Exposure    *string
	FNumber     *float64
	Focal       *float64
	Lat         *float64
	Lon         *float64
	VCodec      *string
	ACodec      *string
	Orientation *int
	MetaState   int
	ThumbState  int
	Favorite    bool
	RawID       *int64
}

// Filter is the per-user visibility filter.
type Filter struct {
	UserID  int64
	Exts    []string // nil means all supported
	HideRaw bool
	// HideRawPartner hides the JPEG (HEIC, ...) of a RAW+JPEG pair instead: the RAW is shown.
	HideRawPartner bool
	// RawFallback also shows the RAW files of a folder in which nothing else is visible, so that
	// a folder of RAWs does not look empty when their types are hidden. It is for views of a
	// folder or a hand-made collection, not for library-wide ones (timeline, search, map).
	// An explicitly empty Exts still hides everything.
	RawFallback bool
}

const itemCols = `m.id,m.path,m.dir,m.name,m.stem,m.ext,m.category,m.size,m.mtime_ns,m.fp,m.sha1,m.width,m.height,m.duration_ms,m.taken_at,
m.make,m.model,m.lens,m.iso,m.exposure,m.fnumber,m.focal,m.lat,m.lon,m.vcodec,m.acodec,m.orientation,m.meta_state,m.thumb_state`

func (f Filter) extList() (string, []any) {
	args := make([]any, len(f.Exts))
	for i, e := range f.Exts {
		args[i] = e
	}
	return db.Placeholders(len(f.Exts)), args
}

// Clause returns the SQL condition for table alias m and its args.
func (f Filter) Clause() (string, []any) {
	var conds []string
	var args []any
	if f.Exts != nil {
		if len(f.Exts) == 0 {
			conds = append(conds, "0")
		} else {
			ph, a := f.extList()
			conds = append(conds, "m.ext IN ("+ph+")")
			args = append(args, a...)
		}
	}
	if f.HideRaw {
		sub := "SELECT 1 FROM media s WHERE s.dir=m.dir AND s.stem=m.stem AND s.category='image'"
		if f.Exts != nil && len(f.Exts) > 0 {
			ph, a := f.extList()
			// The unary plus keeps SQLite on the (dir, stem) index: going through (dir, ext) would
			// read the whole folder for every RAW file.
			sub += " AND +s.ext IN (" + ph + ")"
			args = append(args, a...)
		}
		conds = append(conds, "NOT (m.category='raw' AND EXISTS ("+sub+"))")
	}
	if f.HideRawPartner {
		sub := "SELECT 1 FROM media s WHERE s.dir=m.dir AND s.stem=m.stem AND s.category='raw'"
		if f.Exts != nil && len(f.Exts) > 0 {
			ph, a := f.extList()
			sub += " AND +s.ext IN (" + ph + ")" // a hidden RAW type does not hide its JPEG
			args = append(args, a...)
		}
		conds = append(conds, "NOT (m.category='image' AND EXISTS ("+sub+"))")
	}
	if len(conds) == 0 {
		return "1", nil
	}
	clause := strings.Join(conds, " AND ")
	if f.RawFallback && len(f.Exts) > 0 {
		ph, a := f.extList()
		clause = "((" + clause + ") OR (m.category='raw' AND NOT EXISTS (SELECT 1 FROM media v WHERE v.dir=m.dir AND v.ext IN (" + ph + "))))"
		args = append(args, a...)
	}
	return clause, args
}

// rangeCond returns the condition for "path is below prefix".
func rangeCond(col, prefix string) (string, []any) {
	return "(" + col + " >= ? AND " + col + " < ?)", []any{prefix + "/", prefix + "0"}
}

// ScopeClause converts a scope into a SQL condition on m.path. Every prefix is a
// range on the unique path index; shared trees additionally subtract their
// nested denied subtrees.
func ScopeClause(s vfs.Scope) (string, []any) {
	if s.All {
		return "1", nil
	}
	var parts []string
	var args []any
	for _, p := range s.Prefixes {
		c, a := rangeCond("m.path", p)
		parts = append(parts, c)
		args = append(args, a...)
	}
	for _, t := range s.Trees {
		c, a := rangeCond("m.path", t.Prefix)
		for _, e := range t.Excludes {
			ec, ea := rangeCond("m.path", e)
			c += " AND NOT " + ec
			a = append(a, ea...)
		}
		parts = append(parts, "("+c+")")
		args = append(args, a...)
	}
	if len(parts) == 0 {
		return "0", nil
	}
	return "(" + strings.Join(parts, " OR ") + ")", args
}

// Query describes a media listing.
type Query struct {
	Scope *vfs.Scope
	// OrWhere, when set, widens the scope: rows match if they are in Scope OR OrWhere.
	OrWhere string
	OrArgs  []any
	Dir     string // exact directory (real path); empty = unused
	Where   string // extra condition (uses alias m)
	Args    []any
	Order   string // full ORDER BY body, e.g. "m.taken_at DESC, m.id DESC"
	Limit   int
	Offset  int
	// NoFilter skips the visibility filter except supported-only (public links).
	NoFilter bool
	// Collapse shows identical files (same SHA-1) once: a file is left out when another visible
	// file of the result with the same content has a lower id. Used by the timeline, search,
	// memories and the map, where a copy kept in two folders would otherwise appear twice.
	Collapse bool
}

func (l *Lib) build(f Filter, q Query) (string, []any) {
	conds := []string{}
	var args []any
	var argsOf [][]any // the args of every condition, in order
	add := func(c string, a []any) {
		conds = append(conds, c)
		args = append(args, a...)
		argsOf = append(argsOf, a)
	}
	if q.Scope != nil {
		c, a := ScopeClause(*q.Scope)
		if q.OrWhere != "" {
			c = "(" + c + " OR (" + q.OrWhere + "))"
			a = append(a, q.OrArgs...)
		}
		add(c, a)
	}
	if q.Dir != "" {
		add("m.dir = ?", []any{q.Dir})
	}
	if q.Where != "" {
		add("("+q.Where+")", q.Args)
	}
	if !q.NoFilter {
		c, a := f.Clause()
		add(c, a)
	}
	if q.Collapse {
		// The same conditions, for the other copy (alias d).
		var dc []string
		var da []any
		for i, c := range conds {
			dc = append(dc, aliasD(c))
			da = append(da, argsOf[i]...)
		}
		conds = append(conds, "NOT EXISTS (SELECT 1 FROM media d WHERE d.sha1 = m.sha1 AND d.id < m.id AND "+strings.Join(dc, " AND ")+")")
		args = append(args, da...)
	}
	if len(conds) == 0 {
		return "1", nil
	}
	return strings.Join(conds, " AND "), args
}

var colM = regexp.MustCompile(`\bm\.`)

// aliasD rewrites a condition on alias m to alias d.
func aliasD(c string) string { return colM.ReplaceAllString(c, "d.") }

// Where returns the SQL condition (alias m) and args that List and Count apply for q, so other
// packages can aggregate over exactly the same set of readable, visible media.
func (l *Lib) Where(f Filter, q Query) (string, []any) { return l.build(f, q) }

func scanItem(rows *sql.Rows, extra int) (Item, []any, error) {
	var it Item
	var fav int
	var rawID *int64
	err := rows.Scan(&it.ID, &it.Path, &it.Dir, &it.Name, &it.Stem, &it.Ext, &it.Category, &it.Size, &it.MtimeNs, &it.FP, &it.SHA1,
		&it.Width, &it.Height, &it.DurationMs, &it.TakenAt, &it.Make, &it.Model, &it.Lens, &it.ISO, &it.Exposure, &it.FNumber,
		&it.Focal, &it.Lat, &it.Lon, &it.VCodec, &it.ACodec, &it.Orientation, &it.MetaState, &it.ThumbState, &fav, &rawID)
	it.Favorite = fav != 0
	it.RawID = rawID
	return it, nil, err
}

func (l *Lib) selectSQL(f Filter) (string, []any) {
	rawExpr := "NULL"
	var args []any
	if f.HideRaw {
		rawExpr = "(SELECT r.id FROM media r WHERE r.dir=m.dir AND r.stem=m.stem AND r.category='raw' AND m.category='image' LIMIT 1)"
	}
	cols := itemCols + ", EXISTS(SELECT 1 FROM favorites fv WHERE fv.user_id=? AND fv.media_id=m.id), " + rawExpr
	args = append(args, f.UserID)
	return cols, args
}

// List returns the items matching q.
func (l *Lib) List(ctx context.Context, f Filter, q Query) ([]Item, error) {
	cols, cargs := l.selectSQL(f)
	where, wargs := l.build(f, q)
	order := q.Order
	if order == "" {
		order = "m.taken_at DESC, m.id DESC"
	}
	sqlq := "SELECT " + cols + " FROM media m WHERE " + where + " ORDER BY " + order
	args := append(cargs, wargs...)
	if q.Limit > 0 {
		sqlq += " LIMIT ? OFFSET ?"
		args = append(args, q.Limit, q.Offset)
	}
	rows, err := l.DB.R.QueryContext(ctx, sqlq, args...)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []Item{}
	for rows.Next() {
		it, _, err := scanItem(rows, 0)
		if err != nil {
			return nil, err
		}
		out = append(out, it)
	}
	return out, rows.Err()
}

// Count returns the number of items matching q (ignoring limit/offset).
func (l *Lib) Count(ctx context.Context, f Filter, q Query) (int, error) {
	where, args := l.build(f, q)
	var n int
	err := l.DB.R.QueryRowContext(ctx, "SELECT COUNT(*) FROM media m WHERE "+where, args...).Scan(&n)
	return n, err
}

// Get returns one item by id (no filter, no access check).
func (l *Lib) Get(ctx context.Context, f Filter, id int64) (*Item, error) {
	items, err := l.List(ctx, Filter{UserID: f.UserID, HideRaw: f.HideRaw}, Query{Where: "m.id = ?", Args: []any{id}, NoFilter: true, Limit: 1})
	if err != nil {
		return nil, err
	}
	if len(items) == 0 {
		return nil, sql.ErrNoRows
	}
	return &items[0], nil
}

// GetByPath returns one item by real path.
func (l *Lib) GetByPath(ctx context.Context, f Filter, rel string) (*Item, error) {
	items, err := l.List(ctx, Filter{UserID: f.UserID, HideRaw: f.HideRaw}, Query{Where: "m.path = ?", Args: []any{rel}, NoFilter: true, Limit: 1})
	if err != nil {
		return nil, err
	}
	if len(items) == 0 {
		return nil, sql.ErrNoRows
	}
	return &items[0], nil
}

// Bucket is a timeline month bucket.
type Bucket struct {
	Month string `json:"month"`
	Count int    `json:"count"`
}

// Buckets returns per-month counts newest first.
func (l *Lib) Buckets(ctx context.Context, f Filter, q Query) ([]Bucket, error) {
	where, args := l.build(f, q)
	rows, err := l.DB.R.QueryContext(ctx, "SELECT strftime('%Y-%m', m.taken_at, 'unixepoch') AS mo, COUNT(*) FROM media m WHERE "+where+" GROUP BY mo ORDER BY mo DESC", args...)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []Bucket{}
	for rows.Next() {
		var b Bucket
		if err := rows.Scan(&b.Month, &b.Count); err != nil {
			return nil, err
		}
		out = append(out, b)
	}
	return out, rows.Err()
}

// FolderInfo holds counts and cover for a real directory.
type FolderInfo struct {
	ItemCount   int
	CoverID     int64
	CoverFP     string
	HasCover    bool
	CoverCustom bool // the cover was chosen by hand (folder_covers) and is visible to the caller
	CoverThumb  string
}

// FolderInfo returns the visible item count (direct children) and the cover.
//
// The cover is the item chosen by hand for the folder when it is still inside the folder's tree
// and visible; otherwise the first item directly in the folder by name, and only when there is
// none, the first item in its subfolders by path.
//
// A non-nil scope restricts both the count and the cover to rows inside it (shared
// folders with nested denied subtrees, traverse-only folders).
func (l *Lib) FolderInfo(ctx context.Context, f Filter, dir string, scope *vfs.Scope) (FolderInfo, error) {
	var fi FolderInfo
	clause, cargs := f.Clause()
	sc, sargs := "1", []any(nil)
	if scope != nil {
		sc, sargs = ScopeClause(*scope)
	}
	with := func(first ...any) []any {
		out := append([]any{}, first...)
		out = append(out, cargs...)
		return append(out, sargs...)
	}
	err := l.DB.R.QueryRowContext(ctx, "SELECT COUNT(*) FROM media m WHERE m.dir=? AND "+clause+" AND "+sc, with(dir)...).Scan(&fi.ItemCount)
	if err != nil {
		return fi, err
	}
	pick := func(q string, args []any) (bool, error) {
		err := l.DB.R.QueryRowContext(ctx, q, args...).Scan(&fi.CoverID, &fi.CoverFP)
		if err == sql.ErrNoRows {
			return false, nil
		}
		return err == nil, err
	}
	ok, err := pick("SELECT m.id, m.fp FROM folder_covers c JOIN media m ON m.id = c.media_id WHERE c.path = ? AND m.path >= ? AND m.path < ? AND "+clause+" AND "+sc,
		with(dir, dir+"/", dir+"0"))
	if err != nil {
		return fi, err
	}
	if ok {
		fi.HasCover, fi.CoverCustom = true, true
		return fi, nil
	}
	if ok, err = pick("SELECT m.id, m.fp FROM media m WHERE m.dir = ? AND "+clause+" AND "+sc+" ORDER BY m.path LIMIT 1", with(dir)); err != nil || ok {
		fi.HasCover = ok
		return fi, err
	}
	ok, err = pick("SELECT m.id, m.fp FROM media m WHERE m.path >= ? AND m.path < ? AND "+clause+" AND "+sc+" ORDER BY m.path LIMIT 1", with(dir+"/", dir+"0"))
	fi.HasCover = ok
	return fi, err
}

// SetFavorite adds or removes a favorite.
func (l *Lib) SetFavorite(ctx context.Context, userID, mediaID int64, on bool) error {
	if on {
		_, err := l.DB.W.ExecContext(ctx, `INSERT OR IGNORE INTO favorites(user_id,media_id,created_at) VALUES(?,?,strftime('%s','now'))`, userID, mediaID)
		return err
	}
	_, err := l.DB.W.ExecContext(ctx, `DELETE FROM favorites WHERE user_id=? AND media_id=?`, userID, mediaID)
	return err
}

// UsedBytes returns the total size of media under a real prefix.
func (l *Lib) UsedBytes(ctx context.Context, prefix string) (int64, error) {
	var n sql.NullInt64
	err := l.DB.R.QueryRowContext(ctx, `SELECT SUM(size) FROM media WHERE path >= ? AND path < ?`, prefix+"/", prefix+"0").Scan(&n)
	return n.Int64, err
}

// ExistsSHA1 returns an item with the sha1 under the prefix.
func (l *Lib) ExistsSHA1(ctx context.Context, f Filter, prefix, sha1 string) (*Item, error) {
	items, err := l.List(ctx, f, Query{Where: "m.sha1 = ? AND m.path >= ? AND m.path < ?", Args: []any{sha1, prefix + "/", prefix + "0"}, NoFilter: true, Limit: 1})
	if err != nil {
		return nil, err
	}
	if len(items) == 0 {
		return nil, nil
	}
	return &items[0], nil
}

// ExistingSHA1s returns which of the given sha1 values exist under prefix.
func (l *Lib) ExistingSHA1s(ctx context.Context, prefix string, sums []string) ([]string, error) {
	out := []string{}
	for i := 0; i < len(sums); i += 400 {
		end := min(i+400, len(sums))
		chunk := sums[i:end]
		args := []any{prefix + "/", prefix + "0"}
		for _, s := range chunk {
			args = append(args, s)
		}
		rows, err := l.DB.R.QueryContext(ctx, `SELECT DISTINCT sha1 FROM media WHERE path >= ? AND path < ? AND sha1 IN (`+db.Placeholders(len(chunk))+`)`, args...)
		if err != nil {
			return nil, err
		}
		for rows.Next() {
			var s string
			if err := rows.Scan(&s); err != nil {
				rows.Close()
				return nil, err
			}
			out = append(out, s)
		}
		rows.Close()
	}
	return out, nil
}
