// Command photorack is the PhotoRack server and admin CLI.
package main

import (
	"bufio"
	"context"
	"encoding/json"
	"errors"
	"flag"
	"fmt"
	"log/slog"
	"net"
	"net/http"
	"os"
	"os/exec"
	"os/signal"
	"path/filepath"
	"strings"
	"syscall"
	"time"
	_ "time/tzdata" // TZ works without the zone files in the image

	"golang.org/x/term"

	"photorack/internal/api"
	"photorack/internal/audit"
	"photorack/internal/auth"
	"photorack/internal/backup"
	"photorack/internal/config"
	"photorack/internal/db"
	"photorack/internal/egress"
	"photorack/internal/faces"
	"photorack/internal/geo"
	"photorack/internal/jobs"
	"photorack/internal/legacy"
	"photorack/internal/library"
	"photorack/internal/load"
	"photorack/internal/media"
	"photorack/internal/scanner"
	"photorack/internal/storage"
	"photorack/internal/vault"
	"photorack/internal/vfs"
)

// forceNewDB is set by `storage init-db`: create a new empty database even though markers exist.
var forceNewDB bool

type app struct {
	stor *storage.Manager
	cfg  *config.Config
	db   *db.DB
	auth *auth.Service
	log  *slog.Logger
}

// setup loads the configuration, migrates names from PhotoFolder releases and opens the
// database. Only the server (isServer) renames the database files: other commands must not
// move a database that a running server may have open.
func setup(isServer bool) (*app, error) {
	cfg, err := config.Load()
	if err != nil {
		return nil, err
	}
	log := slog.New(slog.NewTextHandler(os.Stderr, &slog.HandlerOptions{Level: cfg.LogLevel}))
	slog.SetDefault(log)
	config.WarnLegacyEnv(log)
	if _, err := legacy.MigrateFiles(log, legacy.Paths{DataDir: cfg.DataDir, StateDir: cfg.StateDir, AppDir: cfg.AppDir}, isServer); err != nil {
		return nil, fmt.Errorf("migrate legacy PhotoFolder files: %w", err)
	}
	if !isServer && legacy.HasLegacyDB(cfg.StateDir) {
		return nil, fmt.Errorf("the database still has its old name (%s): start the server once to migrate it, then retry", legacy.OldDBName)
	}
	for _, d := range []string{cfg.StateDir, filepath.Join(cfg.DataDir, "users"), filepath.Join(cfg.DataDir, "shared"),
		filepath.Join(cfg.DataDir, vfs.InternalDir, "trash"), filepath.Join(cfg.DataDir, vfs.InternalDir, "uploads"), filepath.Join(cfg.DataDir, vfs.InternalDir, "tmp")} {
		if err := os.MkdirAll(d, 0o755); err != nil {
			return nil, fmt.Errorf("create %s: %w", d, err)
		}
	}
	dbPath := filepath.Join(cfg.StateDir, legacy.NewDBName)
	if isServer {
		if err := backup.ApplyPending(cfg.StateDir, legacy.NewDBName, log); err != nil {
			return nil, fmt.Errorf("put the restored database in place: %w", err)
		}
	}
	// A missing database next to existing identity markers means the state volume is probably not
	// mounted: never create a fresh empty database silently.
	if err := storage.CheckNewDB(cfg.DataDir, cfg.StateDir, dbPath, cfg.AllowNewDB || forceNewDB); err != nil {
		return nil, err
	}
	if err := cfg.LoadSecretKey(); err != nil {
		return nil, err
	}
	// The state directory holds the database, secret key, thumbnails and vault metadata:
	// private to the service user.
	os.Chmod(cfg.StateDir, 0o700)
	if _, err := os.Stat(dbPath); os.IsNotExist(err) {
		if f, err := os.OpenFile(dbPath, os.O_CREATE|os.O_WRONLY, 0o600); err == nil {
			f.Close() // SQLite creates -wal/-shm with the permissions of the main file
		}
	}
	d, err := db.OpenWith(dbPath, db.Options{BackupDir: filepath.Join(cfg.StateDir, "backups"), SkipBackupOnFailure: cfg.SkipMigrationBackup, Log: log})
	if err != nil {
		return nil, fmt.Errorf("open database: %w", err)
	}
	for _, suffix := range []string{"", "-wal", "-shm"} {
		os.Chmod(dbPath+suffix, 0o600)
	}
	if isServer {
		if _, err := legacy.MigrateVaultDescriptors(log, d.W, cfg.DataDir); err != nil {
			d.Close()
			return nil, fmt.Errorf("migrate legacy vault descriptors: %w", err)
		}
	}
	issuer := cfg.BaseURL
	if i := strings.Index(issuer, "://"); i >= 0 {
		issuer = issuer[i+3:]
	}
	stor := storage.New(storage.Config{DataDir: cfg.DataDir, StateDir: cfg.StateDir, WarnFreePct: cfg.StorageWarnFreePct,
		WarnFreeBytes: cfg.StorageWarnFreeBytes, ScanMaxMissingPct: cfg.ScanMaxMissingPct, Version: config.Version, Log: log}, d)
	return &app{stor: stor, cfg: cfg, db: d, auth: auth.NewService(d, cfg.SecretKey, issuer, cfg.Require2FA), log: log}, nil
}

