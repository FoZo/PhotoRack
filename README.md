<h1>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/brand/wordmark-dark.svg">
    <img src="docs/brand/wordmark.svg" alt="PhotoRack" height="64">
  </picture>
</h1>

A self-hosted photo and video library in the spirit of Synology Photos and Immich, where the
**filesystem is the source of truth**: folders are albums, and files are picked up no matter
how they arrive (web upload, mobile backup, SMB/NFS, rsync, `cp` on the server). The database
is only an index plus users, shares and settings.

- `server/` Go API server, indexer and media workers (SQLite, no CGO)
- `web/` web UI, `mobile/` Flutter app
- `ml/` optional face detection service (Python, OpenCV)
- `deploy/` Docker Compose + Caddy, ImageMagick policy
- `docs/ARCHITECTURE.md` design and security model, `docs/API.md` the HTTP contract

## Languages

The web interface and the Android app are in English, Bulgarian, Arabic, Chinese (Simplified), Dutch,
French, German, Greek, Hindi, Italian, Japanese, Polish, Portuguese, Romanian, Russian, Spanish, Turkish and
Ukrainian. All but English and Bulgarian are machine translations waiting for a speaker's review. Each account picks its language in
Settings; a new one starts in the language of the browser or phone. New languages and corrections are
welcome, see [docs/TRANSLATING.md](docs/TRANSLATING.md); every text is translated into every language when
it is added ([CONTRIBUTING.md](CONTRIBUTING.md)).

## Installation

You need a Linux server with Docker (Compose 2.24 or newer) and a hostname whose DNS record points at it.
By default PhotoRack listens only on `127.0.0.1:8080`, for the reverse proxy you already run (nginx, Apache,
Traefik, ...) that does HTTPS. No reverse proxy? Then PhotoRack does HTTPS itself, see the
second step below. Install:

```sh
mkdir photorack && cd photorack
curl -fLo docker-compose.yml https://github.com/FoZo/PhotoRack/releases/latest/download/docker-compose.yml
echo "PHOTORACK_DOMAIN=photos.example.com" > .env      # your hostname
docker compose up -d
docker compose logs app                                # shows the administrator password
```

Then point your reverse proxy at PhotoRack (or let PhotoRack do HTTPS, below), open
`https://photos.example.com`, sign in as `admin` with that password, set up two-factor authentication
and change the password (Settings). The password is generated and printed only at the first start.

**Your reverse proxy** forwards to `http://127.0.0.1:8080` and must send the client's address in
`X-Forwarded-For`. For nginx:

```nginx
server {
    listen 443 ssl;
    server_name photos.example.com;
    # ssl_certificate ...; ssl_certificate_key ...;
    client_max_body_size 64m;                 # uploads come in 8 MiB pieces
    location / {
        proxy_pass http://127.0.0.1:8080;
        proxy_set_header Host $host;
        proxy_set_header X-Forwarded-For $remote_addr;
        proxy_set_header X-Forwarded-Proto https;
        proxy_buffering off;                  # live updates and large downloads
        proxy_request_buffering off;
        proxy_read_timeout 1h;                # long video edits
        proxy_send_timeout 1h;
    }
}
```

On another interface or port (for a proxy on another machine, or when 8080 is taken), set
`PHOTORACK_LISTEN_ADDRESS` and `PHOTORACK_HTTP_PORT` in `.env`.

**No reverse proxy:** PhotoRack gets a Let's Encrypt certificate itself. Ports 80 and 443 must be free on the
server and reachable from the internet. Add to `.env`, then `docker compose up -d`:

```sh
PHOTORACK_TLS=auto
PHOTORACK_LISTEN_ADDRESS=
PHOTORACK_HTTP_PORT=80
PHOTORACK_HTTPS_PORT=443
```

**Want to see and adjust all settings?** Download the commented example as your `.env` instead of creating
it with `echo`, and change at least `PHOTORACK_DOMAIN`:

```sh
curl -fLo .env https://github.com/FoZo/PhotoRack/releases/latest/download/env.example
```

**With an Intel or AMD GPU** (faster video conversion) take the other file instead, everything else is the same:

```sh
curl -fLo docker-compose.yml https://github.com/FoZo/PhotoRack/releases/latest/download/docker-compose.gpu.yml
echo "PHOTORACK_RENDER_GID=$(stat -c '%g' /dev/dri/renderD128)" >> .env
```

AMD needs one more step, see "Hardware video encoding" below.

Good to know:

- **One file is enough.** Instead of using `.env` you can write the values directly into
  `docker-compose.yml`. The settings are explained in [deploy/.env.example](deploy/.env.example).
- **Photos** are stored in `./photos` next to the compose file. For another place set
  `PHOTORACK_DATA_HOST_DIR=/srv/photos`. The app runs as uid/gid 1000; if an existing folder belongs to
  somebody else, set `PHOTORACK_UID` and `PHOTORACK_GID` to its owner (`stat -c '%u:%g' /srv/photos`).
