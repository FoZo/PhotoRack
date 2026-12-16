package faces

import (
	"context"
	"database/sql"
	"fmt"
	"sort"
	"sync"
)

// Suggestions: people who may be the same person (the grouping keeps a person apart when it is
// not sure, so one person can end up as several). Nothing is merged automatically; the user
// merges a suggestion or marks it as a different person, which is remembered.

// ProtoCount is the most prototypes kept per person: the mean face of each period of the
// person's photos (by date), so a baby and the same child years later can still be matched
// through the years in between.
const ProtoCount = 6

// SuggestMin is the lowest similarity (cosine between prototypes) suggested.
const SuggestMin = 0.3

// Similar is a suggested person with the similarity of the closest prototypes.
type Similar struct {
	Person
	Similarity float32
}

type protoCache struct {
	key    string
	protos map[int64][]Vec
}

var protoMu sync.Mutex

// protos returns the prototypes of every person of the user (faces of model, on media matching
// where). Cached per user until the assignments, the access or the model change.
func (s *Service) protos(ctx context.Context, userID int64, model, where string, args []any) (map[int64][]Vec, error) {
	var n, sumP, sumFP float64
	if err := s.DB.R.QueryRowContext(ctx, `SELECT count(*), total(person_id), total(face_id*person_id) FROM face_assign WHERE user_id=? AND person_id IS NOT NULL`, userID).
		Scan(&n, &sumP, &sumFP); err != nil {
		return nil, err
	}
	key := fmt.Sprintf("%s|%s|%.0f|%.0f|%.0f", model, accessSig(where, args), n, sumP, sumFP)
	protoMu.Lock()
	if c, ok := s.protoCache[userID]; ok && c.key == key {
		protoMu.Unlock()
		return c.protos, nil
	}
	protoMu.Unlock()

	rows, err := s.DB.R.QueryContext(ctx, `SELECT a.person_id, f.embedding, COALESCE(m.taken_at,0)
		FROM face_assign a JOIN faces f ON f.id=a.face_id JOIN media m ON m.id=f.media_id
		WHERE a.user_id=? AND a.person_id IS NOT NULL AND f.model=? AND (`+where+`)
		ORDER BY a.person_id, m.taken_at, f.id`, append([]any{userID, model}, args...)...)
	if err != nil {
		return nil, err
	}
	byPerson := map[int64][]Vec{}
	for rows.Next() {
		var pid, taken int64
		var blob []byte
		if err := rows.Scan(&pid, &blob, &taken); err != nil {
			rows.Close()
			return nil, err
		}
		byPerson[pid] = append(byPerson[pid], DecodeVec(blob))
	}
	rows.Close()
	if err := rows.Err(); err != nil {
		return nil, err
	}
	out := make(map[int64][]Vec, len(byPerson))
	for pid, vs := range byPerson {
		out[pid] = prototypes(vs)
	}
	protoMu.Lock()
	if s.protoCache == nil {
		s.protoCache = map[int64]protoCache{}
	}
	s.protoCache[userID] = protoCache{key: key, protos: out}
	protoMu.Unlock()
	return out, nil
}

// prototypes splits the faces (in date order) into up to ProtoCount runs of about the same
// size, at least 3 faces each, and returns the normalized mean of each run.
func prototypes(vs []Vec) []Vec {
	k := min(ProtoCount, max(1, len(vs)/3))
	out := make([]Vec, 0, k)
	for i := 0; i < k; i++ {
		part := vs[i*len(vs)/k : (i+1)*len(vs)/k]
		if len(part) == 0 || len(part[0]) == 0 {
			continue
		}
		sum := make([]float32, len(part[0]))
		for _, v := range part {
			if len(v) != len(sum) {
				continue
			}
			for j, x := range v {
				sum[j] += x
			}
		}
		out = append(out, normalize(sum))
	}
	return out
}

// closest is the highest similarity between a prototype of a and one of b.
func closest(a, b []Vec) float32 {
	best := float32(-1)
	for _, x := range a {
		for _, y := range b {
			if len(x) == len(y) {
				best = max(best, Dot(x, y))
			}
		}
	}
	return best
}

// SimilarPeople suggests up to limit people of the user who may be personID: not hidden, not
// marked as a different person, at least SuggestMin similar, most similar first.
func (s *Service) SimilarPeople(ctx context.Context, userID, personID int64, where string, args []any, limit int) ([]Similar, error) {
	all, err := s.ListPeople(ctx, userID, where, args, false, false)
	if err != nil {
		return nil, err
	}
	var model string
	if err := s.DB.R.QueryRowContext(ctx, `SELECT model FROM face_user_state WHERE user_id=?`, userID).Scan(&model); err != nil && err != sql.ErrNoRows {
		return nil, err
	}
	if model == "" {
		model = s.Model(ctx)
	}
	ps, err := s.protos(ctx, userID, model, where, args)
	if err != nil {
		return nil, err
	}
	me := ps[personID]
	if len(me) == 0 {
		return []Similar{}, nil
	}
	not := map[int64]bool{}
	rows, err := s.DB.R.QueryContext(ctx, `SELECT a, b FROM people_not_same WHERE user_id=? AND (a=? OR b=?)`, userID, personID, personID)
	if err != nil {
		return nil, err
	}
	for rows.Next() {
		var a, b int64
		if err := rows.Scan(&a, &b); err != nil {
			rows.Close()
			return nil, err
		}
		not[a+b-personID] = true
	}
	rows.Close()
	out := []Similar{}
	for _, p := range all {
		if p.ID == personID || not[p.ID] {
			continue
		}
		if sim := closest(me, ps[p.ID]); sim >= SuggestMin {
			out = append(out, Similar{Person: p, Similarity: sim})
		}
	}
	sort.Slice(out, func(i, j int) bool {
		if out[i].Similarity != out[j].Similarity {
			return out[i].Similarity > out[j].Similarity
		}
		return out[i].ID < out[j].ID
	})
	if len(out) > limit {
		out = out[:limit]
	}
	return out, nil
}

// NotSame remembers that two people of the user are different persons: they are not suggested
// for each other again.
func (s *Service) NotSame(ctx context.Context, userID, a, b int64) error {
	if a == b {
		return ErrNotFound
	}
	if a > b {
		a, b = b, a
	}
	return s.DB.Tx(ctx, func(tx *sql.Tx) error {
		var n int
		if err := tx.QueryRowContext(ctx, `SELECT count(*) FROM people WHERE user_id=? AND id IN (?,?)`, userID, a, b).Scan(&n); err != nil {
			return err
		}
		if n != 2 {
			return ErrNotFound
		}
		_, err := tx.ExecContext(ctx, `INSERT OR IGNORE INTO people_not_same(user_id,a,b) VALUES(?,?,?)`, userID, a, b)
		return err
	})
}
