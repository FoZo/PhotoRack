package api

import (
	"bufio"
	"context"
	"database/sql"
	"encoding/json"
	"errors"
	"io"
	"net/http"
	"path"
	"sort"
	"strconv"
	"strings"
	"time"
	"unicode/utf8"

	"photorack/internal/library"
	"photorack/internal/vfs"
)

// Import of the albums of Synology Photos. Its albums are lists of references, so there is nothing
// to copy: a query on its database (shown in the web interface, see docs/API.md) writes one JSON
// object per file of an album, and the files are looked up in the library of the caller.

const (
	maxAlbumImportBytes  = 48 << 20 // the proxy in front allows 64 MB
	maxAlbumImportAlbums = 5000
	// missingExamples is how many files that were not found are named per album.
	missingExamples = 5
)

// synoRow is one line of the export.
type synoRow struct {
	Album   int64  `json:"album"`
	Name    string `json:"name"`
	Owner   string `json:"owner"`
	Created int64  `json:"created"`
	Item    int64  `json:"item"` // a photo; its files (live photo, RAW + JPEG, burst) share the number
	Major   bool   `json:"major"`
	Folder  string `json:"folder"` // absolute inside the space, "/" = its top
	File    string `json:"file"`
	Size    int64  `json:"size"`
}

type synoItem struct {
	files []synoRow // the major one first
}

type synoAlbum struct {
	ID      int64
	Name    string // as it will be called here
	Owner   string
	Created int64
	items   []*synoItem
}

type albumImportJSON struct {
	ID      int64    `json:"id"` // number of the album in the export
	Name    string   `json:"name"`
	Owner   string   `json:"owner"`
	Items   int      `json:"items"`
	Found   int      `json:"found"`
	Missing []string `json:"missing"`           // a few examples
	Exists  bool     `json:"exists"`            // the caller has an album of this name: it is added to
	AlbumID int64    `json:"albumId,omitempty"` // after the import
	Added   int      `json:"added"`
}

func parseSynoAlbums(r io.Reader) ([]*synoAlbum, error) {
	sc := bufio.NewScanner(r)
	sc.Buffer(make([]byte, 64<<10), 1<<20)
	var out []*synoAlbum
	albums := map[int64]*synoAlbum{}
	items := map[[2]int64]*synoItem{}
	for sc.Scan() {
		line := strings.TrimSpace(strings.TrimPrefix(sc.Text(), "\ufeff"))
		if line == "" {
			continue
		}
		var x synoRow
		if json.Unmarshal([]byte(line), &x) != nil || x.Album == 0 || x.File == "" || !strings.HasPrefix(x.Folder, "/") {
			return nil, errBad("not an album export of Synology Photos")
		}
		alb := albums[x.Album]
		if alb == nil {
			if len(out) >= maxAlbumImportAlbums {
				return nil, errBad("too many albums")
			}
			alb = &synoAlbum{ID: x.Album, Name: x.Name, Owner: x.Owner, Created: x.Created}
			albums[x.Album] = alb
			out = append(out, alb)
		}
		k := [2]int64{x.Album, x.Item}
		it := items[k]
		if it == nil {
			it = &synoItem{}
			items[k] = it
			alb.items = append(alb.items, it)
		}
		if x.Major {
			it.files = append([]synoRow{x}, it.files...)
		} else {
			it.files = append(it.files, x)
		}
	}
	if err := sc.Err(); err != nil {
		var big *http.MaxBytesError
		if errors.As(err, &big) {
			return nil, errBad("the file is too large")
		}
		return nil, errBad("the file could not be read")
	}
	if len(out) == 0 {
		return nil, errBad("no albums in the file")
	}
	// Names are made valid and unique in the order of the numbers, so that the same export gives the
	// same names every time, whichever albums are chosen.
	sort.Slice(out, func(i, j int) bool { return out[i].ID < out[j].ID })
	used := map[string]bool{}
	for _, alb := range out {
		base := strings.TrimSpace(strings.Map(func(c rune) rune {
			if c < ' ' {
				return ' '
			}
			return c
		}, alb.Name))
		if utf8.RuneCountInString(base) > 190 {
			base = strings.TrimSpace(string([]rune(base)[:190]))
		}
		if base == "" {
			base = "Synology " + strconv.FormatInt(alb.ID, 10)
		}
		alb.Name = base
		for n := 2; used[alb.Name]; n++ {
			alb.Name = base + " (" + strconv.Itoa(n) + ")"
		}
		used[alb.Name] = true
	}
	return out, nil
}

type importCandidate struct {
	id   int64
	dir  string // lower case
	size int64
}

// sameTail counts how many folders two paths have in common, from the last one up.
func sameTail(a, b string) int {
	x, y := strings.Split(strings.Trim(a, "/"), "/"), strings.Split(strings.Trim(b, "/"), "/")
	n := 0
	for n < len(x) && n < len(y) && x[len(x)-1-n] == y[len(y)-1-n] {
		n++
	}
	return n
}

// matchSynoFile picks the library file a file of the export stands for, 0 = none. The name must be
// the same. Then either the size agrees (the file may be in any folder), or the whole folder path
// does (the file was changed since). Among several the one with the most similar folder wins.
func matchSynoFile(x synoRow, cands []importCandidate) int64 {
	folder := strings.TrimRight(strings.ToLower(x.Folder), "/")
	best, bestScore := int64(0), -1
	for _, c := range cands {
		size := x.Size > 0 && c.size == x.Size
		inFolder := folder != "" && strings.HasSuffix("/"+c.dir, folder)
		if !size && !inFolder {
			continue
		}
		score := sameTail(folder, c.dir)
		if inFolder {
			score += 1000
		}
		if size {
			score += 500
		}
		if score > bestScore {
			best, bestScore = c.id, score
		}
	}
	return best
}

