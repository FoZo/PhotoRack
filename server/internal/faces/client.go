package faces

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net"
	"net/http"
	"strings"
	"sync"
	"time"
)

// DetectedFace is one face returned by the ML service (coordinates normalized 0..1).
type DetectedFace struct {
	Box       [4]float64 `json:"box"` // x, y, w, h
	Score     float64    `json:"score"`
	Landmarks []float64  `json:"landmarks"`
	Embedding []float32  `json:"embedding"`
}

// ErrCircuitOpen is returned while the circuit breaker rejects calls.
var ErrCircuitOpen = errors.New("ml service unavailable (circuit open)")

// PermanentError marks a rejection of this specific image (retrying cannot help).
type PermanentError struct {
	Status int
	Msg    string
}

func (e *PermanentError) Error() string {
	return fmt.Sprintf("ml service rejected image: %d %s", e.Status, e.Msg)
}

// Client talks to the ML service with timeouts, retries and a circuit breaker.
type Client struct {
	BaseURL string
	Token   string
	HTTP    *http.Client
	// Retries is the number of extra attempts for transient failures (default 2).
	Retries int
	// Backoff is the base wait between retries (default 500ms, doubled each time).
	Backoff time.Duration
	// MaxResponse bounds the response body (default 8 MiB).
	MaxResponse int64

	mu        sync.Mutex
	failures  int
	openUntil time.Time
	openFor   time.Duration
}

const (
	breakerThreshold = 5
	breakerMin       = 15 * time.Second
	breakerMax       = 5 * time.Minute
)

// NewClient builds a client for baseURL. Proxies are never used (internal service).
func NewClient(baseURL, token string) *Client {
	tr := &http.Transport{
		DialContext:           (&net.Dialer{Timeout: 5 * time.Second}).DialContext,
		ResponseHeaderTimeout: 90 * time.Second,
		MaxIdleConns:          4,
		IdleConnTimeout:       60 * time.Second,
	}
	return &Client{BaseURL: strings.TrimRight(baseURL, "/"), Token: token, HTTP: &http.Client{Transport: tr, Timeout: 2 * time.Minute},
		Retries: 2, Backoff: 500 * time.Millisecond, MaxResponse: 8 << 20}
}

func (c *Client) allow() error {
	c.mu.Lock()
	defer c.mu.Unlock()
	if time.Now().Before(c.openUntil) {
		return ErrCircuitOpen
	}
	return nil // closed, or half-open (the next call is the probe)
}

func (c *Client) record(ok bool) {
	c.mu.Lock()
	defer c.mu.Unlock()
	if ok {
		c.failures, c.openFor, c.openUntil = 0, 0, time.Time{}
		return
	}
	c.failures++
	if c.failures >= breakerThreshold {
		if c.openFor == 0 {
			c.openFor = breakerMin
		} else if c.openFor *= 2; c.openFor > breakerMax {
			c.openFor = breakerMax
		}
		c.openUntil = time.Now().Add(c.openFor)
	}
}

// Open reports whether the breaker is currently rejecting calls.
func (c *Client) Open() bool { return c.allow() != nil }

// Detect sends one image (JPEG or WebP bytes) and returns its faces and the recognition
// model that made their embeddings (see Models).
func (c *Client) Detect(ctx context.Context, img []byte) ([]DetectedFace, string, error) {
	if err := c.allow(); err != nil {
		return nil, "", err
	}
	var lastErr error
	wait := c.Backoff
	for attempt := 0; attempt <= c.Retries; attempt++ {
		if attempt > 0 {
			select {
			case <-ctx.Done():
				return nil, "", ctx.Err()
			case <-time.After(wait):
			}
			wait *= 2
		}
		out, model, retry, err := c.detectOnce(ctx, img)
		if err == nil {
			c.record(true)
			return out, model, nil
		}
		var perm *PermanentError
		if errors.As(err, &perm) {
			// The service answered; the image is the problem. Not a health signal.
			c.record(true)
			return nil, "", err
		}
		if ctx.Err() != nil {
			return nil, "", ctx.Err()
		}
		lastErr = err
		if !retry {
			break
		}
	}
	c.record(false)
	return nil, "", lastErr
}

