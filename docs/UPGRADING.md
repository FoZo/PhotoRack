# Upgrading PhotoRack

PhotoRack follows [Semantic Versioning](https://semver.org/). The current version is in the `VERSION`
file, shown in Settings > About and in Admin > Updates, and printed by `photorack version`. What changed is in
[CHANGELOG.md](../CHANGELOG.md).

## 1. Back up first

With a backup in Admin > Backups ([BACKUP.md](BACKUP.md)) press **Copy now** and you are done. By hand:

Two things hold your data, and both need a backup:

| What | Where (Docker Compose) | Notes |
|---|---|---|
| The photo library | `PHOTORACK_DATA_HOST_DIR` (mounted at `/photos`) | The valuable part. Back it up like any file tree. |
| The state | the named volume `photorack_photorack-state` (mounted at `/state`) | `photorack.db` (users, shares, albums, favorites, settings, vault registry), `secret.key`, `instance.json`, `backups/`. Thumbnails and transcodes inside are disposable. |
| `.env` | next to the compose file | holds `PHOTORACK_SECRET_KEY` if you set it |

A consistent database copy while the server runs (never copy a live SQLite file with `cp`):

```sh
docker compose exec app photorack backup --out /state/backups/manual-$(date +%F).db
```

`photorack backup --out FILE` uses SQLite's online snapshot (safe while the server runs, mode 0600, refuses to
overwrite). It is also the building block for regular backups, for example a daily cron job on the host that
runs the command above and then copies `/state/backups/` and the photo directory offsite. To dump the whole
state volume as an archive:

```sh
docker run --rm -v photorack_photorack-state:/state:ro -v "$PWD":/backup alpine \
  tar czf /backup/photorack-state-$(date +%F).tgz --exclude=thumbs --exclude=transcode -C /state .
```

The server also takes a database backup by itself before every schema migration (see 3).

## 2. Update

With the published images (the default compose file):

```sh
cd photorack                 # the folder with docker-compose.yml
docker compose pull
docker compose up -d
docker compose logs --tail 50 app
```

Run the commands in the folder with `docker-compose.yml` and `.env` (`deploy/` in a repository checkout; run `git pull`
first there). The compose file itself rarely changes; the changelog says when to download a new one.

**Compose files from 1.4.2 on listen only on `127.0.0.1:8080` by default**, for your own reverse proxy. If
PhotoRack does HTTPS itself (ports 80/443, as with the compose file of 1.4.1 and earlier), add these lines to
`.env` before you take a newer compose file or `git pull` a checkout, otherwise the site goes offline:

```sh
PHOTORACK_TLS=auto
PHOTORACK_LISTEN_ADDRESS=
PHOTORACK_HTTP_PORT=80
PHOTORACK_HTTPS_PORT=443
```

`PHOTORACK_VERSION` in `.env` chooses the release (`latest` by default). Pin it (for example
`PHOTORACK_VERSION=1.4.0`) if you want upgrades only when you decide. The app and ML containers have no internet
access by design, so the images are pulled by Docker on the host, not by PhotoRack.

**Security fixes without a new version.** Every day GitHub scans the images of the latest release. When
a system package in them (ffmpeg, ImageMagick, OpenSSL, ...) has a published fix for a high or critical
vulnerability, the release is rebuilt from the same source with the fixed packages and pushed again under
`X.Y.Z`, `X.Y` and `latest`, plus a dated tag `X.Y.Z-YYYYMMDD` that never moves. Nothing in your data or
database changes, so taking such a rebuild is just the usual `pull` and `up -d`. To roll back to the
previous build, pin the dated tag of that build (`PHOTORACK_VERSION=1.4.0-20270105`). Vulnerabilities in
PhotoRack's own dependencies (Go, npm, Python packages) need a code change and arrive as a normal release.
The scan also covers the Caddy image of the compose files (`caddy:2`, which a `pull` keeps on the newest
Caddy 2.x). Whatever it finds is listed in an open GitHub issue labelled `security`, with a comment when a
rebuild is published; subscribe to it, or watch the repository, to be told.