func main() {
	args := os.Args[1:]
	cmd := "serve"
	if len(args) > 0 && !strings.HasPrefix(args[0], "-") {
		cmd, args = args[0], args[1:]
	}
	var err error
	switch cmd {
	case "serve":
		err = serve()
	case "user":
		err = userCmd(args)
	case "rescan":
		err = rescanCmd()
	case "vault":
		err = vaultCmd(args)
	case "security":
		err = securityCmd(args)
	case "healthcheck":
		err = healthcheck()
	case "version":
		v, c, b := config.BuildInfo()
		fmt.Printf("photorack %s (commit %s, built %s)\n", v, orDash(c), orDash(b))
	case "backup":
		err = backupCmd(args)
	case "sftp-pipe": // internal: started by restic, see internal/backup
		err = backup.SFTPPipe()
	case "egress-proxy":
		err = egressCmd()
	case "storage":
		err = storageCmd(args)
	case "geodata":
		err = geodataCmd(args)
	case "help", "-h", "--help":
		usage()
		return
	default:
		usage()
		os.Exit(2)
	}
	if err != nil {
		fmt.Fprintln(os.Stderr, "error:", err)
		os.Exit(1)
	}
}

func usage() {
	fmt.Fprintln(os.Stderr, `usage:
  photorack serve                                  run the server (default)
  photorack user create --username X [--admin] [--password P | --password-stdin] [--display-name N]
  photorack user reset-password X [--password P | --password-stdin]
  photorack user reset-2fa X
  photorack user full-access X on|off              grant or revoke full access (effective only with 2FA enabled)
  photorack user set-admin X on|off                grant or revoke the administrator role (never removes the last admin)
  photorack user unlock X                          clear the login lockout of X (also in a running server, within seconds)
  photorack user allowed-ips X any|LIST            addresses or ranges (comma separated) the account may be used from; "any"
                                                   lifts the restriction
  photorack security reset                         undo blocked addresses, captcha and lockout settings (also in a running server,
                                                   within seconds); the way back in after blocking yourself
  photorack vault resync [ID]                      repair vault registry entries from their descriptor after an interrupted password change
  photorack version                                print version, commit and build date
  photorack egress-proxy                           proxy for backups to other hosts; connects only to PHOTORACK_EGRESS_ALLOW
  photorack backup --out FILE                      consistent online backup of the database (safe while the server runs)
  photorack storage status|adopt|confirm-scan|init-db   storage health, accept the mounted library, confirm a held-back
                                                   mass removal, create a new empty database on purpose
  photorack healthcheck                            exit 0 when the local server answers (used by the container HEALTHCHECK)
  photorack rescan                                 index the library once and exit
  photorack geodata update [--dir D] [--no-alt]    download the GeoNames place dataset (default dir: $PHOTORACK_STATE_DIR/geonames)`)
}

