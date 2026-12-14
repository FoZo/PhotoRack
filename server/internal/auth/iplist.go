package auth

import (
	"context"
	"fmt"
	"net"
	"strings"
)

// ParseNet reads a single address or a CIDR range; nil when it is neither.
func ParseNet(v string) *net.IPNet {
	v = strings.TrimSpace(v)
	if !strings.Contains(v, "/") {
		ip := net.ParseIP(v)
		if ip == nil {
			return nil
		}
		if p4 := ip.To4(); p4 != nil {
			return &net.IPNet{IP: p4, Mask: net.CIDRMask(32, 32)}
		}
		return &net.IPNet{IP: ip, Mask: net.CIDRMask(128, 128)}
	}
	_, n, err := net.ParseCIDR(v)
	if err != nil {
		return nil
	}
	return n
}

// BadNetError names an entry that is neither an address nor a range.
type BadNetError struct{ Value string }

func (e *BadNetError) Error() string { return fmt.Sprintf("not an address or range: %q", e.Value) }

// NormalizeNets brings a list into its canonical spelling without duplicates.
func NormalizeNets(in []string) ([]string, error) {
	out, seen := []string{}, map[string]bool{}
	for _, e := range in {
		n := ParseNet(e)
		if n == nil {
			return nil, &BadNetError{e}
		}
		txt := n.String()
		if ones, bits := n.Mask.Size(); ones == bits {
			txt = n.IP.String()
		}
		if !seen[txt] {
			seen[txt] = true
			out = append(out, txt)
		}
	}
	return out, nil
}

// NetsContain reports whether an address lies in one of the entries.
func NetsContain(list []string, ip string) bool {
	p := net.ParseIP(ip)
	if p == nil {
		return false
	}
	for _, e := range list {
		if n := ParseNet(e); n != nil && n.Contains(p) {
			return true
		}
	}
	return false
}

// IPAllowed reports whether the account may be used from this address. An empty list means
// everywhere.
func (u *User) IPAllowed(ip string) bool {
	return len(u.AllowedIPs) == 0 || NetsContain(u.AllowedIPs, ip)
}

// SetAllowedIPs replaces the addresses an account may be used from (normalised entries).
func (s *Service) SetAllowedIPs(ctx context.Context, id int64, list []string) error {
	_, err := s.DB.W.ExecContext(ctx, `UPDATE users SET allowed_ips=? WHERE id=?`, strings.Join(list, ","), id)
	return err
}