// importCandidates finds the files in the scope that have one of the wanted (lower case) names.
func (s *Server) importCandidates(ctx context.Context, scope vfs.Scope, want map[string]bool) (map[string][]importCandidate, error) {
	cond, args := library.ScopeClause(scope)
	rows, err := s.DB.R.QueryContext(ctx, `SELECT m.id, m.path, m.size FROM media m WHERE `+cond+` ORDER BY m.path`, args...)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := map[string][]importCandidate{}
	for rows.Next() {
		var c importCandidate
		var p string
		if err := rows.Scan(&c.id, &p, &c.size); err != nil {
			return nil, err
		}
		p = strings.ToLower(p)
		if name := path.Base(p); want[name] {
			c.dir = path.Dir(p)
			out[name] = append(out[name], c)
		}
	}
	return out, rows.Err()
}

// albumsImport implements POST /albums/import. Without ?albums= it only reports what would be
// found; with it, the albums with these numbers are created for the caller. With effective full
// access ?user=id does all this for another user: with the rights, albums and photos of that user.
func (s *Server) albumsImport(w http.ResponseWriter, r *http.Request) error {
	chosen := map[int64]bool{}
	apply := r.URL.Query().Has("albums")
	if apply {
		for _, v := range strings.Split(r.URL.Query().Get("albums"), ",") {
			id, err := strconv.ParseInt(v, 10, 64)
			if err != nil {
				return errBad("invalid albums")
			}
			chosen[id] = true
		}
	}
	a, err := s.access(r)
	if err != nil {
		return err
	}
	forUser := ""
	if v := r.URL.Query().Get("user"); v != "" {
		id, err := strconv.ParseInt(v, 10, 64)
		if err != nil {
			return errBad("invalid user")
		}
		if id != a.UserID {
			if !a.FullAccess {
				return errForbidden("full access required")
			}
			if a = s.ownerAccess(r.Context(), id); a == nil { // unknown or disabled
				return errNotFound()
			}
			forUser = a.Username
			s.notePrivate(r, forUser)
		}
	}
	http.NewResponseController(w).SetReadDeadline(time.Now().Add(5 * time.Minute))
	albums, err := parseSynoAlbums(http.MaxBytesReader(w, r.Body, maxAlbumImportBytes))
	if err != nil {
		return err
	}
	ctx := r.Context()
	want := map[string]bool{}
	for _, alb := range albums {
		for _, it := range alb.items {
			for _, x := range it.files {
				want[strings.ToLower(x.File)] = true
			}
		}
	}
	cands, err := s.importCandidates(ctx, s.albumScope(ctx, a.UserID, false), want)
	if err != nil {
		return err
	}
	mine := map[string]int64{}
	rows, err := s.DB.R.QueryContext(ctx, `SELECT name, id FROM albums WHERE owner_id=? ORDER BY id DESC`, a.UserID)
	if err != nil {
		return err
	}
	for rows.Next() {
		var n string
		var id int64
		if err := rows.Scan(&n, &id); err != nil {
			rows.Close()
			return err
		}
		mine[n] = id
	}
	rows.Close()
	if err := rows.Err(); err != nil {
		return err
	}

	rq := getReq(r)
	out := []albumImportJSON{}
	for _, alb := range albums {
		if apply && !chosen[alb.ID] {
			continue
		}
		o := albumImportJSON{ID: alb.ID, Name: alb.Name, Owner: alb.Owner, Items: len(alb.items), Missing: []string{}}
		var ids []int64
		for _, it := range alb.items {
			id := int64(0)
			for _, x := range it.files { // one file stands for the photo, as in Synology Photos
				if id = matchSynoFile(x, cands[strings.ToLower(x.File)]); id != 0 {
					break
				}
			}
			if id != 0 {
				ids = append(ids, id)
			} else if len(o.Missing) < missingExamples {
				o.Missing = append(o.Missing, path.Join(it.files[0].Folder, it.files[0].File))
			}
		}
		o.Found = len(ids)
		o.AlbumID, o.Exists = mine[alb.Name], mine[alb.Name] != 0
		if apply && len(ids) > 0 {
			err := s.DB.Tx(ctx, func(tx *sql.Tx) error {
				now := time.Now().Unix()
				if !o.Exists {
					created := now
					if alb.Created > 0 && alb.Created < now {
						created = alb.Created
					}
					res, e := tx.ExecContext(ctx, `INSERT INTO albums(owner_id,name,description,created_at,updated_at) VALUES(?,?,'',?,?)`, a.UserID, alb.Name, created, now)
					if e != nil {
						return e
					}
					o.AlbumID, _ = res.LastInsertId()
				}
				var e error
				o.Added, e = s.addAlbumItems(ctx, tx, a, &albumRow{ID: o.AlbumID, OwnerID: a.UserID}, ids)
				return e
			})
			if err != nil {
				return err
			}
			if o.Exists {
				if o.Added > 0 {
					s.touchAlbum(ctx, o.AlbumID)
				}
			} else {
				detail := alb.Name
				if forUser != "" {
					detail += " (for " + forUser + ")"
				}
				s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "album_create", strconv.FormatInt(o.AlbumID, 10), detail)
			}
		}
		out = append(out, o)
	}
	writeJSON(w, 200, map[string]any{"albums": out})
	return nil
}
