package api

import (
	"context"
	"crypto/sha1"
	"encoding/hex"
	"errors"
	"net/http"
	"os"
	"strconv"
	"strings"

	"github.com/go-chi/chi/v5"

	"photorack/internal/faces"
	"photorack/internal/library"
	"photorack/internal/vfs"
)

// People (faces) endpoints. Everything answers 404 when the ML service is not configured.

type faceBox struct {
	X      float64 `json:"x"`
	Y      float64 `json:"y"`
	Width  float64 `json:"width"`
	Height float64 `json:"height"`
}

type faceJSON struct {
	FaceID     int64   `json:"faceId"`
	Box        faceBox `json:"box"`
	PersonID   *int64  `json:"personId"`
	PersonName *string `json:"personName"`
}

type personJSON struct {
	ID           int64  `json:"id"`
	Name         string `json:"name"`
	FaceCount    int    `json:"faceCount"`
	Hidden       bool   `json:"hidden"`
	CoverFaceID  *int64 `json:"coverFaceId"`
	ThumbVersion string `json:"thumbVersion"`
}

func (s *Server) facesEnabled() error {
	if s.Faces == nil {
		return errNotFound()
	}
	return nil
}

func toFaceJSON(v faces.FaceView) faceJSON {
	return faceJSON{FaceID: v.FaceID, Box: faceBox{v.X, v.Y, v.W, v.H}, PersonID: v.PersonID, PersonName: v.PersonName}
}

func toPersonJSON(p faces.Person) personJSON {
	j := personJSON{ID: p.ID, Name: p.Name, FaceCount: p.FaceCount, Hidden: p.Hidden}
	if p.CoverFaceID != 0 {
		id := p.CoverFaceID
		j.CoverFaceID = &id
		sum := sha1.Sum([]byte(strconv.FormatInt(id, 10) + ":" + p.CoverFP))
		j.ThumbVersion = hex.EncodeToString(sum[:])[:8]
	}
	return j
}

// readableWhere returns the SQL condition (alias m) for everything the caller may list:
// the readable scope plus the caller's visibility filter, exactly like timeline and map.
// This is the one place the people and places features depend on listing semantics.
func (s *Server) readableWhere(a *vfs.Access, f library.Filter, scope string) (string, []any) {
	sc := a.Scope(scope)
	return s.Lib.Where(f, library.Query{Scope: &sc})
}

// FacesAccess is the hook given to the faces service: the SQL condition (alias m) selecting
// the media a user can access, independent of visibility settings. It is evaluated lazily
// whenever people are requested, so permission changes (rules, groups, shares) take effect
// without explicit notification; Faces.MarkUserDirty exists to force a re-cluster sooner.
func (s *Server) FacesAccess(ctx context.Context, userID int64) (string, []any, error) {
	a := s.ownerAccess(ctx, userID)
	if a == nil {
		return "", nil, errors.New("user unavailable")
	}
	if a.FullAccess {
		// Effective full-access users cluster over the whole library; the scope of each
		// request (all or library) only filters what is shown (see peopleScope).
		return "1", nil, nil
	}
	c, args := library.ScopeClause(a.Scope("all"))
	return c, args, nil
}

// peopleScope picks the listing scope of a people request: "library" only when requested
// by an effective full-access user (403 for everyone else), otherwise "all".
func peopleScope(r *http.Request, a *vfs.Access) (string, error) {
	if r.URL.Query().Get("scope") == "library" {
		return scopeFor(r, a)
	}
	return "all", nil
}

// lookupScope is the scope used to resolve a person by id (thumbnail, edit, search filter):
// full-access users resolve over the whole library so that people found there stay reachable.
func lookupScope(a *vfs.Access) string {
	if a.FullAccess {
		return "library"
	}
	return "all"
}

