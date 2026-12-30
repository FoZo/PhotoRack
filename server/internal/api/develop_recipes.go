package api

import (
	"encoding/json"
	"net/http"
	"strconv"
	"strings"
	"time"
	"unicode"
	"unicode/utf8"

	"github.com/go-chi/chi/v5"

	"photorack/internal/develop"
)

// Recipes of the RAW editor: looks a user saved under a name, to use on other photos. They belong
// to the user alone.

const (
	maxRecipes    = 200
	maxRecipeName = 60 // characters
)

type recipeJSON struct {
	ID       int64            `json:"id"`
	Name     string           `json:"name"`
	Settings develop.Settings `json:"settings"`
}

func (s *Server) recipesList(w http.ResponseWriter, r *http.Request) error {
	rows, err := s.DB.R.QueryContext(r.Context(), `SELECT id, name, settings FROM develop_recipes WHERE user_id=? ORDER BY name COLLATE NOCASE, id`, getReq(r).User.ID)
	if err != nil {
		return err
	}
	defer rows.Close()
	out := []recipeJSON{}
	for rows.Next() {
		var x recipeJSON
		var raw string
		if err := rows.Scan(&x.ID, &x.Name, &raw); err != nil {
			return err
		}
		if json.Unmarshal([]byte(raw), &x.Settings) != nil || x.Settings.Validate() != nil {
			continue // stored by another version and no longer valid
		}
		out = append(out, x)
	}
	if err := rows.Err(); err != nil {
		return err
	}
	writeJSON(w, 200, map[string]any{"recipes": out})
	return nil
}

// recipeSave stores a recipe; one of the same name is replaced.
func (s *Server) recipeSave(w http.ResponseWriter, r *http.Request) error {
	var in struct {
		Name     string           `json:"name"`
		Settings develop.Settings `json:"settings"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	in.Name = strings.TrimSpace(in.Name)
	if in.Name == "" || utf8.RuneCountInString(in.Name) > maxRecipeName || strings.ContainsFunc(in.Name, unicode.IsControl) {
		return errBad("the name must have 1 to 60 characters")
	}
	if err := in.Settings.Validate(); err != nil {
		return errBad(err.Error())
	}
	js, err := json.Marshal(in.Settings)
	if err != nil {
		return err
	}
	ctx, uid := r.Context(), getReq(r).User.ID
	tx, err := s.DB.W.BeginTx(ctx, nil)
	if err != nil {
		return err
	}
	defer tx.Rollback()
	var others int
	if err := tx.QueryRowContext(ctx, `SELECT COUNT(*) FROM develop_recipes WHERE user_id=? AND name<>?`, uid, in.Name).Scan(&others); err != nil {
		return err
	}
	if others >= maxRecipes {
		return errBad("too many recipes")
	}
	out := recipeJSON{Name: in.Name, Settings: in.Settings}
	if err := tx.QueryRowContext(ctx, `INSERT INTO develop_recipes(user_id, name, settings, updated_at) VALUES(?,?,?,?)
		ON CONFLICT(user_id, name) DO UPDATE SET settings=excluded.settings, updated_at=excluded.updated_at RETURNING id`,
		uid, in.Name, string(js), time.Now().Unix()).Scan(&out.ID); err != nil {
		return err
	}
	if err := tx.Commit(); err != nil {
		return err
	}
	writeJSON(w, 200, out)
	return nil
}

func (s *Server) recipeDelete(w http.ResponseWriter, r *http.Request) error {
	id, err := strconv.ParseInt(chi.URLParam(r, "id"), 10, 64)
	if err != nil {
		return errBad("invalid id")
	}
	res, err := s.DB.W.ExecContext(r.Context(), `DELETE FROM develop_recipes WHERE id=? AND user_id=?`, id, getReq(r).User.ID)
	if err != nil {
		return err
	}
	if n, _ := res.RowsAffected(); n == 0 {
		return &apiError{Status: 404, Code: "not_found", Msg: "not found"}
	}
	w.WriteHeader(204)
	return nil
}
