package api

import (
	"context"
	"database/sql"
	"errors"
	"io"
	"net/http"
	"regexp"
	"strconv"
	"strings"
	"time"
	"unicode"
	"unicode/utf8"

	"github.com/go-chi/chi/v5"

	"photorack/internal/develop"
)

// Film looks of the RAW editor: the built-in ones and color tables (.cube or HaldCLUT) that an
// administrator added for everybody. Settings refer to one as "std:<name>" or "own:<number>".

const (
	maxFilms    = 200
	maxFilmFile = 40 << 20
)

type filmJSON struct {
	ID    string `json:"id"`
	Name  string `json:"name"`
	Group string `json:"group"` // color, bw or own
}

// loadFilm sets the color table of the settings' film.
func (s *Server) loadFilm(ctx context.Context, st *develop.Settings) error {
	if st.Film == "" || st.FilmAmount == 0 {
		return nil
	}
	missing := &apiError{Status: 400, Code: "film_missing", Msg: "this film look does not exist"}
	kind, id, _ := strings.Cut(st.Film, ":")
	switch kind {
	case "std":
		l, err := develop.BuiltinFilm(id)
		if err != nil {
			return err
		}
		if l == nil {
			return missing
		}
		st.LUT = l
	case "own":
		var data []byte
		err := s.DB.R.QueryRowContext(ctx, `SELECT data FROM develop_films WHERE id=?`, id).Scan(&data)
		if errors.Is(err, sql.ErrNoRows) {
			return missing
		}
		if err != nil {
			return err
		}
		if st.LUT, err = develop.LUTFromBytes(data); err != nil {
			return err
		}
	default:
		return missing
	}
	return nil
}

func (s *Server) filmsList(w http.ResponseWriter, r *http.Request) error {
	out := []filmJSON{}
	for _, f := range develop.Films {
		g := "color"
		if f.BW {
			g = "bw"
		}
		out = append(out, filmJSON{ID: "std:" + f.ID, Name: f.Name, Group: g})
	}
	rows, err := s.DB.R.QueryContext(r.Context(), `SELECT id, name FROM develop_films ORDER BY name COLLATE NOCASE, id`)
	if err != nil {
		return err
	}
	defer rows.Close()
	for rows.Next() {
		var id int64
		f := filmJSON{Group: "own"}
		if err := rows.Scan(&id, &f.Name); err != nil {
			return err
		}
		f.ID = "own:" + strconv.FormatInt(id, 10)
		out = append(out, f)
	}
	if err := rows.Err(); err != nil {
		return err
	}
	writeJSON(w, 200, map[string]any{"films": out})
	return nil
}

var (
	filmExt  = regexp.MustCompile(`(?i)\.(cube|png)$`)
	filmSRGB = regexp.MustCompile(`(?i)[ _-]+s-?rgb$`)
	filmP3   = regexp.MustCompile(`(?i)display[ _-]*p3`)
)

// filmAdd implements POST /develop/films?name=<file name>; the body is the file. A look of the same
// name is replaced and keeps its ID, so photos and recipes that use it go on working.
func (s *Server) filmAdd(w http.ResponseWriter, r *http.Request) error {
	badFilm := func(msg string) error { return &apiError{Status: 400, Code: "bad_lut", Msg: msg} }
	name := r.URL.Query().Get("name")
	if filmP3.MatchString(name) {
		return badFilm("made for Display P3; use the sRGB version")
	}
	name = strings.TrimSpace(filmSRGB.ReplaceAllString(filmExt.ReplaceAllString(name, ""), ""))
	if name == "" || utf8.RuneCountInString(name) > maxRecipeName || strings.ContainsFunc(name, unicode.IsControl) {
		return errBad("the name must have 1 to 60 characters")
	}
	http.NewResponseController(w).SetReadDeadline(time.Now().Add(2 * time.Minute))
	b, err := io.ReadAll(http.MaxBytesReader(w, r.Body, maxFilmFile))
	if err != nil {
		return badFilm("the file could not be read or is too large")
	}
	l, err := develop.ParseLUT(b)
	if err != nil {
		return badFilm(err.Error())
	}
	ctx, rq := r.Context(), getReq(r)
	tx, err := s.DB.W.BeginTx(ctx, nil)
	if err != nil {
		return err
	}
	defer tx.Rollback()
	var others int
	if err := tx.QueryRowContext(ctx, `SELECT COUNT(*) FROM develop_films WHERE name<>?`, name).Scan(&others); err != nil {
		return err
	}
	if others >= maxFilms {
		return errBad("too many film looks")
	}
	var id int64
	if err := tx.QueryRowContext(ctx, `INSERT INTO develop_films(name, data, updated_at) VALUES(?,?,?)
		ON CONFLICT(name) DO UPDATE SET data=excluded.data, updated_at=excluded.updated_at RETURNING id`,
		name, l.Bytes(), time.Now().Unix()).Scan(&id); err != nil {
		return err
	}
	if err := tx.Commit(); err != nil {
		return err
	}
	s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "film_add", name, "")
	writeJSON(w, 200, filmJSON{ID: "own:" + strconv.FormatInt(id, 10), Name: name, Group: "own"})
	return nil
}

func (s *Server) filmDelete(w http.ResponseWriter, r *http.Request) error {
	id, ok := strings.CutPrefix(chi.URLParam(r, "id"), "own:")
	if !ok {
		return errNotFound()
	}
	var name string
	err := s.DB.W.QueryRowContext(r.Context(), `DELETE FROM develop_films WHERE id=? RETURNING name`, id).Scan(&name)
	if errors.Is(err, sql.ErrNoRows) {
		return errNotFound()
	}
	if err != nil {
		return err
	}
	rq := getReq(r)
	s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "film_delete", name, "")
	w.WriteHeader(204)
	return nil
}