// peopleCtx prepares the common state of a people request.
func (s *Server) peopleCtx(r *http.Request) (*vfs.Access, library.Filter, string, []any, error) {
	if err := s.facesEnabled(); err != nil {
		return nil, library.Filter{}, "", nil, err
	}
	a, err := s.access(r)
	if err != nil {
		return nil, library.Filter{}, "", nil, err
	}
	u := getReq(r).User
	if err := s.Faces.ClusterForRequest(r.Context(), u.ID); err != nil {
		return nil, library.Filter{}, "", nil, err
	}
	f := filterFor(u)
	which, err := peopleScope(r, a)
	if err != nil {
		return nil, library.Filter{}, "", nil, err
	}
	where, args := s.readableWhere(a, f, which)
	return a, f, where, args, nil
}

func personID(r *http.Request) (int64, error) {
	id, err := strconv.ParseInt(chi.URLParam(r, "id"), 10, 64)
	if err != nil || id <= 0 {
		return 0, errNotFound()
	}
	return id, nil
}

func mapFacesErr(err error) error {
	if errors.Is(err, faces.ErrNotFound) {
		return errNotFound()
	}
	return err
}

func (s *Server) peopleList(w http.ResponseWriter, r *http.Request) error {
	_, _, where, args, err := s.peopleCtx(r)
	if err != nil {
		return err
	}
	q := r.URL.Query()
	hidden, named := q.Get("hidden") == "true", q.Get("named") == "true"
	list, err := s.Faces.ListPeople(r.Context(), getReq(r).User.ID, where, args, hidden, false)
	if err != nil {
		return err
	}
	// Named people sort first, so the named ones are a prefix of the list.
	nNamed := 0
	for nNamed < len(list) && list[nNamed].Name != "" {
		nNamed++
	}
	resp := map[string]any{"total": len(list), "unnamed": len(list) - nNamed}
	if named {
		list = list[:nNamed]
		resp["total"] = nNamed
	}
	if q.Has("limit") {
		// A page of the list (load on scroll); without limit everything, as older clients expect.
		offset := queryInt(r, "offset", 0, 0, 1<<30)
		limit := queryInt(r, "limit", 100, 1, 500)
		list = list[min(offset, len(list)):min(offset+limit, len(list))]
	}
	out := make([]personJSON, 0, len(list))
	for _, p := range list {
		out = append(out, toPersonJSON(p))
	}
	resp["people"] = out
	writeJSON(w, 200, resp)
	return nil
}

func (s *Server) personGet(w http.ResponseWriter, r *http.Request) error {
	a, f, where, args, err := s.peopleCtx(r)
	if err != nil {
		return err
	}
	id, err := personID(r)
	if err != nil {
		return err
	}
	u := getReq(r).User
	p, err := s.Faces.GetPerson(r.Context(), u.ID, id, where, args)
	if err != nil {
		return mapFacesErr(err)
	}
	pc, pa := faces.PersonMediaClause(u.ID, id)
	which, _ := peopleScope(r, a)
	sc := a.Scope(which)
	off, lim := pageParams(r)
	order := "m.taken_at DESC, m.id DESC"
	switch r.URL.Query().Get("order") {
	case "", "desc":
	case "asc":
		order = "m.taken_at ASC, m.id ASC"
	default:
		return errBad("order must be asc or desc")
	}
	qy := library.Query{Scope: &sc, Where: pc, Args: pa, Order: order, Limit: lim, Offset: off}
	items, err := s.Lib.List(r.Context(), f, qy)
	if err != nil {
		return err
	}
	total, err := s.Lib.Count(r.Context(), f, qy)
	if err != nil {
		return err
	}
	out := map[string]any{"person": toPersonJSON(*p), "media": toMediaList(a, items), "total": total}
	if p.Name == "" && off == 0 {
		// Names the other members of the user's groups gave this person (same faces).
		names, err := s.Faces.NameSuggestions(r.Context(), u.ID, id, where, args)
		if err != nil {
			return err
		}
		out["nameSuggestions"] = names
	}
	if r.URL.Query().Get("albums") == "1" {
		// The albums each item is in (that the caller can see), for showing the photos by album.
		albums := make(map[string][]albumRef, len(items))
		for i := range items {
			albums[strconv.FormatInt(items[i].ID, 10)] = s.albumRefsFor(r.Context(), u.ID, a, &items[i])
		}
		out["albums"] = albums
	}
	writeJSON(w, 200, out)
	return nil
}

