package load

import (
	"context"
	"testing"
	"time"
)

func TestValidate(t *testing.T) {
	ok := Settings{Workers: 1, Mode: ModeWindow, From: "1:00", To: "07:30"}
	got, err := Validate(ok)
	if err != nil || got.From != "01:00" || got.To != "07:30" {
		t.Fatalf("Validate(%+v) = %+v, %v", ok, got, err)
	}
	for _, bad := range []Settings{
		{Workers: 0, Mode: ModeAlways, From: "01:00", To: "02:00"},
		{Workers: MaxWorkers() + 1, Mode: ModeAlways, From: "01:00", To: "02:00"},
		{Workers: 1, Mode: "sometimes", From: "01:00", To: "02:00"},
		{Workers: 1, Mode: ModeAlways, From: "25:00", To: "02:00"},
		{Workers: 1, Mode: ModeAlways, From: "01:00", To: "2"},
		{Workers: 1, Mode: ModeWindow, From: "03:00", To: "03:00"},
	} {
		if _, err := Validate(bad); err == nil {
			t.Errorf("Validate(%+v) accepted", bad)
		}
	}
}

func TestAllowedAt(t *testing.T) {
	at := func(h, m int) time.Time { return time.Date(2026, 12, 15, h, m, 0, 0, time.UTC) }
	night := Settings{Mode: ModeWindow, From: "22:00", To: "06:00"}
	day := Settings{Mode: ModeWindow, From: "09:00", To: "17:30"}
	cases := []struct {
		s    Settings
		t    time.Time
		want bool
	}{
		{Settings{Mode: ModeAlways}, at(12, 0), true},
		{Settings{Mode: ModePaused}, at(12, 0), false},
		{night, at(23, 0), true}, {night, at(3, 0), true}, {night, at(6, 0), false}, {night, at(12, 0), false}, {night, at(22, 0), true},
		{day, at(9, 0), true}, {day, at(17, 29), true}, {day, at(17, 30), false}, {day, at(8, 59), false},
	}
	for _, c := range cases {
		if got := c.s.AllowedAt(c.t); got != c.want {
			t.Errorf("%+v at %s = %v, want %v", c.s, c.t.Format("15:04"), got, c.want)
		}
	}
}

func TestWaitWakesOnChange(t *testing.T) {
	g := New(Settings{Workers: 2, Mode: ModePaused, From: "01:00", To: "02:00"})
	if g.Allowed() {
		t.Fatal("paused but allowed")
	}
	done := make(chan bool)
	go func() { done <- g.Wait(context.Background()) }()
	select {
	case <-done:
		t.Fatal("Wait returned while paused")
	case <-time.After(50 * time.Millisecond):
	}
	g.Set(Settings{Workers: 2, Mode: ModeAlways, From: "01:00", To: "02:00"})
	select {
	case ok := <-done:
		if !ok {
			t.Fatal("Wait returned false")
		}
	case <-time.After(2 * time.Second):
		t.Fatal("Wait did not wake up after the change")
	}
	ctx, cancel := context.WithCancel(context.Background())
	g.Set(Settings{Workers: 2, Mode: ModePaused, From: "01:00", To: "02:00"})
	cancel()
	if g.Wait(ctx) {
		t.Fatal("Wait with a cancelled context returned true")
	}
}

func TestNice(t *testing.T) {
	g := New(Settings{Workers: 1, LowPriority: true, Mode: ModeAlways})
	ctx := context.Background()
	if NiceFor(ctx) != 0 || NiceFor(Background(ctx)) != Nice {
		t.Fatalf("NiceFor: %d %d", NiceFor(ctx), NiceFor(Background(ctx)))
	}
	g.Set(Settings{Workers: 1, LowPriority: false, Mode: ModeAlways})
	if NiceFor(Background(ctx)) != 0 {
		t.Fatal("low priority off but background work is niced")
	}
	var nilG *Governor
	if nilG.Workers() != 1 || !nilG.Allowed() || !nilG.Wait(ctx) {
		t.Fatal("a nil governor must allow one worker always")
	}
}
