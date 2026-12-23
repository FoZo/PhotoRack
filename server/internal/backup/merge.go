package backup

import (
	"context"
	"database/sql"
	"sort"
	"strings"

	"photorack/internal/db"
)

// table is rows of any table, copied between two databases of the same schema.
type table struct {
	cols []string
	rows [][]any
}

type querier interface {
	QueryContext(context.Context, string, ...any) (*sql.Rows, error)
}

func readTable(ctx context.Context, q querier, query string, args ...any) (*table, error) {
	rows, err := q.QueryContext(ctx, query, args...)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	t := &table{}
	if t.cols, err = rows.Columns(); err != nil {
		return nil, err
	}
	for rows.Next() {
		v := make([]any, len(t.cols))
		p := make([]any, len(v))
		for i := range v {
			p[i] = &v[i]
		}
		if err := rows.Scan(p...); err != nil {
			return nil, err
		}
		t.rows = append(t.rows, v)
	}
	return t, rows.Err()
}

func (t *table) each(fn func(row map[string]any) error) error {
	for _, r := range t.rows {
		m := make(map[string]any, len(r))
		for i, c := range t.cols {
			m[c] = r[i]
		}
		if err := fn(m); err != nil {
			return err
		}
	}
	return nil
}

// insert adds the rows that fix lets through (it may change them); existing ones stay.
func (t *table) insert(tx *sql.Tx, name string, fix func(row map[string]any) bool) error {
	return t.each(func(row map[string]any) error {
		if fix != nil && !fix(row) {
			return nil
		}
		_, err := insertRow(tx, name, row)
		return err
	})
}

// insertRow adds one row unless it breaks a unique rule; it returns the new id, 0 when ignored.
func insertRow(tx *sql.Tx, name string, row map[string]any) (int64, error) {
	cols := make([]string, 0, len(row))
	for c := range row {
		cols = append(cols, c)
	}
	sort.Strings(cols)
	args := make([]any, len(cols))
	for i, c := range cols {
		args[i] = row[c]
	}
	res, err := tx.Exec(`INSERT OR IGNORE INTO `+name+`(`+strings.Join(cols, ",")+`) VALUES(`+db.Placeholders(len(cols))+`)`, args...)
	if err != nil {
		return 0, err
	}
	if n, _ := res.RowsAffected(); n == 0 {
		return 0, nil
	}
	return res.LastInsertId()
}

func idsByName(ctx context.Context, q querier, query string) (map[string]int64, error) {
	rows, err := q.QueryContext(ctx, query)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := map[string]int64{}
	for rows.Next() {
		var id int64
		var n string
		if err := rows.Scan(&id, &n); err != nil {
			return nil, err
		}
		out[n] = id
	}
	return out, rows.Err()
}

// merger adds records of an old database to the present one. Ids differ between the two: users and
// groups are matched by name, media by path.
type merger struct {
	s   *Service
	old *db.DB
	r   *Run
	opt RestoreOptions

	users, groups map[int64]int64 // old id -> present id
	rules         *table          // of shared folders that are gone now
}

func (m *merger) load(ctx context.Context) error {
	pair := func(q string) (map[int64]int64, error) {
		was, err := idsByName(ctx, m.old.R, q)
		if err != nil {
			return nil, err
		}
		is, err := idsByName(ctx, m.s.DB.R, q)
		if err != nil {
			return nil, err
		}
		out := map[int64]int64{}
		for n, id := range was {
			if now := is[n]; now != 0 {
				out[id] = now
			}
		}
		return out, nil
	}
	var err error
	if m.users, err = pair(`SELECT id, username FROM users`); err != nil {
		return err
	}
	m.groups, err = pair(`SELECT id, name FROM user_groups`)
	return err
}

// user maps an id column of row; false when that user is gone.
func (m *merger) user(row map[string]any, col string) bool {
	id, ok := row[col].(int64)
	row[col] = m.users[id]
	return ok && m.users[id] != 0
}

// grantee maps the user or group a row is for.
func (m *merger) grantee(row map[string]any) bool {
	if row["grantee_user_id"] != nil {
		return m.user(row, "grantee_user_id")
	}
	id, _ := row["grantee_group_id"].(int64)
	row["grantee_group_id"] = m.groups[id]
	return m.groups[id] != 0
}

func (m *merger) subject(row map[string]any) bool {
	id, _ := row["subject_id"].(int64)
	to := m.users[id]
	if row["subject_type"] == "group" {
		to = m.groups[id]
	}
	row["subject_id"] = to
	delete(row, "id")
	return to != 0
}