func readPassword(flagPw string, stdin bool) (string, error) {
	if flagPw != "" {
		return flagPw, nil
	}
	if v := config.Getenv("PHOTORACK_NEW_PASSWORD"); v != "" {
		return v, nil
	}
	if !stdin && term.IsTerminal(int(os.Stdin.Fd())) {
		fmt.Fprint(os.Stderr, "Password: ")
		b, err := term.ReadPassword(int(os.Stdin.Fd()))
		fmt.Fprintln(os.Stderr)
		if err != nil {
			return "", err
		}
		fmt.Fprint(os.Stderr, "Repeat password: ")
		b2, err := term.ReadPassword(int(os.Stdin.Fd()))
		fmt.Fprintln(os.Stderr)
		if err != nil {
			return "", err
		}
		if string(b) != string(b2) {
			return "", errors.New("passwords do not match")
		}
		return string(b), nil
	}
	line, err := bufio.NewReader(os.Stdin).ReadString('\n')
	if err != nil && line == "" {
		return "", errors.New("no password provided")
	}
	return strings.TrimRight(line, "\r\n"), nil
}

func userCmd(args []string) error {
	if len(args) == 0 {
		usage()
		return errors.New("missing user subcommand")
	}
	sub, args := args[0], args[1:]
	ctx := context.Background()
	switch sub {
	case "create":
		fs := flag.NewFlagSet("user create", flag.ContinueOnError)
		username := fs.String("username", "", "username")
		admin := fs.Bool("admin", false, "make administrator")
		pw := fs.String("password", "", "password (visible in process list; prefer --password-stdin)")
		stdin := fs.Bool("password-stdin", false, "read password from stdin")
		display := fs.String("display-name", "", "display name")
		if err := fs.Parse(args); err != nil {
			return err
		}
		a, err := setup(false)
		if err != nil {
			return err
		}
		defer a.db.Close()
		p, err := readPassword(*pw, *stdin)
		if err != nil {
			return err
		}
		u, err := a.auth.CreateUser(ctx, *username, p, *display, *admin, nil)
		if err != nil {
			return err
		}
		if err := os.MkdirAll(filepath.Join(a.cfg.DataDir, "users", u.Username), 0o755); err != nil {
			return err
		}
		audit.New(a.db).Log(0, "cli", "local", "cli_user_create", u.Username, "")
		fmt.Println("created user", u.Username)
	case "full-access":
		if len(args) != 2 || (args[1] != "on" && args[1] != "off") {
			return errors.New("usage: photorack user full-access <username> on|off")
		}
		on := args[1] == "on"
		a, err := setup(false)
		if err != nil {
			return err
		}
		defer a.db.Close()
		u, err := a.auth.GetUserByName(ctx, strings.ToLower(args[0]))
		if err != nil {
			return fmt.Errorf("user %q not found", args[0])
		}
		// The CLI is the escape hatch: unlike the API it may also remove the last flag.
		if err := a.auth.SetFullAccess(ctx, u.ID, on); err != nil {
			return err
		}
		act := "full_access_revoked"
		if on {
			act = "full_access_granted"
		}
		audit.New(a.db).Log(0, "cli", "local", act, u.Username, "")
		fmt.Printf("full access for %s: %s", u.Username, args[1])
		if on && !u.TOTPEnabled {
			fmt.Print(" (inactive until two-factor authentication is enabled for this account)")
		}
		fmt.Println()
	case "set-admin":
		if len(args) != 2 || (args[1] != "on" && args[1] != "off") {
			return errors.New("usage: photorack user set-admin <username> on|off")
		}
		a, err := setup(false)
		if err != nil {
			return err
		}
		defer a.db.Close()
		u, err := a.auth.GetUserByName(ctx, strings.ToLower(args[0]))
		if err != nil {
			return fmt.Errorf("user %q not found", args[0])
		}
		on := args[1] == "on"
		if err := a.auth.PatchUser(ctx, u.ID, auth.UserPatch{IsAdmin: &on}); err != nil {
			return err
		}
		audit.New(a.db).Log(0, "cli", "local", "cli_set_admin", u.Username, args[1])
		fmt.Printf("administrator role for %s: %s\n", u.Username, args[1])
	case "allowed-ips":
		if len(args) != 2 {
			return errors.New("usage: photorack user allowed-ips <username> any|<address or range>[,...]")
		}
		list := []string{}
		if args[1] != "any" {
			var err error
			if list, err = auth.NormalizeNets(strings.Split(args[1], ",")); err != nil {
				return err
			}
		}
		a, err := setup(false)
		if err != nil {
			return err
		}
		defer a.db.Close()
		u, err := a.auth.GetUserByName(ctx, strings.ToLower(args[0]))
		if err != nil {
			return fmt.Errorf("user %q not found", args[0])
		}
		if err := a.auth.SetAllowedIPs(ctx, u.ID, list); err != nil {
			return err
		}
		audit.New(a.db).Log(0, "cli", "local", "allowed_ips_changed", u.Username, strings.Join(list, ", "))
		if len(list) == 0 {
			fmt.Printf("%s can be used from any address\n", u.Username)
		} else {
			fmt.Printf("%s can only be used from: %s\n", u.Username, strings.Join(list, ", "))
		}
	case "unlock":
		if len(args) != 1 {
			return errors.New("usage: photorack user unlock <username>")
		}
		a, err := setup(false)
		if err != nil {
			return err
		}
		defer a.db.Close()
		name := strings.ToLower(args[0])
		// The lockout state lives in the memory of the running server; it picks this request up
		// within a few seconds. A server that is not running starts with a clean slate anyway.
		if _, err := a.db.W.ExecContext(ctx, `INSERT OR REPLACE INTO unlock_requests(username, at) VALUES(?,?)`, name, time.Now().Unix()); err != nil {
			return err
		}
		audit.New(a.db).Log(0, "cli", "local", "cli_user_unlock", name, "")
		fmt.Println("lockout cleared for", name)
	case "reset-password", "reset-2fa":
		fs := flag.NewFlagSet("user "+sub, flag.ContinueOnError)
		pw := fs.String("password", "", "password")
		stdin := fs.Bool("password-stdin", false, "read password from stdin")
		// Allow the username before or after flags.
		name := ""
		if len(args) > 0 && !strings.HasPrefix(args[0], "-") {
			name, args = args[0], args[1:]
		}
		if err := fs.Parse(args); err != nil {
			return err
		}
		if name == "" && fs.NArg() > 0 {
			name = fs.Arg(0)
		}
		if name == "" {
			return errors.New("username required")
		}
		a, err := setup(false)
		if err != nil {
			return err
		}
		defer a.db.Close()
		u, err := a.auth.GetUserByName(ctx, strings.ToLower(name))
		if err != nil {
			return fmt.Errorf("user %q not found", name)
		}
		if sub == "reset-password" {
			p, err := readPassword(*pw, *stdin)
			if err != nil {
				return err
			}
			if err := a.auth.SetPassword(ctx, u.ID, p); err != nil {
				return err
			}
			a.auth.RevokeOthers(ctx, u.ID, "")
			fmt.Println("password updated; all sessions revoked")
		} else {
			if err := a.auth.DisableTOTP(ctx, u.ID); err != nil {
				return err
			}
			// The way back in after a lost device: its passkeys go too.
			if err := a.auth.DeleteAllPasskeys(ctx, u.ID); err != nil {
				return err
			}
			a.auth.RevokeOthers(ctx, u.ID, "")
			fmt.Println("two-factor authentication reset, passkeys removed; all sessions revoked")
		}
		audit.New(a.db).Log(0, "cli", "local", "cli_"+strings.ReplaceAll(sub, "-", "_"), u.Username, "")
	default:
		usage()
		return fmt.Errorf("unknown user subcommand %q", sub)
	}
	return nil
}

