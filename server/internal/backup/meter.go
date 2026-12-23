package backup

import "time"

// meterWindow is how far back the speed looks. restic reports large steps with pauses between them,
// above all with a speed limit, so a shorter one jumps up and down.
const meterWindow = 30 * time.Second

// meter turns progress reports into a speed.
type meter struct {
	done, total int64
	samples     []sample
}

type sample struct {
	at   time.Time
	done int64
}

func (m *meter) add(now time.Time, done, total int64) {
	m.done, m.total = done, total
	if n := len(m.samples); n > 0 && now.Sub(m.samples[n-1].at) < 500*time.Millisecond {
		return
	}
	m.samples = append(m.samples, sample{now, done})
	for len(m.samples) > 2 && now.Sub(m.samples[1].at) >= meterWindow {
		m.samples = m.samples[1:]
	}
}

// speed is in bytes per second; 0 when it is too early to tell.
func (m *meter) speed(now time.Time) int64 {
	if len(m.samples) < 2 {
		return 0
	}
	first := m.samples[0]
	d := now.Sub(first.at).Seconds()
	if d < 2 {
		return 0
	}
	return int64(float64(max(0, m.done-first.done)) / d)
}