func (s *Server) personThumb(w http.ResponseWriter, r *http.Request) error {
	a, _, _, _, err := s.peopleCtx(r)
	if err != nil {
		return err
	}
	where, args := s.readableWhere(a, filterFor(getReq(r).User), lookupScope(a))
	id, err := personID(r)
	if err != nil {
		return err
	}
	p, err := s.Faces.GetPerson(r.Context(), getReq(r).User.ID, id, where, args)
	if err != nil {
		return mapFacesErr(err)
	}
	if p.CoverFaceID == 0 {
		return errNotFound()
	}
	return s.serveFaceCrop(w, r, p.CoverFaceID, toPersonJSON(*p).ThumbVersion)
}

func (s *Server) serveFaceCrop(w http.ResponseWriter, r *http.Request, faceID int64, etag string) error {
	path, err := s.Faces.CropFile(r.Context(), faceID)
	if err != nil {
		if r.Context().Err() != nil {
			return nil
		}
		if errors.Is(err, faces.ErrNotFound) {
			return errNotFound()
		}
		return &apiError{Status: 415, Code: "unsupported_type", Msg: "no face thumbnail available"}
	}
	f, err := os.Open(path)
	if err != nil {
		return errNotFound()
	}
	defer f.Close()
	st, _ := f.Stat()
	h := w.Header()
	h.Set("Content-Type", "image/webp")
	h.Set("ETag", `"`+etag+`"`)
	if r.URL.Query().Get("v") != "" {
		h.Set("Cache-Control", "private, max-age=31536000, immutable")
	} else {
		h.Set("Cache-Control", "private, max-age=0, must-revalidate")
	}
	http.ServeContent(w, r, "", st.ModTime(), f)
	return nil
}

func (s *Server) personPatch(w http.ResponseWriter, r *http.Request) error {
	if err := s.facesEnabled(); err != nil {
		return err
	}
	id, err := personID(r)
	if err != nil {
		return err
	}
	raw, err := decodeRaw(w, r)
	if err != nil {
		return err
	}
	var name *string
	var hidden *bool
	var cover *int64
	if v, ok := raw["name"]; ok {
		var n string
		if jsonUnmarshal(v, &n) != nil {
			return errBad("name must be a string")
		}
		clean, ok := faces.ValidName(n)
		if !ok {
			return errBad("invalid name")
		}
		name = &clean
	}
	if v, ok := raw["hidden"]; ok {
		var b bool
		if jsonUnmarshal(v, &b) != nil {
			return errBad("hidden must be a boolean")
		}
		hidden = &b
	}
	if v, ok := raw["coverFaceId"]; ok {
		var c int64
		if jsonUnmarshal(v, &c) != nil || c <= 0 {
			return errBad("coverFaceId must be a face id")
		}
		cover = &c
	}
	u := getReq(r).User
	if cover != nil {
		// The cover must be a face the caller can access.
		if err := s.requireFaceAccess(r, *cover); err != nil {
			return err
		}
	}
	if err := s.Faces.PatchPerson(r.Context(), u.ID, id, name, hidden, cover); err != nil {
		return mapFacesErr(err)
	}
	return s.writePerson(w, r, id)
}