func rescanCmd() error {
	a, err := setup(false)
	if err != nil {
		return err
	}
	defer a.db.Close()
	res, err := vfs.NewResolver(a.cfg.DataDir)
	if err != nil {
		return err
	}
	sc := scanner.New(a.db, res, a.log)
	sc.Guard = a.stor
	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()
	if err := sc.FullScan(ctx); err != nil {
		return err
	}
	fmt.Println("scan complete; a running server will process metadata and thumbnails in the background")
	return nil
}

func serve() error {
	a, err := setup(true)
	if err != nil {
		return err
	}
	defer a.db.Close()
	cfg, log := a.cfg, a.log
	res, err := vfs.NewResolver(cfg.DataDir)
	if err != nil {
		return err
	}
	warnVaultTmp(log, cfg)
	tools := media.Detect()
	for name, p := range map[string]string{"ffmpeg": tools.FFmpeg, "ffprobe": tools.FFprobe, "imagemagick": tools.Magick, "exiftool": tools.Exiftool} {
		if p == "" {
			log.Warn("external tool missing, related features degrade", "tool", name)
		}
	}
	if cfg.HWAccel != "" {
		ctx, cancel := context.WithTimeout(context.Background(), time.Minute)
		if err := tools.EnableHWAccel(ctx, cfg.HWAccel, cfg.HWAccelDevice); err != nil {
			log.Warn("hardware video encoding unavailable, using software", "hwaccel", cfg.HWAccel, "err", err)
		} else {
			log.Info("hardware video encoding enabled", "hwaccel", tools.HWAccel, "device", tools.HWDevice)
		}
		cancel()
	}
	exif := media.NewExifPool(tools.Exiftool, 2)
	defer exif.Close()
	thumbs := media.NewThumbs(tools, cfg.StateDir, cfg.Workers)
	trans := media.NewTranscoder(tools, cfg.StateDir, thumbs.TmpDir(), 1)
	gov := load.New(load.Defaults(cfg.Workers)) // the stored settings are applied by api.NewServer
	sc := scanner.New(a.db, res, log)
	sc.Guard = a.stor
	a.stor.Check(context.Background())
	sc.ThumbExists = func(fp string) bool { return thumbs.Exists(fp, "sm") }
	wk := &jobs.Workers{DB: a.db, Tools: tools, Exif: exif, Thumbs: thumbs, Trans: trans, Log: log, Root: res.Root, Load: gov,
		Pretrans: cfg.TranscodeOnScan, TrashDays: cfg.TrashDays}
	wk.Blocked = a.stor.Blocked
	wk.Init()
	sc.Wake = wk.Wake

	gs := &geo.Service{DB: a.db, StateDir: cfg.StateDir, BundledDir: cfg.GeodataBundledDir, Log: log}
	gs.Reload()
	wk.Geo = gs
	var fs *faces.Service
	if cfg.MLURL != "" {
		fs = &faces.Service{DB: a.db, Client: faces.NewClient(cfg.MLURL, cfg.MLToken), Log: log, StateDir: cfg.StateDir,
			Threshold: float32(cfg.FaceThreshold), MinCluster: cfg.FaceMinCluster, MinPx: float32(cfg.FaceMinPx), Workers: max(1, min(2, cfg.Workers)), Load: gov, Magick: tools.Magick,
			Thumb: func(ctx context.Context, m faces.MediaRef, size string) (string, error) {
				return thumbs.Ensure(ctx, m.FP, size, filepath.Join(res.Root, filepath.FromSlash(m.Path)), m.Ext, m.Category, m.DurationMs)
			},
			Frame: func(ctx context.Context, m faces.MediaRef, atMs int64, out string) error {
				return thumbs.VideoFrame(ctx, out, filepath.Join(res.Root, filepath.FromSlash(m.Path)), "md", atMs)
			}}
		fs.Init()
		wk.Faces = fs
		log.Info("faces enabled", "ml", cfg.MLURL, "threshold", cfg.FaceThreshold, "minCluster", cfg.FaceMinCluster)
	}

	rootCtx, cancel := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer cancel()
	restart := false
	self, _ := os.Executable()
	restic, _ := exec.LookPath("restic")
	bk := &backup.Service{DB: a.db, Log: log, Key: cfg.SecretKey, KeyFromEnv: cfg.SecretKeyFromEnv, DBPath: filepath.Join(cfg.StateDir, legacy.NewDBName),
		DataDir: res.Root, StateDir: cfg.StateDir, FolderRoot: cfg.BackupDir, Restic: restic, Self: self, Proxy: cfg.EgressProxy, Version: config.Version,
		Blocked: a.stor.Blocked, Rescan: sc.FullScanWait, Restart: func() { restart = true; cancel() }}

	srv := api.NewServer(&api.Server{Cfg: cfg, DB: a.db, Auth: a.auth, Audit: audit.New(a.db), Res: res, Lib: &library.Lib{DB: a.db}, Scan: sc,
		Tools: tools, Exif: exif, Thumbs: thumbs, Trans: trans, Jobs: wk, Faces: fs, Load: gov, Geo: gs, Storage: a.stor, Backup: bk, Log: log})
	a.stor.OnRecover = func() {
		select {
		case srv.Rescan <- "":
		default:
		}
	}
	if fs != nil {
		fs.Access = srv.FacesAccess
	}
	srv.WarmAppInfo()
	sc.OnChange = srv.Hub.Publish
	wk.OnChange = srv.Hub.Publish

	ctx := context.Background()
	if n, err := a.auth.CountUsers(ctx); err == nil && n == 0 {
		if cfg.AdminUsername != "" {
			password, generated := cfg.AdminPassword, false
			if password == "" {
				password, generated = auth.RandomToken(18), true
			}
			if err := auth.CheckBootstrapPassword(password); err != nil {
				return fmt.Errorf("PHOTORACK_ADMIN_PASSWORD refused: %w", err)
			}
			u, err := a.auth.CreateUser(ctx, strings.ToLower(cfg.AdminUsername), password, "", true, nil)
			if err != nil {
				return fmt.Errorf("bootstrap admin: %w", err)
			}
			if generated {
				// Not through the logger: it must appear at every log level. Shown only this once.
				fmt.Fprintf(os.Stderr, "\n  First administrator created. Change this password after signing in.\n    username: %s\n    password: %s\n\n", u.Username, password)
			}
			if err := srv.EnsureUserDir(u.Username); err != nil {
				return err
			}
			if err := a.auth.SetFullAccess(ctx, u.ID, true); err != nil {
				return fmt.Errorf("bootstrap admin: %w", err)
			}
			log.Info("bootstrap admin created", "username", u.Username)
		} else {
			log.Warn("no users exist; set PHOTORACK_ADMIN_USERNAME (and optionally PHOTORACK_ADMIN_PASSWORD) or run `photorack user create --admin`")
		}
	}

	go a.stor.Run(rootCtx)
	bkdone := make(chan struct{})
	go func() { bk.Run(rootCtx); close(bkdone) }()
	done := make(chan struct{})
	go func() { sc.Run(rootCtx, cfg.ScanInterval, srv.Rescan); close(done) }()
	wdone := make(chan struct{})
	go func() { wk.Run(rootCtx); close(wdone) }()
	bgdone := make(chan struct{}, 2)
	go func() { gs.Run(rootCtx); bgdone <- struct{}{} }()
	if fs != nil {
		go func() { fs.Run(rootCtx); bgdone <- struct{}{} }()
	} else {
		bgdone <- struct{}{}
	}

	httpSrv := &http.Server{
		Addr: cfg.Listen, Handler: srv.Handler(),
		ReadHeaderTimeout: 10 * time.Second, IdleTimeout: 120 * time.Second, MaxHeaderBytes: 64 << 10,
	}
	ln, err := net.Listen("tcp", cfg.Listen)
	if err != nil {
		return err
	}
	errc := make(chan error, 1)
	go func() { errc <- httpSrv.Serve(ln) }()
	log.Info("PhotoRack listening", "addr", ln.Addr().String(), "version", config.Version, "data", cfg.DataDir, "state", cfg.StateDir)
	select {
	case err := <-errc:
		return err
	case <-rootCtx.Done():
	}
	log.Info("shutting down")
	close(srv.Quit)
	sctx, scancel := context.WithTimeout(context.Background(), 25*time.Second)
	defer scancel()
	if err := httpSrv.Shutdown(sctx); err != nil {
		httpSrv.Close()
	}
	<-done
	<-wdone
	<-bgdone
	<-bgdone
	<-bkdone
	if restart {
		// Start over in the same process, so that it does not depend on who supervises it.
		log.Info("restarting with the restored database")
		exif.Close()
		a.db.Close()
		return syscall.Exec(self, os.Args, os.Environ())
	}
	log.Info("bye")
	return nil
}