- **Other users** are created in the admin settings. Someone lost their second factor:
  `docker compose exec app photorack user reset-2fa <name>`.
- **Back up** the secret key with your data: it is in the state volume (`/state/secret.key`), or in `.env` if
  you set `PHOTORACK_SECRET_KEY`. Without it enrolled two-factor secrets cannot be decrypted.
- **LAN or test run** without a public name and without your own proxy: `PHOTORACK_TLS=internal` with the
  other three lines above (browsers will warn about the private CA).

### Installation problems

Run the commands in the folder with `docker-compose.yml`. If you use a stack manager, `docker ps` shows the
container's name; use `docker exec -it <name> photorack ...` instead of `docker compose exec app photorack ...`.

- **`Bind for 0.0.0.0:80 failed: port is already allocated`** (or another port): another program already uses
  that port, often a web server or reverse proxy. `sudo ss -ltnp 'sport = :8080'` shows which one. Take another
  port, for example `PHOTORACK_HTTP_PORT=8090` in `.env`, or stop that program.
- **`set PHOTORACK_DOMAIN ...`**: Compose did not find your `.env`. It must be next to `docker-compose.yml`
  and the commands must run in that folder.
- **The name or password from `.env` does not work.** `PHOTORACK_ADMIN_USERNAME` and
  `PHOTORACK_ADMIN_PASSWORD` are used only at the very first start, while the database has no users yet. If
  PhotoRack had already started once, for example during a failed first attempt, the administrator from that
  start exists (`admin` unless you had set another name) and later changes to `.env` do nothing. Set a new
  password; it asks for it twice, and answers `user "X" not found` if the name is wrong:
  ```sh
  docker compose exec app photorack user reset-password admin
  ```
- **The generated password is lost** (it is printed only once): the same command.
- **Locked out after wrong passwords** (15 minutes, longer on repeats):
  `docker compose exec app photorack user unlock admin`
- **Sign-in fails with `403 Forbidden`** (browser console), or the password is right but you land on the
  sign-in page again: PhotoRack accepts sign-ins only at its own address, `https://` plus `PHOTORACK_DOMAIN`
  (or `PHOTORACK_BASE_URL`), and its sign-in cookie works only over HTTPS. Opening it as
  `http://nas.home:8082` or by IP address therefore fails. Open it at that address through your reverse proxy.
  To use it only at home over plain http, add to `.env` (passwords then cross your network unencrypted; never
  expose such an installation to the internet):
  ```sh
  PHOTORACK_BASE_URL=http://nas.home:8082     # exactly the address in the browser
  PHOTORACK_INSECURE_COOKIES=true
  PHOTORACK_LISTEN_ADDRESS=                   # all interfaces, or this server's address
  PHOTORACK_HTTP_PORT=8082
  ```
- **Start over** on a new installation that has nothing in it yet:
  ```sh
  docker compose down -v
  docker compose up -d
  ```
  `-v` deletes the database, the certificates and the generated keys, but not the photos: they stay in
  `PHOTORACK_DATA_HOST_DIR`. Never do this on an installation in use.
- **Stack managers** (Komodo, Portainer, Dockge, ...): put the settings into the manager's own environment
  field instead of a `.env` file of your own. Komodo, for example, writes that field into `.env` next to the
  compose file, so a file you put there yourself may be overwritten or ignored. Use an absolute path for `PHOTORACK_DATA_HOST_DIR`, because
  `./photos` would end up in the manager's own folder. Set the project name to `photorack` if you want the
  same volume names as with `docker compose`. The `init-state` service prepares the volumes and then stops
  (`Exited (0)`); that is correct, but a manager may show the stack as unhealthy because of it. In Komodo add
  `init-state` under Advanced > Ignore Services.

### What the stack does

Caddy is the only published service. By default (`PHOTORACK_TLS=off`) it listens on `127.0.0.1:8080` for
your reverse proxy and takes the client's address from that proxy's `X-Forwarded-For`, read from the right so
that a made-up value cannot win. With `auto` it gets and renews Let's Encrypt certificates and redirects HTTP to
HTTPS (ports 80, 443/tcp, 443/udp). The app container has no published port, runs as a non-root user with all
capabilities dropped, `no-new-privileges` and a read-only root filesystem, on a network without internet access.

The app trusts `X-Forwarded-For` only from the Caddy container (fixed subnet `172.29.0.0/24`, Caddy at
`172.29.0.2`, so `PHOTORACK_TRUSTED_PROXIES=172.29.0.2/32`; change subnet, addresses and that value together if
the subnet collides with your network). Never publish port 8080 of the app directly. Caddy does not log
requests (public-link tokens are part of URLs); container logs are rotated (5 x 10 MB). Caddy sets no timeouts
on request bodies or responses, so slow chunked uploads and long video edits are not cut off, and it limits
request bodies to 64 MB (uploads use 8 MiB chunks). Its configuration is the `CADDYFILE` block of the compose file.

