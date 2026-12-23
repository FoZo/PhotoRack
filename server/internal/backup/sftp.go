package backup

import (
	"context"
	"crypto/ed25519"
	"crypto/rand"
	"encoding/pem"
	"errors"
	"fmt"
	"io"
	"net"
	"os"
	"path/filepath"
	"strings"
	"time"

	"golang.org/x/crypto/ssh"

	"photorack/internal/egress"
)

// restic speaks SFTP over the standard streams of a program. That program is PhotoRack itself
// (`photorack sftp-pipe`) instead of OpenSSH: ssh refuses to run for a uid without an account in the
// container, and this way passwords work too. The connection comes in the environment.
const (
	envSFTPProxy   = "PHOTORACK_SFTP_PROXY"
	envSFTPAddr    = "PHOTORACK_SFTP_ADDR"
	envSFTPUser    = "PHOTORACK_SFTP_USER"
	envSFTPPass    = "PHOTORACK_SFTP_PASSWORD"
	envSFTPKey     = "PHOTORACK_SFTP_KEY_FILE"
	envSFTPHostKey = "PHOTORACK_SFTP_HOST_KEY"
)

const sshTimeout = 20 * time.Second

func hostKeyLine(k ssh.PublicKey) string {
	return strings.TrimSpace(string(ssh.MarshalAuthorizedKey(k)))
}

// hostKeyAlgorithms makes the server show the pinned kind of key when it has several.
func hostKeyAlgorithms(k ssh.PublicKey) []string {
	if k.Type() == ssh.KeyAlgoRSA {
		return []string{ssh.KeyAlgoRSASHA512, ssh.KeyAlgoRSASHA256}
	}
	return []string{k.Type()}
}

// sshDial connects and signs in. An empty hostKey accepts any key; the key seen is returned.
func sshDial(ctx context.Context, proxy, addr, user, password, keyFile, hostKey string) (*ssh.Client, string, error) {
	cfg := &ssh.ClientConfig{User: user, Timeout: sshTimeout}
	if b, err := os.ReadFile(keyFile); err == nil {
		if s, err := ssh.ParsePrivateKey(b); err == nil {
			cfg.Auth = append(cfg.Auth, ssh.PublicKeys(s))
		}
	}
	if password != "" {
		cfg.Auth = append(cfg.Auth, ssh.Password(password), ssh.KeyboardInteractive(func(_, _ string, q []string, _ []bool) ([]string, error) {
			a := make([]string, len(q))
			for i := range a {
				a[i] = password
			}
			return a, nil
		}))
	}
	seen := ""
	if hostKey != "" {
		want, _, _, _, err := ssh.ParseAuthorizedKey([]byte(hostKey))
		if err != nil {
			return nil, "", fmt.Errorf("stored host key: %w", err)
		}
		cfg.HostKeyAlgorithms = hostKeyAlgorithms(want)
	}
	cfg.HostKeyCallback = func(_ string, _ net.Addr, k ssh.PublicKey) error {
		seen = hostKeyLine(k)
		if hostKey != "" && seen != hostKey {
			return errors.New("the server's SSH key has changed; if you replaced the server, create the backup task again")
		}
		return nil
	}
	conn, err := egress.Dial(ctx, proxy, addr)
	if err != nil {
		return nil, "", err
	}
	conn.SetDeadline(time.Now().Add(sshTimeout))
	c, chans, reqs, err := ssh.NewClientConn(conn, addr, cfg)
	if err != nil {
		conn.Close()
		var ne net.Error
		if seen != "" && (hostKey == "" || seen == hostKey) && !errors.As(err, &ne) {
			err = ErrSSHAuth // past the host key only signing in is left; the library's message names an internal step
		}
		return nil, seen, err
	}
	conn.SetDeadline(time.Time{})
	return ssh.NewClient(c, chans, reqs), seen, nil
}

// SFTPPipe is the `photorack sftp-pipe` command.
func SFTPPipe() error {
	c, _, err := sshDial(context.Background(), os.Getenv(envSFTPProxy), os.Getenv(envSFTPAddr), os.Getenv(envSFTPUser), os.Getenv(envSFTPPass), os.Getenv(envSFTPKey), os.Getenv(envSFTPHostKey))
	if err != nil {
		return err
	}
	defer c.Close()
	go func() { // notice a dead connection instead of waiting forever
		for range time.Tick(30 * time.Second) {
			t := time.AfterFunc(sshTimeout, func() { c.Close() })
			_, _, err := c.SendRequest("keepalive@openssh.com", true, nil)
			t.Stop()
			if err != nil {
				return
			}
		}
	}()
	s, err := c.NewSession()
	if err != nil {
		return err
	}
	defer s.Close()
	in, err := s.StdinPipe()
	if err != nil {
		return err
	}
	out, err := s.StdoutPipe() // Session.Wait and Session.Stdout do nothing for a subsystem
	if err != nil {
		return err
	}
	if err := s.RequestSubsystem("sftp"); err != nil {
		return fmt.Errorf("the server does not offer SFTP: %w", err)
	}
	go func() { io.Copy(in, os.Stdin); in.Close() }()
	_, err = io.Copy(os.Stdout, out)
	return err
}

// sshKey returns the file of this server's SSH key and its public half, creating it on first use.
func (s *Service) sshKey() (file, public string, err error) {
	s.keyMu.Lock()
	defer s.keyMu.Unlock()
	file = filepath.Join(s.dir(), "ssh_key")
	b, err := os.ReadFile(file)
	if err != nil {
		_, priv, err := ed25519.GenerateKey(rand.Reader)
		if err != nil {
			return "", "", err
		}
		blk, err := ssh.MarshalPrivateKey(priv, "photorack")
		if err != nil {
			return "", "", err
		}
		b = pem.EncodeToMemory(blk)
		if err := os.MkdirAll(s.dir(), 0o700); err != nil {
			return "", "", err
		}
		if err := os.WriteFile(file, b, 0o600); err != nil {
			return "", "", err
		}
	}
	sg, err := ssh.ParsePrivateKey(b)
	if err != nil {
		return "", "", fmt.Errorf("%s: %w", file, err)
	}
	return file, hostKeyLine(sg.PublicKey()) + " photorack", nil
}

// PublicKey is what the administrator adds to ~/.ssh/authorized_keys of the other host.
func (s *Service) PublicKey() (string, error) {
	_, p, err := s.sshKey()
	return p, err
}