// egressCmd is the allow-list proxy between the app, which has no internet access, and the hosts
// backups go to.
func egressCmd() error {
	log := slog.New(slog.NewTextHandler(os.Stderr, nil))
	allow, err := egress.ParseAllow(config.Getenv("PHOTORACK_EGRESS_ALLOW"))
	if err != nil {
		return fmt.Errorf("PHOTORACK_EGRESS_ALLOW: %w", err)
	}
	srv := &http.Server{Addr: ":3128", Handler: egress.Handler(allow, log), ReadHeaderTimeout: 10 * time.Second}
	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()
	go func() { <-ctx.Done(); srv.Close() }()
	log.Info("egress proxy listening", "addr", srv.Addr, "allowed", len(allow))
	if err := srv.ListenAndServe(); !errors.Is(err, http.ErrServerClosed) {
		return err
	}
	return nil
}

func geodataCmd(args []string) error {
	if len(args) == 0 || args[0] != "update" {
		usage()
		return errors.New("usage: photorack geodata update [--dir D] [--no-alt]")
	}
	fs := flag.NewFlagSet("geodata update", flag.ContinueOnError)
	dir := fs.String("dir", "", "target directory (default $PHOTORACK_STATE_DIR/geonames)")
	noAlt := fs.Bool("no-alt", false, "skip the large alternate names file (Bulgarian place names)")
	if err := fs.Parse(args[1:]); err != nil {
		return err
	}
	target := *dir
	if target == "" {
		state := config.Getenv("PHOTORACK_STATE_DIR")
		if state == "" {
			state = "/state"
		}
		target = filepath.Join(state, "geonames")
	}
	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()
	err := geo.Update(ctx, geo.UpdateOptions{Dir: target, NoAlt: *noAlt, Log: func(f string, a ...any) { fmt.Fprintf(os.Stderr, f+"\n", a...) }})
	if err == nil {
		fmt.Println("done; a running server picks the new dataset up within a few minutes")
	}
	return err
}