To take these rebuilds automatically, run the pull once a week, for example with cron on the host:

```sh
# crontab -e   (Sundays 04:30; keep PHOTORACK_VERSION pinned to the release you want to stay on)
30 4 * * 0  cd /path/to/photorack && docker compose pull -q && docker compose up -d
```

With `PHOTORACK_VERSION=latest` the same line also installs new releases, including their database
migrations (a backup is taken first, see section 3); pin a version if you want to decide on those yourself.

**1.7.0 adds a service to the compose file.** Faces are recognized with the ArcFace model, which the new
one-shot `ml-models` service downloads into the new `ml-models` volume (the ML container itself still has no
internet access), and the ML memory default rises to 1.5 GB. Take the new compose file, or, if you keep your
own, copy the `ml-models` service, the `ml-models` volume, the `ml-models:/cache:ro` volume line and the
`ml-models` entry of `depends_on` of the `ml` service from it. Without them everything keeps working with the
older SFace model (the ML log says so). After the change every image with faces is recognized again in the
background (Admin > Server status shows the queue); the people stay as they are until that is done, then they
are grouped again once, keeping names and manual assignments.

**Being told about new versions.** The server cannot look for updates itself (no egress). Instead, an
administrator's browser asks GitHub (`api.github.com`, no credentials, no referrer) for the latest release when
Admin > Updates or any admin page is open, at most every 12 hours. When a newer version exists the Admin entry
shows a badge and Admin > Updates shows the release notes and these commands. Switch it off with the
"Check for updates" setting (Admin > Updates; default on).

**Building from source** instead of using the images: in `deploy/docker-compose.yml` uncomment the
`build:` lines of `init-state`, `app` and `ml`, then:

```sh
git pull && cd deploy
docker compose up -d --build
```

To bundle the matching Android app, build it first (`deploy/build-apk.sh` writes `app-dist/photorack.apk` and
`app-dist/photorack.apk.json`); `docker build` copies both into the image.

**Without Docker Compose.** Stop the server, replace the binary and the web files, start it. Migrations and the
automatic backup work the same way; set `PHOTORACK_STATE_DIR` as usual.

## 3. What happens at start (migrations)

1. If the database schema is newer than the program knows (you started an older version after a newer one), the
   server **refuses to start** and does not touch the database. Run the newer version again or roll back as
   described below.
2. If migrations are pending, the server first writes a consistent backup (SQLite `VACUUM INTO`, correct for
   a WAL database) to `/state/backups/photorack-<fromSchema>-to-<toSchema>-<UTC time>.db` (mode 0600; the
   newest five are kept) and logs it. **If the backup cannot be written the server refuses to start** and says
   why (disk full? permissions?). Only if you accept the risk, set `PHOTORACK_SKIP_MIGRATION_BACKUP=true`.
3. The migrations run, then the library scan, then the server listens.

Admin > Updates shows the schema number and the last pre-upgrade backup.

## 4. Rolling back

Schema migrations are one-way, so a rollback means restoring the database backup made before the upgrade:

```sh
docker compose stop app
# put the pre-upgrade database back (pick the file from /state/backups; -to-<N> says what it was upgraded to)
docker compose run --rm --no-deps --entrypoint sh app -c \
  'ls -l /state/backups; rm -f /state/photorack.db-wal /state/photorack.db-shm; cp /state/backups/photorack-9-to-10-XXXX.db /state/photorack.db'
# pin the old version in .env: PHOTORACK_VERSION=1.2.0
docker compose up -d
```

Changes made between the backup and the rollback (new shares, albums, users) are lost; photos are never
affected because the library is not touched by migrations.

## 5. Safety checks you may meet