### Using an existing photo folder

Point `PHOTORACK_DATA_HOST_DIR` at it. PhotoRack expects this layout under the data directory:

```
users/<username>/...   personal space of a user (sub-folders are albums)
shared/<Folder>/...    shared libraries
```

Move or copy your existing folders into `users/<username>/` (the folder is created when the user
is created) or `shared/`, for example `rsync -a ~/Pictures/ /srv/photos/users/anna/`, then fix
the ownership (see "Photos" above) or let the periodic scan pick them up (`photorack rescan` forces a
scan). Files outside `users/` and `shared/` are not indexed. The library stays plain files:
the app writes uploads, edits you save, deletions (moved to `.photorack/trash`) and its hidden
`.photorack/` directory. Take a backup before pointing the
app at a library you cannot afford to lose.

**Photos that are already there and the phone backup.** If the library already holds photos that a phone
will back up (for example a backup copied over from another NAS), the phone does not upload them again:
once the server has computed their checksums (Admin -> Server status shows the queue), it puts each of them
into the phone's backup folder as a reflink (btrfs, XFS, bcachefs, ZFS) or a hard link (ext4 and others; only
inside one user's space or inside the shared space), so they take no extra space. Admin -> Server status ->
Identical files shows what the filesystem supports, can scan the library for photos stored more than once and
make them share their space, and lists the last backup of every phone.

**SMB / NFS mounts.** Mount the share on the host (for example `/mnt/nas/photos`) with write
access for the container uid (`uid=1000,gid=1000` for CIFS, or matching ownership/`all_squash`
options for NFS) and set `PHOTORACK_DATA_HOST_DIR=/mnt/nas/photos`. The mount must be up before Docker
starts the stack (systemd `RequiresMountsFor=docker.service` or `x-systemd.automount`). Caveats:

- inotify does not see changes made by other clients on a remote filesystem, so new files added
  over SMB/NFS from another machine appear with the periodic scan, not within seconds. Lower
  `PHOTORACK_SCAN_INTERVAL` (for example `5m`) if you need faster pickup; files uploaded through the app
  or changed on the server itself are still noticed immediately;
- keep the state volume on local disk (it holds the SQLite database, which must not live on
  SMB/NFS);
- network latency makes the first scan and thumbnail generation slow, and a mount that
  disappears is handled safely (the scanner will not wipe the index when it sees no files).

Coming from Synology Photos? Its albums can be taken over too: [docs/SYNOLOGY.md](docs/SYNOLOGY.md).

### Updating

Back up first, then pull the new images (details, rollback and the safety checks are in
[docs/UPGRADING.md](docs/UPGRADING.md)):

```sh
docker compose pull
docker compose up -d
```

- Images are `ghcr.io/fozo/photorack` and `ghcr.io/fozo/photorack-ml`; pin a release with
  `PHOTORACK_VERSION=X.Y.Z` in `.env` (default `latest`). To build from source instead, clone the repository,
  uncomment the `build:` lines in `deploy/docker-compose.yml` and run `docker compose up -d --build` in `deploy/`.
- Before applying schema migrations the server takes a consistent database backup to `/state/backups`
  (last 5 kept) and refuses to start when that fails, and it refuses to start on a database from a newer
  release. `photorack backup --out FILE` makes a backup at any time, also while the server runs.
- **New versions** are detected in the administrator's browser (Admin > Updates, can be switched off), because the
  containers have no internet access. The server image bundles the Android app, so after the server is updated phones
  are offered the new app when something in it changed.

### Where is my data stored and is it persistent?

| Data | Location in the container | Persistent when |
|---|---|---|
| Photos and videos (the library) | `/photos` | `PHOTORACK_DATA_HOST_DIR` is bind-mounted there (the default compose file does this) |
| Database, `secret.key`, thumbnails, vault registry, DB backups | `/state` | the named volume `photorack-state` (or a host directory) is mounted there |

If either were missing, PhotoRack would write to the container's own layer and lose everything on the next
`up`. It therefore checks at start and every 5 minutes (Admin > Storage, `photorack storage status`):

- which filesystem each directory is on, whether it is the container's root overlay or tmpfs (flagged
  **NOT persistent**), read-only, and free space (warning below 5% or 2 GiB);
- identity markers (`/photos/.photorack/instance.json`, `/state/instance.json`, and the database share one random
  instance id). If the database knows the library but the marker is missing or different, the server enters
  **storage safe mode**: it stops scanning, deletes nothing, rejects library writes and shows a red banner to
  administrators (and a warning in the mobile app) until you fix the mount or accept the library
  (`photorack storage adopt`);