// warnVaultTmp warns when the vault scratch directory shares a filesystem with the state
// directory: decrypted previews and exports would then be written to persistent storage.
func warnVaultTmp(log *slog.Logger, cfg *config.Config) {
	os.MkdirAll(cfg.VaultTmp, 0o700)
	var a, b syscall.Stat_t
	if syscall.Stat(cfg.VaultTmp, &a) != nil || syscall.Stat(cfg.StateDir, &b) != nil {
		return
	}
	if a.Dev == b.Dev {
		log.Warn("PHOTORACK_VAULT_TMP is on the same filesystem as the state directory; decrypted vault data (previews, exports) can be written to persistent storage. Point PHOTORACK_VAULT_TMP at a tmpfs (the compose file does this)", "vaultTmp", cfg.VaultTmp)
	}
}

// healthcheck answers the container HEALTHCHECK without curl: GET /api/v1/meta/info on the
// local listen port.
func healthcheck() error {
	addr := config.Getenv("PHOTORACK_LISTEN")
	if strings.TrimSpace(addr) == "" {
		addr = ":8080"
	}
	host, port, err := net.SplitHostPort(addr)
	if err != nil {
		return err
	}
	if host == "" || host == "0.0.0.0" || host == "::" {
		host = "127.0.0.1"
	}
	c := &http.Client{Timeout: 4 * time.Second}
	resp, err := c.Get("http://" + net.JoinHostPort(host, port) + "/api/v1/meta/info")
	if err != nil {
		return err
	}
	defer resp.Body.Close()
	if resp.StatusCode != 200 {
		return fmt.Errorf("unhealthy: HTTP %d", resp.StatusCode)
	}
	return nil
}