// missingRules remembers the rules of shared folders that do not exist now: when the files bring such
// a folder back, its rules come back with it.
func (m *merger) missingRules(ctx context.Context) error {
	all, err := readTable(ctx, m.old.R, `SELECT * FROM shared_rules`)
	if err != nil {
		return err
	}
	m.rules = &table{cols: all.cols}
	for i := range all.rows {
		for j, c := range all.cols {
			if p, _ := all.rows[i][j].(string); c == "path" && !m.s.exists(p) {
				m.rules.rows = append(m.rules.rows, all.rows[i])
			}
		}
	}
	return nil
}

func (m *merger) addMissingRules() error {
	return m.s.DB.Tx(context.Background(), func(tx *sql.Tx) error {
		return m.rules.insert(tx, "shared_rules", func(row map[string]any) bool {
			p, _ := row["path"].(string)
			return m.s.exists(p) && m.subject(row)
		})
	})
}

func (m *merger) run(ctx context.Context) error {
	return m.s.DB.Tx(ctx, func(tx *sql.Tx) error {
		for _, f := range []struct {
			on bool
			fn func(context.Context, *sql.Tx) error
		}{{m.opt.Favorites, m.favorites}, {m.opt.Albums, m.albums}, {m.opt.People, m.people}, {m.opt.Shares, m.shares}} {
			if f.on {
				if err := f.fn(ctx, tx); err != nil {
					return err
				}
			}
		}
		return nil
	})
}

// media finds the present id of a path, 0 when it is not in the library.
func media(tx *sql.Tx, path any) int64 {
	var id int64
	tx.QueryRow(`SELECT id FROM media WHERE path=?`, path).Scan(&id)
	return id
}

func (m *merger) favorites(ctx context.Context, tx *sql.Tx) error {
	t, err := readTable(ctx, m.old.R, `SELECT f.*, m.path AS _path FROM favorites f JOIN media m ON m.id = f.media_id`)
	if err != nil {
		return err
	}
	err = t.each(func(row map[string]any) error {
		id := media(tx, row["_path"])
		delete(row, "_path")
		row["media_id"] = id
		if id == 0 || !m.user(row, "user_id") {
			return nil
		}
		n, err := insertRow(tx, "favorites", row)
		if n != 0 {
			m.r.Result["favorites"]++
		}
		return err
	})
	if err != nil {
		return err
	}
	if t, err = readTable(ctx, m.old.R, `SELECT * FROM folder_favorites`); err != nil {
		return err
	}
	return t.insert(tx, "folder_favorites", func(row map[string]any) bool {
		p, _ := row["path"].(string)
		return m.s.exists(p) && m.user(row, "user_id")
	})
}

// albums brings missing albums back and adds missing photos to those that still exist (same
// owner and name).
func (m *merger) albums(ctx context.Context, tx *sql.Tx) error {
	t, err := readTable(ctx, m.old.R, `SELECT a.*, m.path AS _cover FROM albums a LEFT JOIN media m ON m.id = a.cover_id ORDER BY a.id`)
	if err != nil {
		return err
	}
	return t.each(func(row map[string]any) error {
		was := row["id"]
		cover := row["_cover"]
		delete(row, "id")
		delete(row, "_cover")
		if !m.user(row, "owner_id") {
			return nil
		}
		var id int64
		created := false
		if err := tx.QueryRow(`SELECT id FROM albums WHERE owner_id=? AND name=? ORDER BY id LIMIT 1`, row["owner_id"], row["name"]).Scan(&id); err != nil {
			row["cover_id"] = nil
			if c := media(tx, cover); c != 0 {
				row["cover_id"] = c
			}
			if id, err = insertRow(tx, "albums", row); err != nil {
				return err
			}
			created = true
			m.r.Result["albums"]++
		}
		items, err := readTable(ctx, m.old.R, `SELECT i.*, m.path AS _path FROM album_items i JOIN media m ON m.id = i.media_id WHERE i.album_id=?`, was)
		if err != nil {
			return err
		}
		if err := items.each(func(it map[string]any) error {
			mid := media(tx, it["_path"])
			delete(it, "_path")
			it["album_id"], it["media_id"] = id, mid
			if mid == 0 {
				return nil
			}
			n, err := insertRow(tx, "album_items", it)
			if n != 0 {
				m.r.Result["albumItems"]++
			}
			return err
		}); err != nil {
			return err
		}
		folders, err := readTable(ctx, m.old.R, `SELECT * FROM album_folders WHERE album_id=?`, was)
		if err != nil {
			return err
		}
		if err := folders.insert(tx, "album_folders", func(f map[string]any) bool {
			delete(f, "id")
			f["album_id"] = id
			if !m.user(f, "added_by") {
				f["added_by"] = row["owner_id"]
			}
			return true
		}); err != nil {
			return err
		}
		if !m.opt.Shares {
			return nil
		}
		for _, name := range []string{"album_shares", "links"} {
			sh, err := readTable(ctx, m.old.R, `SELECT * FROM `+name+` WHERE album_id=?`, was)
			if err != nil {
				return err
			}
			if err := sh.each(func(x map[string]any) error {
				delete(x, "id")
				x["album_id"] = id
				if (name == "links" && !m.user(x, "owner_id")) || (name == "album_shares" && !m.grantee(x)) {
					return nil
				}
				n, err := insertRow(tx, name, x)
				if n != 0 && !created {
					m.r.Result["shares"]++
				}
				return err
			}); err != nil {
				return err
			}
		}
		return nil
	})
}

