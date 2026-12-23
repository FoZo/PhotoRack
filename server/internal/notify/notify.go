// Package notify tells the administrator about security events over e-mail, ntfy, Pushover or a
// webhook. It is off until an administrator turns it on. Delivery happens in the background: a
// slow or broken channel never delays the request that caused the event.
package notify

import (
	"context"
	"errors"
	"log/slog"
	"sync"
	"time"
)

// Event groups an administrator can switch on and off.
const (
	GroupNewLogin  = "newLogin"  // sign-in from a new device or address
	GroupSessionIP = "sessionIp" // an open web session used from a new address
	GroupFailures  = "failures"  // wrong passwords or codes, locked sign-ins (summarised)
	GroupAccount   = "account"   // password, 2FA, administrator and full-access changes
	GroupLogin     = "login"     // every sign-in
	GroupLinks     = "links"     // public links created and downloaded through
	GroupBackup    = "backup"    // a scheduled backup failed
)

// DefaultEvents is the selection of a new configuration.
func DefaultEvents() map[string]bool {
	return map[string]bool{GroupNewLogin: true, GroupSessionIP: true, GroupFailures: true, GroupAccount: true, GroupLogin: false, GroupLinks: false, GroupBackup: true}
}

// Channel kinds.
const (
	KindEmail    = "email"
	KindNtfy     = "ntfy"
	KindPushover = "pushover"
	KindWebhook  = "webhook"
)

// MaxChannels bounds the number of configured channels.
const MaxChannels = 10

// Channel is one destination. Only the fields of its kind are used.
type Channel struct {
	ID      string `json:"id"`
	Kind    string `json:"kind"`
	Enabled bool   `json:"enabled"`

	URL    string `json:"url,omitempty"`    // ntfy topic address; webhook address (may hold {title}, {message}, ...)
	Method string `json:"method,omitempty"` // webhook: POST (JSON body) or GET
	Header string `json:"header,omitempty"` // webhook: one extra "Name: value" header; secret

	Token string `json:"token,omitempty"` // ntfy access token or Pushover application token; secret
	User  string `json:"user,omitempty"`  // Pushover user or group key

	Host     string `json:"host,omitempty"` // SMTP
	Port     int    `json:"port,omitempty"`
	Security string `json:"security,omitempty"` // starttls, tls or none
	Username string `json:"username,omitempty"`
	Password string `json:"password,omitempty"` // secret
	From     string `json:"from,omitempty"`
	To       string `json:"to,omitempty"` // comma separated
}

// Config is the stored configuration.
type Config struct {
	Enabled  bool            `json:"enabled"`
	Lang     string          `json:"lang"` // bg or en
	Events   map[string]bool `json:"events"`
	Channels []Channel       `json:"channels"`
}

// Event is something worth telling. It carries no file or folder names.
type Event struct {
	Group  string
	Action string // audit action, or one of the Action constants of render.go
	User   string
	Target string // account concerned, when it is not User
	IP     string
	Device string
	Time   time.Time

	// summary of failures only
	Count   int
	IPs     int
	Users   []string
	Unknown bool // names that are not accounts were tried as well
	Blocked bool
}

// Status is the last outcome of a channel since the server started.
type Status struct {
	LastSentAt time.Time
	LastError  string
	ErrorAt    time.Time
}

type job struct {
	cfg Config
	ev  Event
}

// Service sends events. The zero value is not usable; see New.
type Service struct {
	log   *slog.Logger
	queue chan job
	quit  chan struct{}

	mu     sync.Mutex
	cfg    Config
	status map[string]Status
	tokens float64 // rate limit: at most burst at once, then perHour
	at     time.Time

	fail failures

	retry []time.Duration // waits between attempts; shortened by tests
}

const (
	burst   = 20
	perHour = 60
)