- a missing database next to an existing library is **not** silently replaced by a new empty one (override:
  `PHOTORACK_ALLOW_NEW_DB=true` or `photorack storage init-db`);
- a scan that would remove more than half of the indexed files waits for an administrator's confirmation.

A first install with both directories empty needs no configuration. `GET /api/v1/meta/health` returns
`ok`/`degraded` for monitoring without details; the container healthcheck stays healthy so that you can still
open the UI to fix the problem.

### Upgrading from PhotoFolder (before the rename)

The project was renamed from PhotoFolder to PhotoRack. Existing installations keep working:

- **Environment variables.** `PF_*` is now `PHOTORACK_*` (for example `PF_DATA_DIR` is
  `PHOTORACK_DATA_DIR`, `PF_ML_TOKEN` is `PHOTORACK_ML_TOKEN`). The server and the ML service still
  accept the old `PF_*` names as a fallback and log one deprecation warning listing them; the
  new name wins when both are set. Rename them in `.env` at your convenience, the fallback will be
  removed in a future release.
- **On-disk data is migrated automatically** at the first start of the server: `.photofolder` in the
  library becomes `.photorack`, vault descriptors `.photofolder-vault` become `.photorack-vault`,
  `photofolder.db` (with `-wal`/`-shm`) becomes `photorack.db`, and `photofolder.apk(.json)` in the
  app directory becomes `photorack.apk(.json)`. Each step is a rename and safe to repeat; what was
  migrated is logged. Take a backup first anyway.