// shares adds folder shares, rules of the shared space and public links that are gone. Photos and
// folders they point at must exist.
func (m *merger) shares(ctx context.Context, tx *sql.Tx) error {
	for _, q := range []struct {
		name, where string
		fix         func(map[string]any) bool
	}{
		{"shares", "", func(r map[string]any) bool { return m.user(r, "owner_id") && m.grantee(r) }},
		{"shared_rules", "", m.subject},
		{"links", " WHERE path IS NOT NULL", func(r map[string]any) bool { return m.user(r, "owner_id") }},
	} {
		t, err := readTable(ctx, m.old.R, `SELECT * FROM `+q.name+q.where)
		if err != nil {
			return err
		}
		if err := t.each(func(row map[string]any) error {
			p, _ := row["path"].(string)
			if !m.s.exists(p) || !q.fix(row) {
				return nil
			}
			delete(row, "id")
			n, err := insertRow(tx, q.name, row)
			if n != 0 {
				m.r.Result["shares"]++
			}
			return err
		}); err != nil {
			return err
		}
	}
	return nil
}

// people gives names back. Groups of faces are rebuilt all the time, so a name goes to the person
// that now holds most of the faces the named person had then. A person named since keeps its name.
func (m *merger) people(ctx context.Context, tx *sql.Tx) error {
	t, err := readTable(ctx, m.old.R, `SELECT id, user_id, name, hidden FROM people WHERE name <> '' ORDER BY id`)
	if err != nil {
		return err
	}
	return t.each(func(p map[string]any) error {
		if !m.user(p, "user_id") {
			return nil
		}
		var n int
		if err := tx.QueryRow(`SELECT COUNT(*) FROM people WHERE user_id=? AND name=?`, p["user_id"], p["name"]).Scan(&n); err != nil || n > 0 {
			return err
		}
		faces, err := readTable(ctx, m.old.R, `SELECT m.path AS path, f.x AS x, f.y AS y, f.w AS w, f.h AS h, f.frame_ms AS frame FROM face_assign a
			JOIN faces f ON f.id = a.face_id JOIN media m ON m.id = f.media_id WHERE a.person_id=? LIMIT 5000`, p["id"])
		if err != nil {
			return err
		}
		votes := map[int64]int{}
		if err := faces.each(func(f map[string]any) error {
			cx, cy := num(f["x"])+num(f["w"])/2, num(f["y"])+num(f["h"])/2
			var person int64
			// the face whose box holds the middle of the old one
			err := tx.QueryRow(`SELECT a.person_id FROM media m JOIN faces f ON f.media_id = m.id JOIN face_assign a ON a.face_id = f.id AND a.user_id = ?
				JOIN people p ON p.id = a.person_id AND p.name = ''
				WHERE m.path = ? AND f.frame_ms IS ? AND f.x <= ? AND f.x + f.w >= ? AND f.y <= ? AND f.y + f.h >= ?
				ORDER BY abs(f.x + f.w/2 - ?) + abs(f.y + f.h/2 - ?) LIMIT 1`, p["user_id"], f["path"], f["frame"], cx, cx, cy, cy, cx, cy).Scan(&person)
			if err == nil {
				votes[person]++
			}
			return nil
		}); err != nil {
			return err
		}
		best := int64(0)
		for id, v := range votes {
			if v > votes[best] || (v == votes[best] && id < best) {
				best = id
			}
		}
		if best == 0 {
			return nil
		}
		m.r.Result["people"]++
		_, err = tx.Exec(`UPDATE people SET name=?, hidden=? WHERE id=?`, p["name"], p["hidden"], best)
		return err
	})
}

func num(v any) float64 {
	switch n := v.(type) {
	case float64:
		return n
	case int64:
		return float64(n)
	}
	return 0
}