// New starts the delivery worker; it stops when quit is closed.
func New(log *slog.Logger, quit chan struct{}) *Service {
	s := &Service{log: log, queue: make(chan job, 64), quit: quit, status: map[string]Status{}, tokens: burst, at: time.Now(),
		cfg: Config{Lang: "bg", Events: DefaultEvents()}, retry: []time.Duration{3 * time.Second, 15 * time.Second}}
	s.fail.init()
	go s.run()
	return s
}

// SetConfig replaces the configuration.
func (s *Service) SetConfig(c Config) {
	s.mu.Lock()
	s.cfg = c
	s.mu.Unlock()
}

// Config returns the current configuration including secrets.
func (s *Service) Config() Config {
	s.mu.Lock()
	defer s.mu.Unlock()
	return s.cfg
}

// ChannelStatus returns the last outcome per channel id.
func (s *Service) ChannelStatus(id string) Status {
	s.mu.Lock()
	defer s.mu.Unlock()
	return s.status[id]
}

// Wants reports whether events of the group are sent at all.
func (s *Service) Wants(group string) bool { return wants(s.Config(), group) }

func wants(c Config, group string) bool {
	on, known := c.Events[group]
	if !known && group == GroupBackup {
		on = true // settings stored before this group existed
	}
	if !c.Enabled || !on {
		return false
	}
	for _, ch := range c.Channels {
		if ch.Enabled {
			return true
		}
	}
	return false
}

// Send queues an event if its group is switched on. It never blocks.
func (s *Service) Send(ev Event) { s.SendWith(s.Config(), ev) }

// SendWith is Send with an explicit configuration: a change of the notification settings is
// announced through the channels that were configured before it.
func (s *Service) SendWith(c Config, ev Event) {
	if !wants(c, ev.Group) {
		return
	}
	if ev.Time.IsZero() {
		ev.Time = time.Now()
	}
	if !s.take() {
		s.log.Warn("notification dropped: too many in a short time", "event", ev.Action)
		return
	}
	select {
	case s.queue <- job{c, ev}:
	default:
		s.log.Warn("notification dropped: queue full", "event", ev.Action)
	}
}

func (s *Service) take() bool {
	s.mu.Lock()
	defer s.mu.Unlock()
	now := time.Now()
	s.tokens = min(burst, s.tokens+now.Sub(s.at).Hours()*perHour)
	s.at = now
	if s.tokens < 1 {
		return false
	}
	s.tokens--
	return true
}

func (s *Service) run() {
	for {
		select {
		case <-s.quit:
			return
		case j := <-s.queue:
			m := Render(j.cfg.Lang, j.ev)
			var wg sync.WaitGroup
			for _, ch := range j.cfg.Channels {
				if !ch.Enabled {
					continue
				}
				wg.Add(1)
				go func() {
					defer wg.Done()
					s.deliver(ch, m)
				}()
			}
			wg.Wait()
		}
	}
}

func (s *Service) deliver(ch Channel, m Message) {
	var err error
	for i := 0; ; i++ {
		ctx, cancel := context.WithTimeout(context.Background(), sendTimeout)
		err = send(ctx, ch, m)
		cancel()
		var perm *permanentError
		if err == nil || errors.As(err, &perm) || i >= len(s.retry) {
			break
		}
		select {
		case <-s.quit:
			return
		case <-time.After(s.retry[i]):
		}
	}
	s.record(ch.ID, err)
	if err != nil {
		s.log.Warn("notification failed", "channel", ch.Kind, "err", err)
	}
}

func (s *Service) record(id string, err error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	st := s.status[id]
	if err != nil {
		st.LastError, st.ErrorAt = err.Error(), time.Now()
	} else {
		st.LastError, st.LastSentAt = "", time.Now()
	}
	s.status[id] = st
}

// Test sends a test message through one channel right away and returns the outcome. The error
// text never contains the address or a secret.
func (s *Service) Test(ctx context.Context, lang string, ch Channel) error {
	ctx, cancel := context.WithTimeout(ctx, sendTimeout)
	defer cancel()
	err := send(ctx, ch, Render(lang, Event{Action: ActionTest, Time: time.Now()}))
	s.record(ch.ID, err)
	return err
}
