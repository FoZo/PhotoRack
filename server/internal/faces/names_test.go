package faces

import (
	"math/rand"
	"testing"
)

func TestNameSuggestionsFromGroupMembers(t *testing.T) {
	e := newEnv(t)
	r := rand.New(rand.NewSource(31))
	a := randCenter(r)
	for i := 0; i < 3; i++ {
		e.addMedia(t, "pub", unit(r, a, 0.02)) // both users see these
	}
	u1, u2 := e.user[1], e.user[2]
	for _, uid := range []int64{u1, u2} {
		if err := e.svc.EnsureClustered(e.ctx, uid); err != nil {
			t.Fatal(err)
		}
	}
	p1, p2 := e.people(t, u1), e.people(t, u2)
	if len(p1) != 1 || len(p2) != 1 {
		t.Fatalf("people %+v %+v", p1, p2)
	}
	name := "Maria"
	if err := e.svc.PatchPerson(e.ctx, u2, p2[0].ID, &name, nil, nil); err != nil {
		t.Fatal(err)
	}
	cond, args, _ := e.svc.Access(e.ctx, u1)
	got := func() []NameSuggestion {
		n, err := e.svc.NameSuggestions(e.ctx, u1, p1[0].ID, cond, args)
		if err != nil {
			t.Fatal(err)
		}
		return n
	}
	// Not in a group together: nothing.
	if n := got(); len(n) != 0 {
		t.Fatalf("without a group: %+v", n)
	}
	// The built-in Everyone does not count.
	e.d.W.Exec(`INSERT INTO group_members(group_id,user_id) VALUES(1,?),(1,?)`, u1, u2)
	if n := got(); len(n) != 0 {
		t.Fatalf("Everyone: %+v", n)
	}
	res, _ := e.d.W.Exec(`INSERT INTO user_groups(name,builtin,created_at) VALUES('Family',0,1)`)
	gid, _ := res.LastInsertId()
	e.d.W.Exec(`INSERT INTO group_members(group_id,user_id) VALUES(?,?),(?,?)`, gid, u1, gid, u2)
	if n := got(); len(n) != 1 || n[0].Name != "Maria" || n[0].By != "u2" || n[0].Faces != 3 {
		t.Fatalf("in a group: %+v", n)
	}
	// Faces on media the user cannot read do not count.
	if n, _ := e.svc.NameSuggestions(e.ctx, u1, p1[0].ID, `m.dir='nothing'`, nil); len(n) != 0 {
		t.Fatalf("without access: %+v", n)
	}
}

func TestOnNewPeopleNotOnFirstPass(t *testing.T) {
	e := newEnv(t)
	got := map[int64]int{}
	e.svc.OnNewPeople = func(uid int64, n int) { got[uid] += n }
	r := rand.New(rand.NewSource(41))
	uid := e.user[1]
	for i := 0; i < 3; i++ {
		e.addMedia(t, "u1", unit(r, randCenter(r), 0.0)) // filler so the first pass has someone
	}
	a := randCenter(r)
	for i := 0; i < 3; i++ {
		e.addMedia(t, "u1", unit(r, a, 0.02))
	}
	if err := e.svc.EnsureClustered(e.ctx, uid); err != nil {
		t.Fatal(err)
	}
	if got[uid] != 0 {
		t.Fatalf("first pass notified %d", got[uid])
	}
	b := randCenter(r)
	for i := 0; i < 3; i++ {
		e.addMedia(t, "u1", unit(r, b, 0.02))
	}
	e.svc.MarkUserDirty(e.ctx, uid)
	if err := e.svc.EnsureClustered(e.ctx, uid); err != nil {
		t.Fatal(err)
	}
	if got[uid] != 1 {
		t.Fatalf("new person: %d", got[uid])
	}
}
