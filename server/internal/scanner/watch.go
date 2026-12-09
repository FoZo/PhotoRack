package scanner

import (
	"context"
	"errors"
	"os"
	"path/filepath"
	"strings"
	"sync"
	"syscall"
	"time"

	"github.com/fsnotify/fsnotify"
)

const debounce = 2 * time.Second
const maxDebounce = 30 * time.Second

type pending struct {
	timer *time.Timer
	first time.Time
}

type watcher struct {
	s       *Scanner
	fw      *fsnotify.Watcher
	mu      sync.Mutex
	watched map[string]bool
	timers  map[string]*pending
	queue   chan string
	warned  bool
}

// StartWatcher starts the recursive fsnotify watcher.
func (s *Scanner) StartWatcher(ctx context.Context) error {
	fw, err := fsnotify.NewWatcher()
	if err != nil {
		return err
	}
	w := &watcher{s: s, fw: fw, watched: map[string]bool{}, timers: map[string]*pending{}, queue: make(chan string, 4096)}
	s.w = w
	w.addDir("users")
	for _, root := range s.Roots(ctx) {
		w.addTree(root)
	}
	go w.events(ctx)
	go w.worker(ctx)
	return nil
}

// WatchTree adds watches for a directory created through the API.
func (s *Scanner) WatchTree(rel string) {
	if s.w != nil {
		s.w.addTree(rel)
	}
}

func (w *watcher) addDir(rel string) {
	w.mu.Lock()
	defer w.mu.Unlock()
	if w.watched[rel] {
		return
	}
	if err := w.fw.Add(w.s.abs(rel)); err != nil {
		if errors.Is(err, syscall.ENOSPC) && !w.warned {
			w.warned = true
			w.s.Log.Error("inotify watch limit reached; raise fs.inotify.max_user_watches on the host (see README). Falling back to periodic scans for the rest")
		} else if !errors.Is(err, os.ErrNotExist) && !errors.Is(err, syscall.ENOSPC) {
			w.s.Log.Warn("cannot watch directory", "dir", rel, "err", err)
		}
		return
	}
	w.watched[rel] = true
}

func (w *watcher) addTree(rel string) {
	w.addDir(rel)
	dl, err := w.s.listDir(rel)
	if err != nil {
		return
	}
	for _, d := range dl.dirs {
		w.addTree(rel + "/" + d)
	}
}

func (w *watcher) dropPrefix(rel string) {
	w.mu.Lock()
	defer w.mu.Unlock()
	for k := range w.watched {
		if k == rel || strings.HasPrefix(k, rel+"/") {
			w.fw.Remove(w.s.abs(k))
			delete(w.watched, k)
		}
	}
}

func (w *watcher) isWatched(rel string) bool {
	w.mu.Lock()
	defer w.mu.Unlock()
	return w.watched[rel]
}

func (w *watcher) schedule(rel string, delay time.Duration) {
	w.mu.Lock()
	defer w.mu.Unlock()
	p, ok := w.timers[rel]
	if ok {
		if time.Since(p.first) > maxDebounce {
			return // already due soon enough; let the pending timer fire
		}
		p.timer.Reset(delay)
		return
	}
	p = &pending{first: time.Now()}
	p.timer = time.AfterFunc(delay, func() {
		w.mu.Lock()
		delete(w.timers, rel)
		w.mu.Unlock()
		select {
		case w.queue <- rel:
		default:
			w.s.Log.Warn("watcher queue overflow; a full scan will repair the index")
		}
	})
	w.timers[rel] = p
}

func (w *watcher) relOf(abs string) (string, bool) {
	rel, err := filepath.Rel(w.s.Root, abs)
	if err != nil || rel == "." || strings.HasPrefix(rel, "..") {
		return "", false
	}
	rel = filepath.ToSlash(rel)
	for _, c := range strings.Split(rel, "/") {
		if !validEntryName(c) {
			return "", false
		}
	}
	return rel, true
}

func (w *watcher) events(ctx context.Context) {
	defer w.fw.Close()
	for {
		select {
		case <-ctx.Done():
			return
		case err := <-w.fw.Errors:
			if err != nil {
				w.s.Log.Warn("watcher error", "err", err)
			}
		case ev := <-w.fw.Events:
			rel, ok := w.relOf(ev.Name)
			if !ok {
				continue
			}
			parent := ""
			if i := strings.LastIndexByte(rel, '/'); i >= 0 {
				parent = rel[:i]
			}
			switch {
			case ev.Has(fsnotify.Create):
				if st, err := os.Lstat(ev.Name); err == nil && st.IsDir() {
					w.schedule(rel, debounce)
				}
				w.schedule(parent, debounce)
			case ev.Has(fsnotify.Remove) || ev.Has(fsnotify.Rename):
				if w.isWatched(rel) {
					w.dropPrefix(rel)
					w.schedule(rel, debounce)
				}
				w.schedule(parent, debounce)
			case ev.Has(fsnotify.Write):
				w.schedule(parent, debounce)
			}
		}
	}
}

func (w *watcher) worker(ctx context.Context) {
	for {
		select {
		case <-ctx.Done():
			return
		case rel := <-w.queue:
			w.process(ctx, rel)
		}
	}
}

func (w *watcher) process(ctx context.Context, rel string) {
	s := w.s
	if rel == "" {
		return
	}
	st, err := os.Lstat(s.abs(rel))
	if err != nil {
		if os.IsNotExist(err) {
			w.dropPrefix(rel)
			if s.indexable(ctx, rel) {
				if err := s.removePrefix(ctx, rel); err != nil {
					s.Log.Warn("watcher: remove failed", "dir", rel, "err", err)
				}
			}
		}
		return
	}
	if !st.IsDir() {
		return
	}
	if !w.isWatched(rel) {
		if rel != "users" && !s.indexable(ctx, rel) {
			return
		}
		w.addTree(rel)
		if err := s.SyncTree(ctx, rel, false); err != nil && ctx.Err() == nil {
			s.Log.Warn("watcher: tree sync failed", "dir", rel, "err", err)
		}
		return
	}
	retry, err := s.SyncDir(ctx, rel, false)
	if err != nil && ctx.Err() == nil {
		s.Log.Warn("watcher: sync failed", "dir", rel, "err", err)
	}
	if dl, err := s.listDir(rel); err == nil {
		for _, d := range dl.dirs {
			child := rel + "/" + d
			if !w.isWatched(child) && (rel != "users" || s.indexable(ctx, child)) {
				w.schedule(child, 100*time.Millisecond)
			}
		}
	}
	if retry {
		w.schedule(rel, 3*time.Second)
	}
}
