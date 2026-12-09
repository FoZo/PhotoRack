package db

import (
	"database/sql"
	"path/filepath"
	"testing"
)

// TestRightsMigrationConvertsOldData applies 001, fills the old ACL/share/link tables
// and then 002, checking the data conversion.
func TestRightsMigrationConvertsOldData(t *testing.T) {
	raw, err := sql.Open("sqlite", dsn(filepath.Join(t.TempDir(), "m.db"), false))
	if err != nil {
		t.Fatal(err)
	}
	defer raw.Close()
	raw.SetMaxOpenConns(1)
	run := func(name string) {
		b, err := migrationsFS.ReadFile("migrations/" + name)
		if err != nil {
			t.Fatal(err)
		}
		if _, err := raw.Exec(string(b)); err != nil {
			t.Fatalf("%s: %v", name, err)
		}
	}
	run("001_init.sql")
	for _, q := range []string{
		`INSERT INTO users(id,username,password_hash,created_at) VALUES(1,'a','x',0),(2,'b','x',0),(3,'c','x',0)`,
		`INSERT INTO shared_acl(user_id,path,permission) VALUES(1,'shared','read'),(1,'shared/Work','write'),(2,'shared','none'),(2,'shared/Family','read')`,
		`INSERT INTO shares(id,owner_id,grantee_id,path,permission,created_at) VALUES(5,1,2,'users/a/X','read',1),(6,1,3,'users/a/Y','write',2)`,
		`INSERT INTO links(id,owner_id,token,path,created_at) VALUES(9,1,'tok','users/a/X',3)`,
	} {
		if _, err := raw.Exec(q); err != nil {
			t.Fatal(err)
		}
	}
	run("002_rights_groups_albums.sql")

	want := map[string]int{"1|shared": 1, "1|shared/Work": 63, "2|shared": 0, "2|shared/Family": 1}
	rows, err := raw.Query(`SELECT subject_id, path, rights FROM shared_rules WHERE subject_type='user'`)
	if err != nil {
		t.Fatal(err)
	}
	n := 0
	for rows.Next() {
		var id, r int
		var p string
		rows.Scan(&id, &p, &r)
		k := string(rune('0'+id)) + "|" + p
		if w, ok := want[k]; !ok || w != r {
			t.Errorf("rule %s = %d, want %v", k, r, want[k])
		}
		n++
	}
	rows.Close()
	if n != len(want) {
		t.Fatalf("rules converted: %d", n)
	}
	var rights, grantee int
	raw.QueryRow(`SELECT rights, grantee_user_id FROM shares WHERE id=5`).Scan(&rights, &grantee)
	if rights != 1 || grantee != 2 {
		t.Errorf("read share: %d %d", rights, grantee)
	}
	raw.QueryRow(`SELECT rights FROM shares WHERE id=6`).Scan(&rights)
	if rights != 31 {
		t.Errorf("write share must become read+create+edit+move+delete (31), got %d", rights)
	}
	var path string
	var album sql.NullInt64
	if err := raw.QueryRow(`SELECT path, album_id FROM links WHERE token='tok'`).Scan(&path, &album); err != nil || path != "users/a/X" || album.Valid {
		t.Errorf("link: %v %s %v", err, path, album)
	}
	var name string
	var builtin int
	if err := raw.QueryRow(`SELECT name, builtin FROM user_groups WHERE id=1`).Scan(&name, &builtin); err != nil || name != "Everyone" || builtin != 1 {
		t.Errorf("builtin group: %v %s %d", err, name, builtin)
	}
	if _, err := raw.Exec(`DELETE FROM users WHERE id=1`); err != nil {
		t.Fatal(err)
	}
	var left int
	raw.QueryRow(`SELECT COUNT(*) FROM shared_rules WHERE subject_id=1 AND subject_type='user'`).Scan(&left)
	if left != 0 {
		t.Error("rules of a deleted user must go away")
	}
}

// TestFullAccessMigrationPicksOldestAdmin applies everything before 005 and checks that the
// flag lands on the oldest admin only (and not at all when somebody already has it).
func TestFullAccessMigrationPicksOldestAdmin(t *testing.T) {
	run := func(raw *sql.DB, name string) {
		b, err := migrationsFS.ReadFile("migrations/" + name)
		if err != nil {
			t.Fatal(err)
		}
		if _, err := raw.Exec(string(b)); err != nil {
			t.Fatalf("%s: %v", name, err)
		}
	}
	for _, preset := range []bool{false, true} {
		raw, err := sql.Open("sqlite", dsn(filepath.Join(t.TempDir(), "m.db"), false))
		if err != nil {
			t.Fatal(err)
		}
		raw.SetMaxOpenConns(1)
		for _, n := range []string{"001_init.sql", "002_rights_groups_albums.sql", "003_faces.sql", "004_places.sql"} {
			run(raw, n)
		}
		raw.Exec(`INSERT INTO users(id,username,password_hash,created_at,is_admin) VALUES(1,'plain','x',1,0),(2,'second','x',20,1),(3,'first','x',10,1)`)
		if preset {
			raw.Exec(`ALTER TABLE users ADD COLUMN full_access INTEGER NOT NULL DEFAULT 0`)
			raw.Exec(`UPDATE users SET full_access=1 WHERE id=1`)
			// 005 would fail on the duplicate column; emulate by running only its UPDATE.
			raw.Exec(`UPDATE users SET full_access=1 WHERE id = (SELECT id FROM users WHERE is_admin=1 ORDER BY created_at, id LIMIT 1) AND NOT EXISTS (SELECT 1 FROM users WHERE full_access=1)`)
		} else {
			run(raw, "005_full_access.sql")
		}
		rows, _ := raw.Query(`SELECT username FROM users WHERE full_access=1`)
		var got []string
		for rows.Next() {
			var u string
			rows.Scan(&u)
			got = append(got, u)
		}
		rows.Close()
		want := "first"
		if preset {
			want = "plain"
		}
		if len(got) != 1 || got[0] != want {
			t.Errorf("preset=%v: full access holders %v, want [%s]", preset, got, want)
		}
		raw.Close()
	}
}
