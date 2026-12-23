package backup

import (
	"io"
	"log/slog"
	"os"
	"path/filepath"
	"testing"
	"time"
)

func TestNextRun(t *testing.T) {
	sofia, err := time.LoadLocation("Europe/Sofia")
	if err != nil {
		t.Skip("no time zone data")
	}
	at := func(s string) time.Time {
		v, err := time.ParseInLocation("2006-01-02 15:04", s, sofia)
		if err != nil {
			t.Fatal(err)
		}
		return v
	}
	for _, c := range []struct {
		at         string
		weekday    int
		from, want string
	}{
		{"03:00", -1, "2026-12-23 02:59", "2026-12-23 03:00"},
		{"03:00", -1, "2026-12-23 03:00", "2026-12-24 03:00"},
		{"23:30", -1, "2026-12-31 23:45", "2027-01-01 23:30"},
		{"02:00", 0, "2026-12-23 12:00", "2026-12-27 02:00"},  // Sunday
		{"02:00", 3, "2026-12-23 12:00", "2026-12-30 02:00"},  // the same weekday, already past
		{"12:00", -1, "2026-10-24 13:00", "2026-10-25 12:00"}, // the clocks go back that night
	} {
		task := &Task{At: c.at, Weekday: c.weekday}
		if got := task.NextRun(at(c.from)); !got.Equal(at(c.want)) {
			t.Errorf("%s weekday %d from %s: %s, want %s", c.at, c.weekday, c.from, got, c.want)
		}
	}
}

func TestMessage(t *testing.T) {
	for in, want := range map[string]string{
		"": "",
		"noise\nFatal: unable to open config file\n":                                                  "unable to open config file",
		`{"message_type":"exit_error","code":1,"message":"Fatal: no space left"}`:                     "no space left",
		"subprocess photorack: error: the key has changed\nFatal: unable to start the sftp session\n": "the key has changed",
	} {
		if got := message(in); got != want {
			t.Errorf("%q: %q, want %q", in, got, want)
		}
	}
}

// Whatever step of ApplyPending the server died after, the next start finishes the job.
func TestApplyPendingAfterCrash(t *testing.T) {
	log := slog.New(slog.NewTextHandler(io.Discard, nil))
	write := func(p, s string) {
		os.MkdirAll(filepath.Dir(p), 0o700)
		if err := os.WriteFile(p, []byte(s), 0o600); err != nil {
			t.Fatal(err)
		}
	}
	for name, crash := range map[string]func(dir string){
		"none":               func(string) {},
		"old database moved": func(d string) { os.Rename(filepath.Join(d, "p.db"), filepath.Join(d, "backups", "x.db")) },
		"new one in place": func(d string) {
			os.Rename(filepath.Join(d, "restore-pending", stageDB), filepath.Join(d, "p.db"))
			os.Remove(filepath.Join(d, "p.db-wal"))
		},
	} {
		d := t.TempDir()
		os.MkdirAll(filepath.Join(d, "backups"), 0o700)
		write(filepath.Join(d, "p.db"), "old")
		write(filepath.Join(d, "p.db-wal"), "old log")
		write(filepath.Join(d, "secret.key"), "old key")
		write(filepath.Join(d, "restore-pending", stageDB), "new")
		write(filepath.Join(d, "restore-pending", stageKey), "new key")
		write(filepath.Join(d, "restore-pending", "ready"), "1")
		crash(d)
		if err := ApplyPending(d, "p.db", log); err != nil {
			t.Fatal(name, err)
		}
		for f, want := range map[string]string{"p.db": "new", "secret.key": "new key"} {
			if b, _ := os.ReadFile(filepath.Join(d, f)); string(b) != want {
				t.Errorf("%s: %s is %q", name, f, b)
			}
		}
		if fileExists(filepath.Join(d, "p.db-wal")) || fileExists(filepath.Join(d, "restore-pending")) {
			t.Errorf("%s: leftovers", name)
		}
	}
	// Not finished being prepared: thrown away.
	d := t.TempDir()
	write(filepath.Join(d, "p.db"), "old")
	write(filepath.Join(d, "restore-pending", stageDB), "half")
	if err := ApplyPending(d, "p.db", log); err != nil {
		t.Fatal(err)
	}
	if b, _ := os.ReadFile(filepath.Join(d, "p.db")); string(b) != "old" || fileExists(filepath.Join(d, "restore-pending")) {
		t.Error("an unfinished restore was used")
	}
}

func TestMeter(t *testing.T) {
	var m meter
	t0 := time.Unix(1000, 0)
	m.add(t0, 0, 1000)
	if v := m.speed(t0.Add(time.Second)); v != 0 {
		t.Errorf("too early: %d", v)
	}
	for i := 1; i <= 60; i++ { // 10 a second, then 20 a second
		done := int64(i * 10)
		if i > 30 {
			done = int64(300 + (i-30)*20)
		}
		m.add(t0.Add(time.Duration(i)*time.Second), done, 1000)
	}
	if v := m.speed(t0.Add(60 * time.Second)); v != 20 {
		t.Errorf("speed %d, want 20: only the last 30 seconds count", v)
	}
	if v := m.speed(t0.Add(90 * time.Second)); v != 10 {
		t.Errorf("speed %d, want 10: a standstill shows", v)
	}
	if len(m.samples) > 32 {
		t.Errorf("%d samples kept", len(m.samples))
	}
}