- **Storage safe mode** (red banner in the admin UI, `storage_unavailable` errors, Storage page): the photo
  library is not the one this installation was created with (volume not mounted, other library mounted). Nothing is
  deleted. Mount the right directory and press Re-check, or `photorack storage adopt` if the library really is new.
- **Refusing to create a new database**: the database file is missing but a marker shows that the installation
  existed (state volume not mounted?). Fix the mount; to start empty on purpose set `PHOTORACK_ALLOW_NEW_DB=true`
  or run `photorack storage init-db`.
- **Scan waits for confirmation**: a scan would remove more than 50% of the indexed files
  (`PHOTORACK_SCAN_MAX_MISSING_PERCENT`). Confirm in Admin > Storage or `photorack storage confirm-scan`.
- **Not persistent** warnings: the library or the state directory is on the container's own layer or on tmpfs.
  Fix the mounts before you upload anything you care about.

`docker compose exec app photorack storage status` prints the full report.

## 6. Upgrading from PhotoFolder

See the section "Upgrading from PhotoFolder (before the rename)" in the [README](../README.md#upgrading-from-photofolder-before-the-rename).

## 7. The mobile app

The server image contains the Android app that belongs to it. The app's version is the release in which the app last
changed, so it can be lower than the server's (server 1.16.1 with app 1.16.0): that app is up to date. After the server is updated, the app asks
`/api/v1/meta/app` on start and offers the update when the bundled `versionCode` is higher than the installed one
(Settings > Check for updates does the same on demand). The APK is verified against its sha256 before Android's
installer opens. The app warns when it talks to a server older than the app's minimum (1.3.0), when the server uses
a newer API major, and when the server's photo library is unavailable. An APK you publish into
`PHOTORACK_APP_DIR` is used when its `versionCode` is at least that of the bundled one.

iOS: set `PHOTORACK_IOS_APP_URL` to a TestFlight/App Store link.

## 8. For maintainers: cutting a release

Which number to increase (`MAJOR.MINOR.PATCH`), the highest row that applies wins:

| Number | When | Example |
|---|---|---|
| MAJOR (2.0.0) | updating needs manual work, or something existing stops working | a removed setting, an API change that breaks older apps |
| MINOR (1.5.0) | a new feature that users or administrators see in the app | albums, notifications, a new settings page |
| PATCH (1.4.1) | everything else | bug fixes, dependency updates, installation, documentation, small improvements |

Not every merged change needs a release: collect them under `[Unreleased]` in `CHANGELOG.md`. A security fix is
released right away, as a PATCH.

1. Set the new version in `VERSION`. Only when the app changed since the previous release, set it in
   `mobile/pubspec.yaml` too (`X.Y.Z+build`, increase the build number); otherwise leave that file alone.
   `deploy/check-version.sh` tells you which one applies and must pass. Move the `[Unreleased]` notes of `CHANGELOG.md` under `## [X.Y.Z]`.
2. One time: add the repository secrets `ANDROID_KEYSTORE_BASE64` (`base64 -w0 release.jks`),
   `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_PASSWORD` (the key alias is not secret: set it as the repository
   variable `ANDROID_KEY_ALIAS` under Settings > Secrets and variables > Actions > Variables; it defaults to `photorack`). The release fails (instead of shipping a
   debug-signed APK) when one is missing. Keep the keystore backed up: with a different key phones cannot update.
3. `git tag vX.Y.Z && git push origin vX.Y.Z`. The workflow builds the signed APK, pushes
   `ghcr.io/fozo/photorack` and `ghcr.io/fozo/photorack-ml` (`X.Y.Z`, `X.Y`, `latest`, amd64 and arm64, APK bundled)
   and creates the GitHub Release with the APK, its sha256 and the changelog notes.
4. First time only: set the GHCR packages to public (GitHub > your profile/org > Packages > photorack and
   photorack-ml > Package settings > Change visibility) so servers can pull without credentials.
