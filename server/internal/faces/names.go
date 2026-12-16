package faces

import (
	"context"
	"strings"
)

// NameSuggestion is a name another member of the user's groups gave to the same person.
type NameSuggestion struct {
	Name  string `json:"name"`
	By    string `json:"by"`    // display name (else username) of who named them
	Faces int    `json:"faces"` // faces the two people share
}

// NameSuggestions returns the names that members of the user's own groups (not the built-in
// Everyone) gave to people holding the same faces as personID, most shared faces first. Only
// faces on media matching where (SQL over alias m: what the user can read) count, so nobody
// learns a name through photos they cannot see. A name the user already gave someone else is
// still offered: two people may well share a name.
func (s *Service) NameSuggestions(ctx context.Context, userID, personID int64, where string, args []any) ([]NameSuggestion, error) {
	q := `SELECT p.name, COALESCE(NULLIF(u.display_name,''), u.username), COUNT(*) n
		FROM face_assign mine
		JOIN faces f ON f.id=mine.face_id
		JOIN media m ON m.id=f.media_id
		JOIN face_assign theirs ON theirs.face_id=mine.face_id AND theirs.user_id<>mine.user_id
		JOIN people p ON p.id=theirs.person_id AND p.name<>'' AND p.hidden=0
		JOIN users u ON u.id=theirs.user_id AND u.disabled=0
		WHERE mine.user_id=? AND mine.person_id=? AND theirs.user_id IN (
			SELECT b.user_id FROM group_members a
			JOIN group_members b ON b.group_id=a.group_id
			JOIN user_groups g ON g.id=a.group_id AND g.builtin=0
			WHERE a.user_id=?)`
	qa := []any{userID, personID, userID}
	if strings.TrimSpace(where) != "" {
		q += ` AND (` + where + `)`
		qa = append(qa, args...)
	}
	q += ` GROUP BY p.name, u.id ORDER BY n DESC, p.name LIMIT 5`
	rows, err := s.DB.R.QueryContext(ctx, q, qa...)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := []NameSuggestion{}
	for rows.Next() {
		var n NameSuggestion
		if err := rows.Scan(&n.Name, &n.By, &n.Faces); err != nil {
			return nil, err
		}
		out = append(out, n)
	}
	return out, rows.Err()
}