// securityCmd removes the stored security settings; a running server notices within seconds.
// Notification settings are kept.
func securityCmd(args []string) error {
	if len(args) != 1 || args[0] != "reset" {
		return errors.New("usage: photorack security reset")
	}
	a, err := setup(false)
	if err != nil {
		return err
	}
	defer a.db.Close()
	if _, err := a.db.W.ExecContext(context.Background(), `DELETE FROM kv WHERE key=?`, api.KVSecurity); err != nil {
		return err
	}
	audit.New(a.db).Log(0, "cli", "local", "cli_security_reset", "", "")
	fmt.Println("blocked addresses, captcha and lockout settings are back to the defaults")
	return nil
}

// vaultCmd implements "vault resync [ID]": it copies the KDF parameters of the descriptor
// file into the registry (and clears a pending record) for vaults whose password change was
// interrupted. The descriptor must belong to the registered vault (same uid).
func vaultCmd(args []string) error {
	if len(args) == 0 || args[0] != "resync" {
		usage()
		return errors.New("usage: photorack vault resync [ID]")
	}
	a, err := setup(false)
	if err != nil {
		return err
	}
	defer a.db.Close()
	ctx := context.Background()
	q := `SELECT id, uid, path, kdf FROM vaults`
	var qa []any
	if len(args) > 1 {
		q += ` WHERE id=?`
		qa = append(qa, args[1])
	}
	rows, err := a.db.R.QueryContext(ctx, q, qa...)
	if err != nil {
		return err
	}
	type rec struct {
		id        int64
		uid, path string
		kdf       string
	}
	var recs []rec
	for rows.Next() {
		var r rec
		if err := rows.Scan(&r.id, &r.uid, &r.path, &r.kdf); err != nil {
			rows.Close()
			return err
		}
		recs = append(recs, r)
	}
	rows.Close()
	for _, r := range recs {
		d, err := vault.ReadDescriptor(filepath.Join(a.cfg.DataDir, filepath.FromSlash(r.path)))
		if err != nil {
			fmt.Printf("vault %d (%s): descriptor unreadable: %v\n", r.id, r.path, err)
			continue
		}
		if d.ID != r.uid {
			fmt.Printf("vault %d (%s): descriptor belongs to another vault, not touched\n", r.id, r.path)
			continue
		}
		kj, _ := json.Marshal(d.KDF)
		if string(kj) == r.kdf {
			fmt.Printf("vault %d (%s): in sync\n", r.id, r.path)
			continue
		}
		if _, err := a.db.W.ExecContext(ctx, `UPDATE vaults SET kdf=?, kdf_pending=NULL, updated_at=? WHERE id=?`, string(kj), time.Now().Unix(), r.id); err != nil {
			return err
		}
		audit.New(a.db).Log(0, "cli", "local", "cli_vault_resync", fmt.Sprintf("vault:%d", r.id), "")
		fmt.Printf("vault %d (%s): registry updated from the descriptor\n", r.id, r.path)
	}
	return nil
}

