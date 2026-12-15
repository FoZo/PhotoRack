package api

import (
	"context"
	"encoding/json"
	"fmt"
	"net/http"
	"os"
	"runtime"
	"strconv"
	"strings"
	"time"

	"photorack/internal/load"
)

// kvProcessing holds the background processing limits an administrator set (load.Settings).
const kvProcessing = "processing_settings"

// initProcessing puts the stored processing limits in effect.
func (s *Server) initProcessing() {
	if s.Load == nil {
		s.Load = load.New(load.Defaults(s.Cfg.Workers))
	}
	if s.DB == nil {
		return
	}
	var raw string
	if s.DB.R.QueryRowContext(context.Background(), `SELECT value FROM kv WHERE key=?`, kvProcessing).Scan(&raw) != nil || raw == "" {
		return
	}
	st := load.Defaults(s.Cfg.Workers)
	if err := json.Unmarshal([]byte(raw), &st); err != nil {
		s.Log.Error("processing settings unreadable, using the defaults", "err", err)
		return
	}
	st.Workers = min(max(1, st.Workers), load.MaxWorkers()) // the machine may have fewer CPUs now
	if v, err := load.Validate(st); err == nil {
		s.Load.Set(v)
	} else {
		s.Log.Error("processing settings invalid, using the defaults", "err", err)
	}
}

func (s *Server) adminProcessingGet(w http.ResponseWriter, r *http.Request) error {
	st := s.Load.Get()
	now := time.Now()
	zone, _ := now.Zone()
	writeJSON(w, 200, map[string]any{
		"workers": st.Workers, "lowPriority": st.LowPriority, "mode": st.Mode, "from": st.From, "to": st.To,
		"maxWorkers": load.MaxWorkers(), "defaultWorkers": load.Defaults(s.Cfg.Workers).Workers,
		"cpuLimit": cgroupCPULimit(), "running": s.Load.Allowed(),
		"serverTime": now.Format("15:04"), "timeZone": zone,
	})
	return nil
}

func (s *Server) adminProcessingPut(w http.ResponseWriter, r *http.Request) error {
	var in load.Settings
	if err := decodeJSON(w, r, &in); err != nil {
		return err
	}
	st, err := load.Validate(in)
	if err != nil {
		return errBad(err.Error())
	}
	old := s.Load.Get()
	if st != old {
		b, _ := json.Marshal(st)
		if err := s.kvPut(r.Context(), kvProcessing, string(b)); err != nil {
			return err
		}
		s.Load.Set(st)
		rq := getReq(r)
		detail := fmt.Sprintf("workers=%d lowPriority=%t mode=%s", st.Workers, st.LowPriority, st.Mode)
		if st.Mode == load.ModeWindow {
			detail += " " + st.From + "-" + st.To
		}
		s.Audit.Log(rq.User.ID, rq.User.Username, rq.IP, "admin_processing", "", detail)
		if s.Jobs != nil {
			s.Jobs.Wake()
		}
		if s.Faces != nil {
			s.Faces.Wake()
		}
	}
	return s.adminProcessingGet(w, r)
}

// cgroupCPULimit returns the CPUs the container may use (docker --cpus, PHOTORACK_CPU_LIMIT),
// or 0 when there is no limit or it cannot be read.
func cgroupCPULimit() float64 {
	b, err := os.ReadFile("/sys/fs/cgroup/cpu.max") // cgroup v2: "<quota> <period>" or "max <period>"
	if err != nil {
		return 0
	}
	f := strings.Fields(string(b))
	if len(f) != 2 || f[0] == "max" {
		return 0
	}
	q, err1 := strconv.ParseFloat(f[0], 64)
	p, err2 := strconv.ParseFloat(f[1], 64)
	if err1 != nil || err2 != nil || p <= 0 {
		return 0
	}
	return min(q/p, float64(runtime.NumCPU()))
}