func (s *Server) writePerson(w http.ResponseWriter, r *http.Request, id int64) error {
	a, err := s.access(r)
	if err != nil {
		return err
	}
	u := getReq(r).User
	which := lookupScope(a)
	if r.URL.Query().Get("scope") == "library" || r.URL.Query().Get("scope") == "all" {
		if sc, err := peopleScope(r, a); err == nil {
			which = sc
		}
	}
	where, args := s.readableWhere(a, filterFor(u), which)
	p, err := s.Faces.GetPerson(r.Context(), u.ID, id, where, args)
	if err != nil {
		return mapFacesErr(err)
	}
	writeJSON(w, 200, toPersonJSON(*p))
	return nil
}

func (s *Server) personMerge(w http.ResponseWriter, r *http.Request) error {
	if err := s.facesEnabled(); err != nil {
		return err
	}
	id, err := personID(r)
	if err != nil {
		return err
	}
	var in struct {
		SourceIDs []int64 `json:"sourceIds"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	if len(in.SourceIDs) == 0 || len(in.SourceIDs) > 500 {
		return errBad("sourceIds must contain 1..500 ids")
	}
	if err := s.Faces.MergePeople(r.Context(), getReq(r).User.ID, id, in.SourceIDs); err != nil {
		return mapFacesErr(err)
	}
	return s.writePerson(w, r, id)
}

// requireFaceAccess verifies the caller may read the media a face belongs to.
func (s *Server) requireFaceAccess(r *http.Request, faceID int64) error {
	mid, err := s.Faces.FaceMedia(r.Context(), faceID)
	if err != nil {
		return mapFacesErr(err)
	}
	_, err = s.itemAccessFor(r, strconv.FormatInt(mid, 10), vfs.RRead)
	return err
}

func (s *Server) mediaFaces(w http.ResponseWriter, r *http.Request) error {
	if err := s.facesEnabled(); err != nil {
		return err
	}
	ia, err := s.itemAccessFor(r, chi.URLParam(r, "id"), vfs.RRead)
	if err != nil {
		return err
	}
	list, err := s.facesOf(r.Context(), getReq(r).User.ID, ia.It.ID)
	if err != nil {
		return err
	}
	writeJSON(w, 200, list)
	return nil
}

// facesOf returns the faces of a media item the caller was already authorized to read.
func (s *Server) facesOf(ctx context.Context, userID, mediaID int64) ([]faceJSON, error) {
	out := []faceJSON{}
	if s.Faces == nil {
		return out, nil
	}
	views, err := s.Faces.FacesForMedia(ctx, userID, mediaID)
	if err != nil {
		return nil, err
	}
	for _, v := range views {
		out = append(out, toFaceJSON(v))
	}
	return out, nil
}

func (s *Server) facePatch(w http.ResponseWriter, r *http.Request) error {
	if err := s.facesEnabled(); err != nil {
		return err
	}
	fid, err := strconv.ParseInt(chi.URLParam(r, "faceId"), 10, 64)
	if err != nil || fid <= 0 {
		return errNotFound()
	}
	if err := s.requireFaceAccess(r, fid); err != nil {
		return err
	}
	raw, err := decodeRaw(w, r)
	if err != nil {
		return err
	}
	var pid int64
	var newName string
	create := false
	_, hasPerson := raw["personId"]
	_, hasNew := raw["newPersonName"]
	switch {
	case hasPerson && hasNew:
		return errBad("give either personId or newPersonName")
	case hasNew:
		var n string
		if jsonUnmarshal(raw["newPersonName"], &n) != nil {
			return errBad("newPersonName must be a string")
		}
		clean, ok := faces.ValidName(n)
		if !ok || clean == "" {
			return errBad("invalid name")
		}
		newName, create = clean, true
	case hasPerson:
		if string(raw["personId"]) != "null" {
			if jsonUnmarshal(raw["personId"], &pid) != nil || pid <= 0 {
				return errBad("personId must be a person id or null")
			}
		}
	default:
		return errBad("personId or newPersonName required")
	}
	u := getReq(r).User
	if _, err := s.Faces.AssignFace(r.Context(), u.ID, fid, pid, newName, create); err != nil {
		return mapFacesErr(err)
	}
	mid, _ := s.Faces.FaceMedia(r.Context(), fid)
	views, err := s.Faces.FacesForMedia(r.Context(), u.ID, mid)
	if err != nil {
		return err
	}
	for _, v := range views {
		if v.FaceID == fid {
			writeJSON(w, 200, toFaceJSON(v))
			return nil
		}
	}
	return errNotFound()
}

func (s *Server) adminFacesReindex(w http.ResponseWriter, r *http.Request) error {
	if err := s.facesEnabled(); err != nil {
		return err
	}
	if err := s.Faces.Reindex(r.Context()); err != nil {
		return err
	}
	w.WriteHeader(http.StatusAccepted)
	return nil
}

// facesStatus is the "faces" block of /admin/status.
func (s *Server) facesStatus(ctx context.Context) map[string]any {
	if s.Faces == nil {
		return map[string]any{"enabled": false, "mlReachable": false, "model": "", "detected": 0, "queue": 0}
	}
	reach, model, det, q := s.Faces.Status(ctx)
	return map[string]any{"enabled": true, "mlReachable": reach, "model": model, "detected": det, "queue": q}
}

// personSearchCond returns the /search condition for ?personId=. The person must belong to
// the caller (404 otherwise); the scope and visibility filter are applied by the caller.
func (s *Server) personSearchCond(r *http.Request, raw string) (string, []any, error) {
	if err := s.facesEnabled(); err != nil {
		return "", nil, err
	}
	id, err := strconv.ParseInt(strings.TrimSpace(raw), 10, 64)
	if err != nil || id <= 0 {
		return "", nil, errBad("personId must be a number")
	}
	u := getReq(r).User
	if err := s.Faces.ClusterForRequest(r.Context(), u.ID); err != nil {
		return "", nil, err
	}
	a, err := s.access(r)
	if err != nil {
		return "", nil, err
	}
	where, args := s.readableWhere(a, filterFor(u), lookupScope(a))
	if _, err := s.Faces.GetPerson(r.Context(), u.ID, id, where, args); err != nil {
		return "", nil, mapFacesErr(err)
	}
	c, ca := faces.PersonMediaClause(u.ID, id)
	return c, ca, nil
}

// personSimilar suggests people who may be the same person (GET /people/{id}/similar).
func (s *Server) personSimilar(w http.ResponseWriter, r *http.Request) error {
	_, _, where, args, err := s.peopleCtx(r)
	if err != nil {
		return err
	}
	id, err := personID(r)
	if err != nil {
		return err
	}
	list, err := s.Faces.SimilarPeople(r.Context(), getReq(r).User.ID, id, where, args, queryInt(r, "limit", 8, 1, 50))
	if err != nil {
		return mapFacesErr(err)
	}
	type similarJSON struct {
		personJSON
		Similarity float32 `json:"similarity"`
	}
	out := make([]similarJSON, 0, len(list))
	for _, p := range list {
		out = append(out, similarJSON{toPersonJSON(p.Person), p.Similarity})
	}
	writeJSON(w, 200, map[string]any{"people": out})
	return nil
}

// personNotSame marks two people as different persons (POST /people/{id}/not-same).
func (s *Server) personNotSame(w http.ResponseWriter, r *http.Request) error {
	if err := s.facesEnabled(); err != nil {
		return err
	}
	id, err := personID(r)
	if err != nil {
		return err
	}
	var in struct {
		PersonID int64 `json:"personId"`
	}
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	if in.PersonID <= 0 || in.PersonID == id {
		return errBad("personId must be another person")
	}
	if err := s.Faces.NotSame(r.Context(), getReq(r).User.ID, id, in.PersonID); err != nil {
		return mapFacesErr(err)
	}
	w.WriteHeader(204)
	return nil
}