func orDash(s string) string {
	if s == "" {
		return "-"
	}
	return s
}

// backupCmd writes a consistent online copy of the database. It does not use setup(): it must
// neither migrate the database nor rename anything, and it works while the server runs.
func backupCmd(args []string) error {
	fs := flag.NewFlagSet("backup", flag.ContinueOnError)
	out := fs.String("out", "", "target file (must not exist)")
	if err := fs.Parse(args); err != nil {
		return err
	}
	if *out == "" {
		return errors.New("usage: photorack backup --out FILE")
	}
	cfg, err := config.Load()
	if err != nil {
		return err
	}
	src := filepath.Join(cfg.StateDir, legacy.NewDBName)
	if err := db.BackupFile(context.Background(), src, *out); err != nil {
		return err
	}
	fmt.Printf("database backed up to %s (mode 0600)\n", *out)
	fmt.Fprintln(os.Stderr, "note: this file is only the database. Also back up the photo library, "+filepath.Join(cfg.StateDir, "secret.key")+" (or PHOTORACK_SECRET_KEY) and the instance.json markers; see docs/UPGRADING.md")
	return nil
}

func storageCmd(args []string) error {
	if len(args) == 0 {
		usage()
		return errors.New("usage: photorack storage status|adopt|confirm-scan|init-db")
	}
	ctx := context.Background()
	if args[0] == "init-db" {
		forceNewDB = true
	}
	a, err := setup(false)
	if err != nil {
		return err
	}
	defer a.db.Close()
	switch args[0] {
	case "status":
		st := a.stor.Check(ctx)
		b, _ := json.MarshalIndent(st, "", "  ")
		fmt.Println(string(b))
		if st.Level == "error" {
			return errors.New("storage check found problems (level error)")
		}
	case "adopt":
		if err := a.stor.Adopt(ctx); err != nil {
			return err
		}
		audit.New(a.db).Log(0, "cli", "local", "cli_storage_adopt", "", "")
		fmt.Println("the library mounted at", a.cfg.DataDir, "is now accepted; a running server notices within 5 minutes (or press Re-check in the admin page)")
	case "confirm-scan":
		if err := storage.ConfirmScan(ctx, a.db); err != nil {
			return err
		}
		audit.New(a.db).Log(0, "cli", "local", "cli_scan_confirm", "", "")
		fmt.Println("confirmed: the next full scan may remove the missing files (valid for one hour); run `photorack rescan` or wait for the server's scan")
	case "init-db":
		st := a.stor.Check(ctx)
		fmt.Println("database initialized at", filepath.Join(a.cfg.StateDir, legacy.NewDBName), "- instance id:", derefStr(st.InstanceID))
	default:
		return fmt.Errorf("unknown storage subcommand %q", args[0])
	}
	return nil
}

func derefStr(p *string) string {
	if p == nil {
		return "-"
	}
	return *p
}