func (c *Client) detectOnce(ctx context.Context, img []byte) ([]DetectedFace, string, bool, error) {
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, c.BaseURL+"/v1/faces", bytes.NewReader(img))
	if err != nil {
		return nil, "", false, err
	}
	req.Header.Set("X-PhotoRack-ML-Token", c.Token)
	req.Header.Set("Content-Type", "application/octet-stream")
	resp, err := c.HTTP.Do(req)
	if err != nil {
		return nil, "", true, err
	}
	defer resp.Body.Close()
	limit := c.MaxResponse
	if limit <= 0 {
		limit = 8 << 20
	}
	body, err := io.ReadAll(io.LimitReader(resp.Body, limit+1))
	if err != nil {
		return nil, "", true, err
	}
	if int64(len(body)) > limit {
		return nil, "", false, errors.New("ml response too large")
	}
	switch {
	case resp.StatusCode == 200:
	case resp.StatusCode == 429 || resp.StatusCode == 503 || resp.StatusCode >= 500:
		return nil, "", true, fmt.Errorf("ml service: HTTP %d", resp.StatusCode)
	case resp.StatusCode == 401:
		return nil, "", false, errors.New("ml service: token rejected (check PHOTORACK_ML_TOKEN)")
	default:
		return nil, "", false, &PermanentError{Status: resp.StatusCode, Msg: shortMsg(body)}
	}
	var parsed struct {
		Faces []DetectedFace `json:"faces"`
		Model string         `json:"model"`
	}
	if err := json.Unmarshal(body, &parsed); err != nil {
		return nil, "", false, fmt.Errorf("ml response: %w", err)
	}
	model := modelName(parsed.Model)
	dim, ok := Models[model]
	if !ok {
		return nil, "", false, fmt.Errorf("ml service: unknown face model %q", parsed.Model)
	}
	out := parsed.Faces[:0]
	for _, f := range parsed.Faces {
		if len(f.Embedding) != dim || !validBox(f.Box) {
			continue
		}
		f.Embedding = normalize(f.Embedding)
		out = append(out, f)
	}
	return out, model, false, nil
}

// Models maps the recognition models the ML service may use to their embedding sizes.
// Embeddings of different models cannot be compared.
var Models = map[string]int{"sface": 128, "arcface": 512}

// modelName: ML services older than the model choice name none and use SFace.
func modelName(m string) string {
	if m == "" {
		return "sface"
	}
	return m
}

func validBox(b [4]float64) bool {
	for _, v := range b {
		if v != v || v < 0 || v > 1.0001 {
			return false
		}
	}
	return b[2] > 0 && b[3] > 0
}

func shortMsg(b []byte) string {
	var e struct {
		Error string `json:"error"`
	}
	if json.Unmarshal(b, &e) == nil && e.Error != "" {
		return e.Error
	}
	return ""
}

// Health checks GET /healthz: whether the service answers, and its recognition model.
func (c *Client) Health(ctx context.Context) (ok bool, model string) {
	ctx, cancel := context.WithTimeout(ctx, 3*time.Second)
	defer cancel()
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, c.BaseURL+"/healthz", nil)
	if err != nil {
		return false, ""
	}
	resp, err := c.HTTP.Do(req)
	if err != nil {
		return false, ""
	}
	defer resp.Body.Close()
	var h struct {
		Model string `json:"model"`
	}
	body, _ := io.ReadAll(io.LimitReader(resp.Body, 4096))
	if resp.StatusCode != 200 {
		return false, ""
	}
	json.Unmarshal(body, &h)
	m := modelName(h.Model)
	if _, known := Models[m]; !known {
		return true, ""
	}
	return true, m
}