- **Docker volume.** The compose project is now `photorack`, so the state volume is named
  `photorack_photorack-state` instead of `photofolder_pf-state`. Before the first `up`, copy the data over, for
  example:
  ```sh
  docker volume create photorack_photorack-state
  docker run --rm -v photofolder_pf-state:/from:ro -v photorack_photorack-state:/to alpine cp -a /from/. /to/
  ```
  (or set the volume's `name:` in `docker-compose.yml` to the old volume name).
- **Sessions.** The cookie names and the CSRF header changed (`X-PhotoRack-Request`), so everyone is signed
  out once; log in again. Web preferences stored in the browser are migrated automatically.
- **Mobile app.** The Android application id changed to `com.photorack.app`, so Android installs it as a
  separate app next to the old one: sign in again, set up backup again, and uninstall the old app
  afterwards. The old download URL `/download/photofolder.apk` redirects to `/download/photorack.apk`.

### Backups

Use Admin > Backups ([docs/BACKUP.md](docs/BACKUP.md)), or do it by hand:

Back up the photo directory (`PHOTORACK_DATA_HOST_DIR`), the state volume and `.env` (it holds
the secret key). Details and a consistent SQLite copy command are in "Backup advice" below. The
state volume lives under `/var/lib/docker/volumes/photorack_photorack-state/_data`; a simple way to
dump it:

```sh
docker run --rm -v photorack_photorack-state:/state:ro -v "$PWD":/backup alpine \
  tar czf /backup/photorack-state-$(date +%F).tgz --exclude=thumbs --exclude=transcode -C /state .
```

Also keep the `caddy-data` volume if you want to avoid re-issuing certificates after a rebuild
(Let's Encrypt rate limits apply).

## Faces and places

### Faces (optional, fully local)

Face recognition runs in the small `ml/` service (OpenCV YuNet face detection and ArcFace face
recognition, see `ml/README.md` for sources and licenses). The compose file starts it on the internal
network only: no published ports, no internet access, read-only filesystem, all capabilities
dropped. The ArcFace model may only be used non-commercially, so it is not part of the image: the
one-shot `ml-models` service downloads it once (about 290 MB, checked against a pinned SHA-256)
into the `ml-models` volume. Without it (no internet, or `ml-models` removed) the ML service uses the
SFace model built into its image, which tells look-alikes such as siblings apart less well. The app talks to it with a shared secret that is generated at the first start
(or set `PHOTORACK_ML_TOKEN`). Images are analysed from the already generated `md`
thumbnails and nothing is sent to any third party; embeddings stay in the app database.

- People are per user: each user's faces are grouped only over media that user can access, and
  names never leak between users. Rename, merge, hide, pick the cover or move single faces in
  the UI; manual choices are never overridden by the automatic grouping.
- Tuning: `PHOTORACK_FACE_THRESHOLD` (default 0.50, higher = stricter), `PHOTORACK_FACE_MIN_CLUSTER`
  (default 3 similar faces before a person is created) and `PHOTORACK_FACE_MIN_PX` (default 60: smaller
  faces are not grouped automatically).
- To run without faces, delete the `ml` service and the `PHOTORACK_ML_*` lines of the `app` service
  in `docker-compose.yml` (or leave `PHOTORACK_ML_URL` unset when running the server directly).
  The feature then disappears from the UI and all `/people` endpoints answer 404.
- Faces are compared with how a person looked around the date of the photo, so that a younger
  child's baby photos are not mixed up with an older brother's or sister's.
- Admin: `/admin/status` shows the ML service state, model and queue; `POST /admin/faces/reindex`
  re-detects all images. When the model changes (ArcFace downloaded, or `PHOTORACK_ML_MODEL=sface`
  set on the `ml` service), the images with faces are recognized again in the background; the people
  stay as they are until that is done, then they are grouped again once: names and manual
  assignments are kept.
- Development: run the service with the commands in `ml/README.md` and start the server with
  `PHOTORACK_ML_URL=http://127.0.0.1:8090 PHOTORACK_ML_TOKEN=...`.

### Places (offline)

GPS coordinates are resolved to country, region and city entirely offline from the GeoNames
`cities1000` dataset (a k-d tree in memory, nearest city within 50 km). The Docker image
contains the dataset (downloaded at build time, including Bulgarian names). Refresh it with
`docker compose exec app photorack geodata update` (writes to `$PHOTORACK_STATE_DIR/geonames`,
which wins over the bundled copy; a running server reloads it within minutes and back-fills
existing photos) or rebuild with `--no-cache`. Without a dataset places are simply empty.

Place names are provided by GeoNames (https://www.geonames.org), licensed under
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The attribution text is exposed as
`geodataAttribution` in `/api/v1/meta/info` and must stay visible in the UI wherever places are
shown.

## Running locally (development)

Requirements: Go 1.26+, `ffmpeg`, `ffprobe`, ImageMagick (`magick` or `convert`), `exiftool`.
Missing tools only disable the related features (the server logs a warning).

```sh
cd server
mkdir -p /tmp/photorack/data /tmp/photorack/state
PHOTORACK_LISTEN=127.0.0.1:8080 PHOTORACK_BASE_URL=http://localhost:8080 \
PHOTORACK_DATA_DIR=/tmp/photorack/data PHOTORACK_STATE_DIR=/tmp/photorack/state PHOTORACK_WEB_DIR=../web/dist \
PHOTORACK_INSECURE_COOKIES=true PHOTORACK_ADMIN_USERNAME=admin PHOTORACK_ADMIN_PASSWORD='a-long-dev-password' \
go run ./cmd/photorack serve
```

`PHOTORACK_INSECURE_COOKIES=true` is for plain-http local development only. When the web UI runs on a
Vite dev server, add its origin to `PHOTORACK_ALLOWED_ORIGINS` (for example `http://localhost:5173`).
Tests: `cd server && go vet ./... && go test ./...`.

## Configuration

All settings are environment variables; see the table in `docs/ARCHITECTURE.md`
(`PHOTORACK_LISTEN`, `PHOTORACK_BASE_URL`, `PHOTORACK_DATA_DIR`, `PHOTORACK_STATE_DIR`, `PHOTORACK_WEB_DIR`, `PHOTORACK_SECRET_KEY`,
`PHOTORACK_ADMIN_USERNAME/PASSWORD`, `PHOTORACK_SCAN_INTERVAL`, `PHOTORACK_WORKERS`, `PHOTORACK_TRANSCODE_ON_SCAN`, `PHOTORACK_RAW_CACHE_BYTES`,
`PHOTORACK_CPU_LIMIT`, `PHOTORACK_ML_CPU_LIMIT`,
`PHOTORACK_HWACCEL`, `PHOTORACK_HWACCEL_DEVICE`,
`PHOTORACK_REQUIRE_2FA`, `PHOTORACK_TRUSTED_PROXIES`, `PHOTORACK_INSECURE_COOKIES`, `PHOTORACK_TRASH_DAYS`,
`PHOTORACK_MAX_UPLOAD_BYTES`, `PHOTORACK_LOG_LEVEL`, plus `PHOTORACK_ALLOWED_ORIGINS`, and for faces `PHOTORACK_ML_URL`,
`PHOTORACK_ML_TOKEN`, `PHOTORACK_FACE_THRESHOLD`, `PHOTORACK_FACE_MIN_CLUSTER`, `PHOTORACK_FACE_MIN_PX`).

## Command line

```
photorack serve                                   run the server (default)
photorack user create --username X [--admin] [--password-stdin]
photorack user reset-password X [--password-stdin]
photorack user reset-2fa X
photorack user full-access X on|off   # superuser flag; effective with 2FA by app, or signed in with a passkey
photorack user set-admin X on|off                 administrator role (never removes the last admin)
photorack user unlock X                           clear the login lockout of X
photorack user allowed-ips X any|LIST            addresses or ranges X may be used from; "any" lifts the restriction
photorack security reset                          undo blocked addresses, captcha and lockout settings
photorack vault resync [ID]                       repair the vault registry after an interrupted password change
photorack healthcheck                             exit 0 if the local server answers
photorack rescan                                  index the library once and exit
photorack geodata update [--dir D] [--no-alt]     download the GeoNames place dataset
photorack version                                 print version, commit and build date
photorack backup --out FILE                       consistent online backup of the database
photorack storage status|adopt|confirm-scan|init-db   storage health and recovery (see "Where is my data stored")
```

In Docker: `docker compose exec app photorack user reset-2fa alice`.

## Library layout and direct filesystem drops

```
/photos                      (PHOTORACK_DATA_DIR)
  users/<username>/...       personal space of each user; sub-folders are albums
  shared/<Folder>/...        shared space; top-level folders are shared libraries
  .photorack/              app internals (trash, upload parts) - never scanned or shown
/state                       (PHOTORACK_STATE_DIR) database, thumbnails, transcodes, generated key
```

Creating a user creates `users/<username>/`. You can copy files straight into these folders
(`cp`, `rsync`, SMB/NFS share, Syncthing...) and they appear in the web and mobile apps:

- a recursive filesystem watcher notices changes within a couple of seconds (changes are debounced
  per directory, and files that are still being written are re-checked a few seconds later);
- a full scan runs at start and every `PHOTORACK_SCAN_INTERVAL` (default 30 minutes). This is the safety
  net for network mounts, where the kernel does not deliver change events for edits made on the
  remote side;
- moving or renaming files outside the app keeps thumbnails (they are keyed by a content
  fingerprint) and, when the watcher sees both halves of the move, also favorites and ids;
- hidden entries (names starting with `.`), `@eaDir`, `#recycle`, `$RECYCLE.BIN`, `lost+found`,
  `Thumbs.db`, `desktop.ini`, symlinked folders, symlinks pointing outside the data directory and
  unsupported file types are ignored;
- if the database is deleted, the whole index is rebuilt from the disk on the next start (users,
  shares, favorites and settings are of course lost; the bootstrap admin is recreated from the
  environment). Files on disk are never touched by the index.

If the data volume is unmounted at scan time the scanner refuses to wipe the index (it only removes
entries when it saw at least some files).

### inotify limit

The watcher needs one inotify watch per directory. Linux defaults can be low on large libraries.
If the log shows `inotify watch limit reached`, raise it on the **host** (it is a kernel setting,
not a container one):

```sh
echo 'fs.inotify.max_user_watches=524288' | sudo tee /etc/sysctl.d/60-photorack.conf
sudo sysctl --system
```

Directories that could not be watched are still covered by the periodic scan.

## Formats and the visibility filter

Images (jpg, png, gif, webp, heic, heif, avif, bmp, tiff, jxl), RAW (dng, cr2, cr3, nef, arw, raf,
orf, rw2 and more) and videos (mp4, mov, mkv, avi, webm, mts, ...). See `GET /api/v1/meta/formats`.
Each user can limit the visible extensions (for example "only JPEG, hide RAW") and hide RAW files
that have a JPEG with the same name in the same folder. Hidden files stay on disk and in the
index; they are just not listed, counted or searched.

Videos in browser-friendly formats (H.264/AAC in mp4/mov, VP8/VP9/AV1 in webm) are streamed as-is
with HTTP Range. Anything else (HEVC, MKV, AVI, ...) is transcoded on demand to H.264/AAC MP4 and
cached; `PHOTORACK_TRANSCODE_ON_SCAN=true` pre-transcodes. HEIC/AVIF/JPEG XL need ImageMagick with
libheif and libjxl (the Docker image has them, for thumbnails and edits); RAW previews are taken from
the embedded JPEG. Files that cannot be decoded get a 415 on their thumbnail and stay downloadable.

### Hardware video encoding

Transcoding a video for playback can use an Intel or AMD GPU (VAAPI): the GPU decodes, scales and
encodes, which takes the CPU from fully busy to almost idle (measured on an Intel Tiger Lake laptop iGPU:
about 2 s of CPU time instead of 66 s for 30 s of 1080p HEVC). It matters most on small servers
(Intel N100 and similar). Edits and thumbnails stay on the CPU.

1. The host needs the GPU's render node: `ls -l /dev/dri/` shows `renderD128` (with two GPUs also
   `renderD129`; `ls -l /dev/dri/by-path/` tells which is which).
2. Use `docker-compose.gpu.yml` as your `docker-compose.yml` (see Installation) and set in `.env` the group that
   owns the device: `PHOTORACK_RENDER_GID=` the output of `stat -c '%g' /dev/dri/renderD128` (and
   `PHOTORACK_GPU_DEVICE` when it is not `renderD128`).
3. `docker compose up -d`
4. Check: Admin > Server shows `video encoding: VAAPI (/dev/dri/renderD128)`. If it says
   `software`, the log tells why: `docker compose logs app | grep hardware`.

Without Docker set `PHOTORACK_HWACCEL=vaapi` (and `PHOTORACK_HWACCEL_DEVICE` if needed); ffmpeg needs
VAAPI support and the driver (`intel-media-driver` for Intel since Broadwell, Mesa's
`mesa-va-drivers`/`mesa-va-gallium` for AMD).

- **Intel**: works with the published images (amd64).
- **AMD**: its driver needs Mesa with LLVM (about 220 MB), so the published images leave it out.
  Build from source with the `build:` line of `init-state` and `app` in `deploy/docker-compose.gpu.yml`
  written as `build: {context: .., args: {GPU_DRIVERS: "intel amd"}}`, then `docker compose -f
  docker-compose.gpu.yml up -d --build` in `deploy/`.
- **NVIDIA** (NVENC) is not supported yet; the image's ffmpeg is built without it.
- **Raspberry Pi and other arm64 boards**: software encoding only.

The server tries the GPU at start with a one-second test clip and stays on the CPU when that fails.
A file the GPU cannot decode is encoded from a CPU decode, and if the GPU fails on a file it is
redone on the CPU, so turning this on never costs a video.

## Security notes

- Designed to be exposed to the internet, but only behind HTTPS: use the provided Caddy setup or
  your own TLS reverse proxy. Set `PHOTORACK_BASE_URL` to the public https URL; cookies are then
  `__Host-` prefixed, `Secure`, `HttpOnly`, `SameSite=Strict`.
- Passwords use argon2id; TOTP secrets are AES-256-GCM encrypted with `PHOTORACK_SECRET_KEY` (or an
  auto-generated key file in the state directory); session tokens and recovery codes are stored hashed;
  TOTP codes cannot be replayed. Login, 2FA and public-link passwords are rate limited with
  progressive lockout keyed by (IP, username) (5 failures lock for 15 minutes, doubling on
  repeats), so an attacker cannot lock a user out from other addresses; a looser per-username cap
  does not apply to devices that logged in before (signed known-device token). If someone is
  locked out anyway: `photorack user unlock <name>`. The number of attempts and the length of the first
  block are settings under Admin > Security, which also lists and ends current blocks.
- **Captcha** (Admin > Security, off by default): after two wrong attempts or at every sign-in the
  browser or app solves a small proof of work by itself. It uses no outside service. It makes guessing
  expensive rather than impossible, so keep 2FA on as well. App versions older than the server cannot
  solve it and cannot sign in when it is asked for.
- **Blocked addresses** (Admin > Security): addresses and CIDR ranges that get nothing from this
  server, shared links included. If you block yourself: `photorack security reset`.
- **Allowed addresses per account** (Settings > Security, or Admin > Users for somebody else): the account
  works only from the listed addresses and ranges, for example an administrator only from home or over the
  VPN. Elsewhere the right password looks wrong and open sessions are refused. Public links are not
  affected. If your address changes and you are locked out: `photorack user allowed-ips <name> any`.
  Needs a correct `PHOTORACK_TRUSTED_PROXIES` behind a proxy.
- **Notifications** (Admin > Security, off by default) about sign-ins from new devices or addresses,
  browser sessions that turn up at a new address, repeated wrong passwords, account and security
  changes, and optionally every sign-in and public links. They go out by e-mail (SMTP), ntfy, Pushover
  or a webhook to any address. Messages hold the event, user, address, device and time, never photo or
  folder names; keep in mind that a public service such as ntfy.sh sees them. Tokens and passwords are
  stored encrypted with `PHOTORACK_SECRET_KEY`.
- **Trusted proxies.** `X-Forwarded-For` is only honoured from `PHOTORACK_TRUSTED_PROXIES` (default
  loopback; the compose file trusts only the Caddy container, `172.29.0.2/32`). With the compose
  file and your own proxy in front of it nothing needs changing: Caddy accepts the proxy's header
  and passes on exactly one address, as long as the proxy sets `X-Forwarded-For $remote_addr`.
  Without the compose file, put your proxy's address there, otherwise all clients
  share the proxy address (and one attacker can trip the per-IP limits for everybody). Do not
  publish the app port.
- **2FA.** Enable `PHOTORACK_REQUIRE_2FA=true` (the compose example default). "Full access" (reading
  every user's space) is only effective for accounts with 2FA by app or when signed in with a passkey, and only a full-access admin can
  change the password, 2FA, disabled or admin state of such an account. The bootstrap
  `PHOTORACK_ADMIN_PASSWORD` must be long and not a placeholder, and should be removed after first login.
- **Network isolation.** In the compose file the app and ML service sit on an `internal: true`
  network with no internet access; only Caddy reaches the outside, and `egress`, a proxy that connects
  only to the backup addresses you list in `PHOTORACK_EGRESS_ALLOW`.
- **Vaults.** Decrypted scratch data goes to `PHOTORACK_VAULT_TMP`, a tmpfs in compose (the server warns
  at startup if it shares a filesystem with the state directory). Save the recovery key when
  creating a vault: without it and the password the content is unrecoverable. Encrypting an
  existing folder cannot securely erase the old plaintext on SSDs or copy-on-write filesystems;
  create vaults empty and upload into them where possible. Enrolling a device key needs the vault
  password. After an interrupted password change run `photorack vault resync`.
- Uploads keep `PHOTORACK_MIN_FREE_BYTES` (1 GiB) of the data volume free; the container healthcheck is
  `photorack healthcheck`.
- Every API path is a virtual path validated and resolved server side; real paths are never
  exposed, `..`, control characters and symlink escapes are rejected, and every media id is checked
  against the caller's permissions. Originals are served with `Content-Security-Policy: sandbox`
  and `nosniff`; SVG is not supported. No CORS headers are sent.
- The Docker image runs as a non-root user (uid 1000 by default, `PHOTORACK_UID`/`PHOTORACK_GID` in compose) under tini, subprocesses are executed without a shell with
  timeouts, and `deploy/imagemagick-policy.xml` limits resources and allows only needed coders.
- Keep `PHOTORACK_SECRET_KEY` (or `state/secret.key`) safe; losing it makes enrolled 2FA unusable
  (reset with `photorack user reset-2fa`).
- Public links use 256-bit random tokens, can expire, can be password protected and are read-only.

## Backup advice

The simplest way is **Admin > Backups**: scheduled copies of the database and, if you want, the photos to another
disk, another computer (SFTP) or S3, with versions, encryption and restore by date. See
[docs/BACKUP.md](docs/BACKUP.md). To do it with your own tools:

1. **The library (`/photos`) is the valuable part.** Back it up like any file tree (restic, borg,
   rsync, ZFS/btrfs snapshots), offsite. Include `.photorack/trash` if you want deleted items
   restorable from backup.
2. Back up the **state volume** as well: it has users, shares, favorites, settings and the
   generated secret key. Thumbnails and transcodes inside it are disposable caches (the `thumbs/`
   and `transcode/` folders can be excluded and will be regenerated).
   For a consistent database copy use `photorack backup --out FILE` (works while the server runs) or
   `sqlite3 /state/photorack.db ".backup /backup/photorack.db"`; never copy a live `photorack.db` file.
3. Test a restore occasionally, including starting the server on the restored data.

## License

PhotoRack is licensed under the GNU Affero General Public License v3.0 (AGPL-3.0-only); see
[LICENSE](LICENSE). If you run a modified version as a network service you must offer its source to
the users of that service.

### Third-party components

- **Face models** (downloaded and verified by SHA-256 when the `ml/` image is built, not stored in this
  repository), both from the [OpenCV Zoo](https://github.com/opencv/opencv_zoo) at the commit pinned in
  `ml/Dockerfile`: YuNet face detector (`face_detection_yunet_2023mar.onnx`, MIT License) and SFace face
  recognition (`face_recognition_sface_2021dec.onnx`, Apache License 2.0).
- **ArcFace face recognition model** (`w600k_r50.onnx` from the `buffalo_l` pack of
  [InsightFace](https://github.com/deepinsight/insightface)): neither stored in this repository nor in the
  images. Each installation downloads it from InsightFace's own release (the `ml-models` service). InsightFace
  provides its pretrained models for **non-commercial research purposes only**; use the SFace fallback
  (`PHOTORACK_ML_MODEL=sface`, and remove `ml-models`) where that does not fit.
- **GeoNames** place data (`cities1000`, admin1 codes, country info and alternate names), licensed under
  [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/); attribution to GeoNames
  (https://www.geonames.org) is required and shown in the app.
- **Film looks** of the RAW editor (`server/internal/develop/films/*.png`) come from the
  [RawTherapee Film Simulation Collection](https://rawpedia.rawtherapee.com/Film_Simulation) by Pat David, Pavlov
  Dmitry and Michael Ezra, licensed under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/), reduced in
  size. Film names are trademarks of their owners and only say which film a look imitates.
- **OpenStreetMap** map tiles are (c) OpenStreetMap contributors, available under the
  [ODbL](https://opendatacommons.org/licenses/odbl/); the maps show the required attribution.
  Tiles are loaded from the public OpenStreetMap tile servers, whose
  [tile usage policy](https://operations.osmfoundation.org/policies/tiles/) applies.
- **Leaflet** (web maps) is BSD-2-Clause.
- The Go, npm and pub (Flutter) dependencies are distributed under their own licenses; see their
  respective modules and `go.sum`, `web/package-lock.json` and `mobile/pubspec.lock`.
