// Package storage checks that the photo library and the state directory live on persistent,
// writable storage and that the mounted library is the one this installation was created
// with (identity markers), so a missing volume can never be mistaken for an empty library.
package storage

import (
	"bufio"
	"io"
	"os"
	"path/filepath"
	"strconv"
	"strings"
)

// Mount is one line of /proc/self/mountinfo.
type Mount struct {
	ID         int
	Parent     int
	Root       string // the directory of the source filesystem that is mounted here ("/" unless a bind of a subdirectory)
	MountPoint string
	Options    string
	FSType     string
	Source     string
	ReadOnly   bool
}

// unescape decodes the octal escapes (\040 for a space, ...) of mountinfo fields.
func unescape(s string) string {
	if !strings.Contains(s, `\`) {
		return s
	}
	var b strings.Builder
	for i := 0; i < len(s); i++ {
		if s[i] == '\\' && i+4 <= len(s) {
			if n, err := strconv.ParseUint(s[i+1:i+4], 8, 8); err == nil {
				b.WriteByte(byte(n))
				i += 3
				continue
			}
		}
		b.WriteByte(s[i])
	}
	return b.String()
}

// ParseMountInfo parses the content of /proc/self/mountinfo. Malformed lines are skipped.
func ParseMountInfo(r io.Reader) []Mount {
	var out []Mount
	sc := bufio.NewScanner(r)
	sc.Buffer(make([]byte, 0, 64<<10), 1<<20)
	for sc.Scan() {
		f := strings.Fields(sc.Text())
		// id parent major:minor root mountpoint options [optional fields...] - fstype source superopts
		sep := -1
		for i := 6; i < len(f); i++ {
			if f[i] == "-" {
				sep = i
				break
			}
		}
		if len(f) < 7 || sep < 0 || sep+2 >= len(f) {
			continue
		}
		id, e1 := strconv.Atoi(f[0])
		parent, e2 := strconv.Atoi(f[1])
		if e1 != nil || e2 != nil {
			continue
		}
		m := Mount{ID: id, Parent: parent, Root: unescape(f[3]), MountPoint: unescape(f[4]), Options: f[5],
			FSType: f[sep+1], Source: unescape(f[sep+2])}
		for _, o := range strings.Split(f[5], ",") {
			if o == "ro" {
				m.ReadOnly = true
			}
		}
		if sep+3 < len(f) { // super options: "ro" there also makes the filesystem read-only
			for _, o := range strings.Split(f[sep+3], ",") {
				if o == "ro" {
					m.ReadOnly = true
				}
			}
		}
		out = append(out, m)
	}
	return out
}

// within reports whether path is mp or below it.
func within(path, mp string) bool {
	if mp == "/" {
		return true
	}
	return path == mp || strings.HasPrefix(path, mp+"/")
}

// FindMount returns the mount that contains path: the longest matching mount point; among
// several mounts stacked on the same mount point the last one (the visible one).
func FindMount(mounts []Mount, path string) *Mount {
	path = filepath.Clean(path)
	var best *Mount
	for i := range mounts {
		m := &mounts[i]
		if !within(path, m.MountPoint) {
			continue
		}
		if best == nil || len(m.MountPoint) >= len(best.MountPoint) {
			best = m
		}
	}
	return best
}

func readMountInfo(path string) ([]Mount, error) {
	f, err := os.Open(path)
	if err != nil {
		return nil, err
	}
	defer f.Close()
	return ParseMountInfo(f), nil
}

// InContainer reports whether the process very likely runs inside a container.
func InContainer() bool {
	return inContainer("/.dockerenv", "/run/.containerenv", "/proc/1/cgroup")
}

func inContainer(dockerenv, containerenv, cgroup string) bool {
	for _, p := range []string{dockerenv, containerenv} {
		if _, err := os.Stat(p); err == nil {
			return true
		}
	}
	b, err := os.ReadFile(cgroup)
	if err != nil {
		return false
	}
	s := string(b)
	for _, k := range []string{"docker", "kubepods", "containerd", "libpod", "lxc", "crio"} {
		if strings.Contains(s, k) {
			return true
		}
	}
	return false
}

// Persistence verdicts.
const (
	Persistent    = "persistent"
	NotPersistent = "not_persistent"
	Unknown       = "unknown"
)

// classify decides whether data written below mount m survives a container re-creation or reboot.
func classify(m *Mount, container bool) (verdict, reason string) {
	if m == nil {
		return Unknown, ""
	}
	switch m.FSType {
	case "tmpfs", "ramfs":
		return NotPersistent, "tmpfs"
	case "overlay", "overlayfs", "aufs":
		if m.MountPoint == "/" && container {
			return NotPersistent, "container_root_overlay"
		}
	}
	return Persistent, ""
}
