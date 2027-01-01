# PhotoRack - Architecture

Self-hosted photo and video library in the spirit of Synology Photos and Immich, but the
**filesystem is the source of truth**: folders are albums, and files are picked up no matter
how they arrive (web upload, mobile backup, SMB/NFS share, rsync, `cp` on the server).
The database is only an index/cache plus users, settings, shares and favorites (media and folders). Deleting the
database and restarting must rebuild the whole library index from disk (users/shares/settings
excepted).

The app is meant to be exposed to the public internet, so security is a first-class requirement.

## Components

| Dir       | What                                   | Tech                                                       |
|-----------|----------------------------------------|------------------------------------------------------------|
| `server/` | API server, indexer, media workers      | Go 1.23+, chi, SQLite (modernc.org/sqlite, no CGO), fsnotify |
| `web/`    | Web UI (SPA)                            | React 18 + TypeScript + Vite, TanStack Query, React Router |
| `mobile/` | Android (priority) + iOS app            | Flutter 3 / Dart                                           |
| `deploy/` | Docker image, compose, reverse proxy    | Docker, Caddy (behind your proxy, or automatic HTTPS)      |
| `docs/`   | This file and `API.md` (the contract)   |                                                            |

`docs/API.md` is the single contract between server, web and mobile. Any change to it must be
reflected in all three.

## Storage layout

```
$PHOTORACK_DATA_DIR/                 (the photo library; can be an SMB/NFS export too)
  users/<username>/...        personal space of each user (folders = albums)
  shared/...                  shared space (top-level folders = shared libraries)
  .photorack/               app-internal, never shown, never scanned
    trash/<trashId>/          deleted items (same filesystem -> atomic rename)
    uploads/<uploadId>.part   in-progress chunked uploads
    instance.json             identity marker of this library (see "Storage health")
$PHOTORACK_STATE_DIR/                (app state, can be on fast local disk)
  photorack.db              SQLite (WAL)
  instance.json             identity marker (same instance id as in the DB and in the data dir)
  backups/                  pre-migration database backups (last 5), see "Releases and upgrades"
  backup/                   work files and the SSH key of Admin > Backups, see "Server backups"
  restore-pending/          a restored database waiting for the restart
  thumbs/<fp[0:2]>/<fp>-<size>.webp
  transcode/<fp[0:2]>/<fp>.mp4
  raw/<fp>-<half|full>.raw16  decoded RAW images for the RAW editor, least recently used ones go first
```

- Every entry whose name starts with `.` (and `@eaDir`, `#recycle`, `$RECYCLE.BIN`, `lost+found`,
  `Thumbs.db`, `desktop.ini`) is ignored by the scanner and invisible in the API.
- `fp` (fingerprint) = hex sha256 of (file size || first 64 KiB || last 64 KiB). Cheap to compute,
  survives renames/moves done outside the app, so thumbnails are not regenerated after a move.
- `sha1` of the full content is computed in the background (low priority) and is used for
  mobile backup de-duplication, for showing identical files once in the timeline, search, memories
  and the map (`library.Query.Collapse`; folders still show every copy), and by the duplicate scan.

### Identical files (`internal/dedupe`)

The same photo is often kept twice: an old backup copied over from another NAS and the phone backup
of the same pictures. When a phone backs up a file the server already has (same sha1, visible to the
user), `placeExisting` puts it into the backup folder without receiving it again, and without
taking the space twice:

- **reflink** (`FICLONE`): a new, independent file whose blocks are shared until one side changes.
  btrfs, XFS (reflink=1, the default since xfsprogs 5.1), bcachefs, ZFS 2.2+ with block cloning.
- **hard link**: the same file under a second name. Used only when reflink is impossible and only
  inside one space (`users/<name>` or `shared`), so a user never holds a name of another user's file.
  Safe here because PhotoRack never rewrites a library file in place (metadata edits write a new
  file and rename it).
- **copy**: only when the administrator allows it (takes the space again).

Mode `auto` (default) picks per filesystem pair at the first attempt and remembers the result;
`reflink` never makes hard links; `off` only counts the file as backed up (the copy elsewhere).
Deleting any of the copies never deletes another one. The duplicate scan (Admin -> Server status)
groups the library by sha1; "Deduplicate" lets the kernel share the blocks of identical files
(`FIDEDUPERANGE`, which compares the bytes itself; files already sharing blocks are detected with
`FIEMAP` and skipped) and, where that is not supported, turns copies inside one space into hard links
after a byte comparison. With "share blocks of new uploads" on, every finished upload is merged with an
identical file in the background (reflink filesystems only). Settings live in kv `dedupe_settings`.

Each backup run of the app ends with `POST /backup/report`; the last run of every phone (counts,
up to 20 errors) is listed for the administrator (`backup_devices`).

## Virtual paths and permissions

The API never exposes real disk paths. Everything is addressed with *virtual paths*:

| Virtual path               | Real path                           | Who                                          |
|----------------------------|-------------------------------------|----------------------------------------------|
| `/personal/...`            | `users/<me>/...`                     | owner only (write)                            |
| `/shared/...`              | `shared/...`                         | per shared ACL (rights sets, see below)       |
| `/with-me/<shareId>/...`   | target of a user/group share         | grantee(s), permission from the share         |

- **Shared space ACL (groups + per-folder rules).** The shared space is common to everybody by
  default, and the admin restricts or extends it per folder:
  - **Groups** are admin-managed; a user can be in many groups. The built-in group **Everyone**
    (id 1) implicitly contains every user, cannot be deleted or have members edited.
  - **Rules** are `(folder, subject, rights)` where folder is `/shared` or ANY folder or
    subfolder below it, subject is a user or a group, and rights is a set of:
    `read` (browse, view, download), `create` (upload, new folders, save edits as copy),
    `edit` (modify existing files: editor overwrite, date change), `move` (move, rename),
    `delete` (move to trash, restore from trash), `share` (public links of that folder).
    Every non-empty set implies `read`. An EMPTY set is an explicit "no access" rule.
    UI presets: No access `[]`, Viewer `[read]`, Contributor `[read,create]`,
    Editor `[read,create,edit,move]`, Manager `[read,create,edit,move,delete,share]`.
  - **Resolution** for user U on real path P inside `shared/`: walk from P's folder upward to
    `shared`; the first (deepest) folder that has at least one rule applying to U decides:
    a rule for U personally wins over group rules; otherwise the UNION of the rights of U's
    group rules at that folder (Everyone included) applies. No applicable rule anywhere -> no
    access. Admins always have all rights on the whole shared space (they manage it).
  - **Operation -> required right**: view/thumb/original/download/zip/favorite: `read` on the
    item's folder; upload, mkdir: `create` on the target folder; edit with saveMode copy:
    `create`; edit overwrite and PATCH takenAt: `edit`; rename: `move` on the item's parent;
    move: `move` on source parent + `create` on destination; copy: `read` on source + `create` on
    destination; upload/move/copy with conflict `overwrite`: additionally `edit` on destination;
    delete: `delete` on the parent; trash items of shared locations are visible to and restorable
    by users with `delete` on the original parent; public link: `share`.
  - Personal space owner has all rights. User/group shares of personal folders carry a rights
    set the same way (presets in the share dialog).
  - **Closed by default**: a fresh install has NO rules, so nobody except admins sees anything in
    the shared space until the admin grants rights. The `/shared` root entry is only shown to a
    user who can reach something inside it.
  - **Traversal**: when U has no rights on a folder but some descendant grants rights, the
    folder is still listed and browsable with `permission:"none"` (all rights false); its listing contains only the
    subfolders that lead to accessible content and no media.
  - **Listings** (timeline, search, map, memories, favorites, counts, covers) only include media
    whose folder resolves to a set containing `read`. Implemented in SQL as readable subtree prefixes minus
    nested denied subtrees (re-granted subtrees appear as their own prefixes).
  - **Path maintenance**: rename/move done through the API rewrites ACL, share and link paths
    (prefix rewrite) in the same transaction. Rules whose folder no longer exists (deleted, or
    renamed outside the app) are kept, flagged `missing:true` in the admin API/UI, and can be
    re-pointed or deleted. Restoring a folder from trash re-activates its rules.
- **Full access (superuser)**: a separate user flag `fullAccess` (independent of `isAdmin`; an
  admin without it cannot see other users' personal spaces). A full-access user has ALL rights on
  the entire library, including every user's personal space, exposed as virtual paths
  `/users/<username>/...` (real `users/<username>/...`); `/users` lists all users' spaces and
  appears in the browse root only for them. It is effective ONLY while the account has TOTP
  enabled or in a session made with a passkey (`sessions.passkey`); otherwise the flag is dormant
  and the UI explains why. An account secured by a passkey only cannot change its second factor or
  passkeys from a password session (`passkey_needed`), or the password alone would lead there. It can be granted/revoked only
  by another effective full-access user or the CLI (`photorack user full-access <name> on|off`);
  the bootstrap admin gets it. A full-access user can never remove it from the last remaining
  full-access account through the API. Entering another user's space is audit-logged
  (`private_space_access`, at most once per target user per session per hour), as are
  grants/revocations. Every user can see which accounts have full access (`/meta/privacy`).
  Listing scope `library` (whole library) is available only to full-access users.
- **Signing in as another user**: an administrator with effective full access can open the site as
  an ordinary user (not another administrator or full-access account) and change things in their
  place. It is a session of that user with `sessions.parent_id` = the administrator's own session:
  it ends with it, after 8 hours, and at the next request once `auth.CanActAs` no longer holds. The
  administrator's cookie waits in `<session cookie>_own`. Password, second factor, passkeys,
  sessions, allowed addresses and vaults stay out of reach. The audit log has `login_as` /
  `login_as_end`, and writes `user (by admin)` for what is done meanwhile.
  Details: media ids of any user's files are accessible (the returned `path` is `/users/<name>/...`
  unless it is the caller's own file, which stays `/personal/...`); uploads into another user's
  space are not counted against any quota; the trash lists, restores and purges the items of ALL
  users' spaces (originalPath `/users/<name>/...`), restore returns a file to its original place;
  public links may point to any reachable path and are re-checked on every access, so they stop
  working (404) while the owner is not effectively full-access; an album owned by a full-access
  user may contain any media and shows foreign files only while that access lasts. People are
  clustered per user; for an effective full-access user the clustering input is the whole library
  (so `/people?scope=library` can list people from every space) while the default `/people` view
  still counts only media of the `all` scope. `scope=library` listings are not audited per target
  user (only `/users/...` browsing and media-id access are).
- User shares: an owner shares a folder in `/personal` with another user or with a group
  with a rights set (same rights as above; `share` is not grantable on received shares, i.e.
  recipients cannot create public links of someone else's personal folder). Group shares apply to the group's current members (Everyone = all users).
- Public links: token-based read-only (optionally downloadable, password-protected, expiring)
  access to one folder or one file.
- Media items also have numeric ids. Access to `/api/v1/media/{id}/...` is checked by resolving the
  id to its real path and verifying the user can reach that real path through *some* virtual root.
  The returned `path` is the best virtual path for the caller (personal > shared > with-me).

## Indexer

1. **Full scan** at start and every `PHOTORACK_SCAN_INTERVAL` (default 30m): walk `users/*` (only dirs of
   existing users) and `shared/`, diff against DB by (path, size, mtime). New/changed -> metadata +
   thumbnail jobs; missing -> removed from index (thumbs kept until GC finds no fingerprint uses them).
2. **Watcher**: fsnotify on every directory (recursive, adds watches for new dirs). Events are
   debounced per directory (2s) and trigger a scan of just that directory. Files whose size or mtime
   still changes are re-checked later (write in progress). fsnotify does not work for changes made
   on the remote side of network mounts, which is why the periodic scan exists.
3. Changes done through the API update the index immediately (no waiting for the watcher).
4. Index changes are broadcast over Server-Sent Events (`/api/v1/events`) so UIs refresh live.

## Media pipeline (workers with bounded concurrency, all subprocesses with timeouts)

Background work (metadata, thumbnails of the queue, hashes, face detection, pre-transcoding) follows the
limits an administrator sets in Admin -> Server status (`internal/load`, kv `processing_settings`): jobs at once
(1..#cpu, default `PHOTORACK_WORKERS`), low priority (programs started for it run under `nice -n 15`) and
when it runs (always, between two times of day in server time, or paused). Changes apply without a restart.
Work somebody waits for (a thumbnail being viewed, a video being played) is not limited. A hard cap for a
whole container is Docker's `cpus:` (`PHOTORACK_CPU_LIMIT`, `PHOTORACK_ML_CPU_LIMIT`).

- **Metadata**: `exiftool -stay_open` batch mode, `-json -n`. Taken date = DateTimeOriginal >
  CreateDate > MediaCreateDate > file mtime. Also width/height (orientation-aware), camera make/model,
  lens, ISO, exposure, f-number, focal length, GPS lat/lon, duration, video codec.
- **Thumbnails** (`sm` 360px long edge, `md` 1280px, `lg` 2560px, WebP):
  - normal images and HEIC/AVIF: ImageMagick (`magick` or `convert`, auto-detect), auto-orient, strip.
  - RAW: extract embedded JPEG with exiftool (`-JpgFromRaw`, then `-PreviewImage`), then ImageMagick;
    fallback to ImageMagick/libraw decode.
  - video: ffmpeg frame at 1s (or 0 for very short clips).
  - every ImageMagick run takes the "thumbnail" limits (256 MiB memory, 512 MiB map), at most two
    run concurrently process-wide, and an image larger than 100 megapixels (checked with `-ping`)
    gets no thumbnail (the original stays viewable).
  - generated lazily on first request if missing, and eagerly in background after scan for `sm`.
- **Video playback**: if container/codec is browser friendly (mp4/m4v/mov with h264/aac, webm with
  vp8/vp9/av1) the original is streamed with HTTP Range. Otherwise (HEVC, AVI, MKV, MTS, WMV, ...) a
  cached H.264/AAC MP4 (at most 1080 pixels on the short side, faststart) is produced on demand by ffmpeg; the client polls the
  playback endpoint. A client that can decode HEVC, VP9 or AV1 itself says so (`?direct=`) and gets the
  original at once; it asks for the converted copy only when the original does not play, or with `?quality=1080` for a slow connection. `PHOTORACK_TRANSCODE_ON_SCAN=true` pre-transcodes. With
  `PHOTORACK_HWACCEL=vaapi` (after a one-second test encode at start) the transcode tries, in order:
  GPU decode+scale+encode (`-hwaccel vaapi`, `scale_vaapi`, `h264_vaapi`), CPU decode with GPU
  encode (`hwupload`), and plain libx264; the next pipeline runs only if the previous one failed.
  Edits and thumbnails always use the CPU.
- **Edits** (rotate, flip, crop, brightness/contrast/saturation, resize for images; rotate, trim,
  mute for videos) are applied with ImageMagick/ffmpeg. EXIF is preserved with
  `exiftool -tagsFromFile`. "Overwrite" mode moves the original to trash first (restorable),
  "copy" mode writes `name_edited.ext` next to it.

**ffmpeg/ffprobe hardening.** ffmpeg demuxes by content, so a DASH/HLS manifest or concat list
saved as `x.mp4` could read other files (`file://` URLs) or the network. Every ffmpeg/ffprobe call
(thumbnails, transcode, edit, probe) therefore (1) sniffs the container from magic bytes
(`media.SniffContainer`) and forces that demuxer with `-f`, refusing anything unknown, and (2)
passes `-protocol_whitelist file`. Uploads of video extensions must carry a recognised binary
container, and the scanner skips video-named files that do not. EXIF/ffprobe strings stored in the
index are cleaned (control and bidi characters removed) and truncated to 128 characters.

## Albums (virtual collections)

Folders stay the primary organization, but users can also build albums: named collections of
individual media from any folders they can read, without moving files. An album references media
ids. Sharing an album with a user/group (read or write) or via a public link grants access to
exactly the media in it, independent of folder permissions. Write access lets the grantee add
media they can read themselves and remove items. If a file disappears from disk, it disappears
from albums too (cascade on media deletion; ids survive in-app and detected external moves).
Album content is always limited to what the album OWNER can currently read, so revoking the owner's
folder access also revokes it for album grantees and public album links. For everyone but the owner
(album shares and public album links) it is further limited to items in folders where the owner holds
the **share** right (personal space, or shared folders with `share`); read-only material in a private
album never leaks through sharing. Adding an item requires that both the acting user and the owner can
read it. Album access never extends to folder operations
(`path`/`folderPath` are null).

**Linked folders (live albums).** Besides explicit media ids an album can store *folder sources*
(`album_folders`: real root-relative path + `recursive` flag). Album content = explicit items UNION
media currently in the linked folders (the folder itself, or its whole subtree when recursive),
deduplicated, ordered as usual. Every read applies the same scope as for explicit items: the owner's
own view uses the owner's current read scope (nested denies and the full-access scope clause are
respected); everyone else (album shares, public links) only sees media in folders where the OWNER
currently holds `share`. Counts, covers, date ranges, zip downloads and per-item access checks use
the same predicate, so denied content never leaks through aggregates. Adding a source requires read
on the folder for the actor and for the owner. Vault folders and anything inside a vault cannot be
linked (403). Sources follow renames/moves done through the API (paths rewritten with the other
path references, `retargetTx`); when the folder is gone (deleted, trashed, vanished on disk) the
source stays and is reported `missing: true` (a restore from trash brings it back automatically since
the path is the same). A source folder that later becomes a vault is reported missing and
contributes nothing. A source is shown to a non-owner viewer only if that viewer can read the folder
and the owner holds `share` on it; other viewers just see the (filtered) photos.

**Favorite folders.** `folder_favorites(user_id, path)` stores per-user favorite folders by real
path. A favorite never grants access: every read re-checks the caller's rights (folders the caller
cannot read, or that are gone, are not listed). Renames/moves through the API rewrite the paths
(descendants included); trashing or deleting a folder through the API drops the favorites of it and
its descendants (a restore does not re-add them); the scanner prunes favorites whose folder vanished
on disk. A vault root may be favorited by its owner (shown locked); nothing inside a vault is exposed.

**Folder covers.** A folder's cover is, in order: the item chosen by hand in
`folder_covers(path, media_id)` while that item is still inside the folder's tree and visible to the
caller (rights, scope, format filter); otherwise the first item directly in the folder by name; only
when there is none, the first item in its subfolders by path. The choice is shared by everybody who
can open the folder and needs `edit` on it; any item of the tree qualifies, so a parent can show a
photo from a subfolder, and every folder on a photo's branch can use it. Covers follow API
renames/moves like favorites, disappear when the folder is trashed or vanishes on disk (scanner) and
when the item's index row is deleted (foreign key). Vault roots never get one.

## Locked & encrypted folders (vaults)

Implementation notes (server/internal/vault): `.photorack-vault` is a JSON descriptor holding
the Argon2id parameters and the AES-256-GCM wraps of a random 32-byte DEK (password, recovery
key, one per device). Each `<id>.pfv` file is PFV1: a header with A/B crash-safe encrypted
metadata slots (name, mime, EXIF) followed by 64 KiB STREAM-style AES-GCM chunks, with a per-file
key derived by HKDF-SHA256 from the DEK, the chunk index in the nonce and the last-chunk flag in
the AAD. Folder structure lives in the encrypted `.pfv-index`. Plaintext scratch files go to
`PHOTORACK_VAULT_TMP` (0700) and are swept at startup; export/decrypt partials (`.pfv-exp-*`, `.pfv-dec-*`) are
created 0600 and swept by the scanner/vault walk once stale. The server warns at startup when
`PHOTORACK_VAULT_TMP` is on the same filesystem as the state directory (compose mounts a tmpfs).
Password-based operations check the descriptor's KDF parameters against the database copy
(downgrade protection); recovery-key and device-key operations never depend on that copy. A password
change writes the new parameters to `vaults.kdf_pending` first, then the descriptor, then commits;
an interrupted change is recognised automatically, or repaired with `photorack vault resync [ID]`.
A damaged vault file yields `vault_corrupt` (500), and a vault zip that hits one aborts the transfer.
Enrolling a device key requires the vault password in addition to an unlocked session. Sessions revoked from the CLI (`reset-password`, `reset-2fa`) lose their vault unlocks within seconds (the server sweeps unlocks of dead sessions). Not protected: a compromised running server
while a vault is unlocked, file sizes/counts/times, and rollback of vault files by a disk-write
attacker. Quota does not count vault content.

Any folder inside a user's `/personal` space can be turned into a **vault**: a locked folder whose
content is encrypted at rest and that only its owner can open (full-access users and admins can
NOT open it; they only see that a locked folder exists). Vaults cannot be shared, linked, put in
albums, or appear in timeline/search/map/places/people/memories/favorites/zip of parent folders.

Crypto design (server-side encryption; protects against disk/backup theft, SMB/filesystem access,
other admins and full-access users; it does NOT protect against an attacker controlling the running
server while the vault is unlocked):
- Per vault a random 256-bit DEK. The DEK is stored only wrapped (AES-256-GCM key wrap) in
  `<vault>/.photorack-vault` (JSON, versioned) by: (a) the password key = Argon2id(password,
  salt; m=256 MiB, t=3, p=2 by default, params stored), (b) the recovery key (random 256-bit, shown
  once as 8 dash-separated groups of 7 base32 characters, 256 bits plus a 24-bit checksum), (c) zero or more device keys (random 256-bit per enrolled mobile
  device, kept only on the device in Android Keystore / iOS Keychain behind biometric auth).
- Each item is stored as `<random-id>.pfv`: header (magic `PFV1`, version, random file id, 64 KiB
  chunk size, encrypted metadata block: original name, mime, size, takenAt, width/height,
  durationMs, GPS, exif summary), then the content as STREAM-style AES-256-GCM chunks (per-file
  key = HKDF-SHA256(DEK, file id); nonce = 8-byte prefix || 4-byte counter; last-chunk flag in the
  AAD) - random access for HTTP Range without decrypting the whole file. Subfolders are directories
  with random names whose real name is in an encrypted `.pfvdir` file. Thumbnails (sm/md/lg) and
  transcoded playback copies are stored encrypted inside the vault under `.pfv-cache/` so they move
  with it. An encrypted `.pfv-index` caches all item metadata for fast listing.
- Nothing about vault content is stored in plaintext in the DB (only vault id, owner, path, KDF
  parameters copy, created/updated times, lock settings). The scanner ignores vault directories
  entirely (marker file), so no plaintext metadata/thumbnail ever leaves the vault.
- Unlock is bound to the caller's session and lives only in server RAM (DEK held in a locked
  memory page where possible, zeroed on lock). Auto-lock after idle timeout (default 5 min,
  per-vault 1-60 min) and absolute 2 h; logout, session revocation and server restart lock
  everything. Unlock attempts are rate limited and progressively locked out per vault and per IP.
- Plaintext temp files (needed for ImageMagick/ffmpeg when generating thumbnails/edits) go to
  `PHOTORACK_VAULT_TMP` (default: a 0700 dir in the state dir; recommended tmpfs) and are removed
  immediately; documented caveat: secure deletion of previous plaintext on SSDs/CoW filesystems is
  not guaranteed when converting an existing folder (advise creating vaults empty and uploading).
- Plaintext files found inside a vault directory (e.g. copied there over SMB) are never indexed or
  shown elsewhere; while unlocked the UI offers to encrypt them in place.
- Converting an existing folder (encrypt) and turning a vault back into a normal folder
  (decrypt) run as background jobs with progress; while a job runs the vault is read-only.
- Losing both the password and the recovery key means the content is unrecoverable (UI makes
  the user confirm they saved the recovery key).

## Faces (optional ML service)

`ml/` is a small Python service (OpenCV `FaceDetectorYN` with the YuNet ONNX model for detection;
recognition with ArcFace, InsightFace `w600k_r50`, 512-d embeddings run through OpenCV DNN, or with
`FaceRecognizerSF` and the SFace model, 128-d). YuNet and SFace come from OpenCV Zoo (permissive
licenses), pinned by sha256 and baked into the image. ArcFace is licensed for non-commercial use only and
is therefore not baked in: the one-shot `ml-models` container, the only part with internet access,
downloads it into a volume (pinned sha256 of the pack and of the file) and the ML service reads it from
there; without it the service falls back to SFace. Every response names its model. It has one endpoint
and no state; it listens only on the internal compose network and requires a shared token. The Go server works
fully without it (`PHOTORACK_ML_URL` empty = faces disabled, the UI hides the feature).

- Detection: a background job per image sends the `md` thumbnail to the ML service and stores faces
  (media id, normalized box, score, embedding, model). Videos are skipped. Re-runs when content changes,
  and for every image with faces when the ML service reports another model than the faces were made with
  (embeddings of different models cannot be compared; matching boxes keep their face ids, so
  assignments survive). While that runs the people are left alone; once every face has the new model the
  user's faces are grouped again from scratch (each new group takes over the person most of its faces
  belonged to, so names stay), manual assignments untouched. Faces that cannot be recognized again
  (unreadable file) are left out of the grouping.
- People are **per user**: each user's faces are clustered only over media that user can access,
  so names and groupings never leak between users. Incremental clustering: only faces of at least
  `PHOTORACK_FACE_MIN_PX` pixels (default 60, square root of the area in the original) with a detector
  score of at least 0.85 are grouped automatically; smaller or uncertain ones can be assigned by hand.
  A face joins the person whose average it resembles (cosine similarity >= `PHOTORACK_FACE_THRESHOLD`,
  default 0.50) **and** whose individual faces agree: at least half of them, up to five, must be that
  similar too. Comparing with the average alone let faces that share only an accessory (sunglasses, a
  mask) gather into one "person", and let a person drift. Every pass also checks the automatic faces of
  each person against the rest of it (against its manually assigned faces when there are any) and takes
  away those that no longer fit. A face is compared with the person's faces closest to it in time (the
  eight nearest by date), not with all of them: children change fast, and a younger sibling's baby
  photos resemble the older child's baby photos more than the older child in the same year. New people
  are formed in date order the same way, so a group follows a child growing up. When even the closest of
  a person's faces is more than 18 months away, the needed similarity rises by 0.05. Undated faces are
  compared with all faces. Two faces of one photo are never the same person (of two candidates
  the closer one, or the one assigned by hand, wins), and a face that fits two people almost equally
  well (similarities within 0.05) goes to neither: brothers and sisters look alike, and an unnamed
  face is better than a wrongly named one. An automatic face is taken away for being as close to
  another person only when that person has at least two faces, so moving one face out of a person
  does not empty it. Faces that join nobody stay unassigned until at least
  `PHOTORACK_FACE_MIN_CLUSTER` (default 3) of them resemble each other in the same way and form a new
  person. Changing these settings, or a new version of the rules, groups everybody's faces again.
  Users can name, merge, hide people and reassign single faces; manual
  assignments are never overridden by automatic clustering.
- When a user's accessible set changes (ACL, shares) their clustering is marked dirty and redone
  lazily.

## Places (offline reverse geocoding)

GPS coordinates are turned into country / region (admin1) / city fully offline with the GeoNames
`cities1000` + `admin1CodesASCII` + `countryInfo` datasets (CC BY 4.0, attribution shown in the
UI). The files live in `$PHOTORACK_STATE_DIR/geonames/` (the Docker image ships them, downloaded at build
time; `photorack geodata update` re-downloads them). They are loaded into an in-memory k-d tree at
start; nearest city within 50 km wins (else country only via nearest city's country, else none).
Place names are stored per media row at metadata time and back-filled for existing rows when the
dataset appears or changes. Names are English/ASCII from GeoNames, with Bulgarian names taken from
`alternateNamesV2` only if that optional file is present.

## Visibility filter

Each user has a list of visible extensions (default: all supported). Hidden files stay on disk,
stay indexed and are never deleted; they are just not listed, counted, searched or played. Option
`rawPairs` says what is shown when a RAW file and an image (JPEG, HEIC, PNG, ...) have the same name in
the same folder (`IMG_1.CR2` and `IMG_1.JPG`): `jpeg` (default) shows the image, with a "+RAW" badge,
`hasRaw: true` and the RAW as a download; `raw` shows the RAW and hides the image; `both` shows both.
The older boolean `hideRawDuplicates` is still read and written (true = `jpeg`) for older apps. A folder in which nothing is visible shows its RAW files
even when their types are hidden, so it does not look empty; this applies to folders (listing, count,
cover), albums and favorites, not to the timeline, search, map or people, and not when no type at all
is selected. The filter never affects uploads: every supported type is accepted. Unsupported files (pdf, txt, ...) are never listed.

Supported extensions (lowercase):
- `image`: jpg jpeg png gif webp heic heif avif bmp tif tiff jxl
- `raw`: dng cr2 cr3 crw nef nrw arw srf sr2 raf orf rw2 pef srw x3f 3fr erf kdc mrw rwl iiq
- `video`: mp4 m4v mov avi mkv webm 3gp 3g2 mts m2ts ts wmv flv mpg mpeg vob ogv

## Security model

- Passwords: argon2id (m=64MiB, t=3, p=2), min length 10, never logged.
- 2FA: TOTP (RFC 6238, SHA1, 6 digits, 30s, +-1 step), 10 single-use recovery codes (hashed).
  TOTP secrets encrypted at rest with AES-256-GCM using a key from `PHOTORACK_SECRET_KEY` (or a generated
  key file in state dir, mode 0600). Codes cannot be replayed (last used step stored).
  `PHOTORACK_REQUIRE_2FA=true` forces every user to enroll before anything else works.
- Sessions: 32 random bytes, stored as sha256 hash. Web: `__Host-photorack_session` cookie (HttpOnly,
  Secure, SameSite=Strict, Path=/) - name without `__Host-` when `PHOTORACK_INSECURE_COOKIES=true` for local
  http dev. Mobile: `Authorization: Bearer`. Idle timeout 14 days (web) / 180 days (mobile), absolute
  90 days (web). Sessions listable and revocable; password change revokes all other sessions.
- CSRF: cookie-authenticated non-GET requests must carry `X-PhotoRack-Request: 1` and, when present,
  an `Origin` equal to `PHOTORACK_BASE_URL`. No CORS headers are ever sent.
- Brute force: per-IP (IPv6 per /64) token buckets on login/TOTP/link-password endpoints;
  progressive lockout keyed by (ip, username) (5 failures -> 15 min), per IP (25) and a looser
  per-username cap (30) that signed known-device tokens bypass (so an attacker cannot lock the
  real user out of a known device); attempts are reserved atomically before hashing; lockout maps
  are bounded; generic error messages; constant-time dummy hash for unknown users. Real client IP
  from `X-Forwarded-For` only when the peer is in `PHOTORACK_TRUSTED_PROXIES`, which MUST contain the
  reverse proxy (otherwise every client shares the proxy's address and one attacker can lock the
  whole site) and the proxy must overwrite, not append to, X-Forwarded-For (Caddy does).
- Security settings (`internal/api/security.go`) live in the `kv` table as JSON and are re-read every 3 s,
  so `photorack security reset` works on a running server. The per-IP and per-username lock limits follow
  the configured number of attempts (5x and 6x). Blocked networks are refused in the outermost
  middleware (except `/meta/health`); saving a list that contains the caller's address is refused.
- Allowed addresses (`users.allowed_ips`, `internal/auth/iplist.go`) are checked on every authenticated
  request after the session lookup and at sign-in after the password, where a refusal counts and reads
  like a wrong password. Refusals are audited (`login_ip_denied`, `session_ip_denied`) and notified.
  Changing the own list needs the password and must keep the current address.
- Captcha (`internal/auth/pow.go`): HMAC-signed, stateless proof of work bound to address and username,
  single use, 3 minutes. Asked for before the attempt is counted or the password hashed, and based only
  on earlier failures, so it does not reveal whether an account exists. Solvers: `web/src/lib/pow.ts` (own
  SHA-256, because WebCrypto is missing on plain http) and `mobile/lib/api/pow.dart`; all three share a
  test vector.
- Notifications (`internal/notify`): the audit logger hands every entry to `Server.onAudit`, which maps
  actions to event groups; sign-ins are sent from `finishLogin` because it knows the device. Delivery runs
  in one background worker with retries, a global rate limit (20 at once, 60 per hour) and no redirects;
  link-local addresses are refused (cloud metadata), private ones allowed (self-hosted ntfy). Failed
  attempts are summarised (3 from one address, 10 in total or a lock, at most one message per 15
  minutes), and tried names that are not accounts are never sent, as they may be mistyped passwords. The
  configuration is encrypted with the server key; secrets are write-only in the API and are only reused
  while the channel keeps its server. A web session used from an address its user was never seen at is
  audited as `session_new_ip`; mobile sessions are skipped because phones change address constantly.
- Admin boundaries: only an effective full-access admin can change the password/2FA/disabled/admin
  state of, or delete, a full-access account; last-admin/last-full-access checks are transactional.
- Streams and downloads: SSE is capped (8 per user, 16 per IP, 1 h max age, closed on session
  revocation); zip tokens are bound to the creating user and bounded per user; JSON request bodies
  have a 30 s read deadline; the CSP includes `object-src 'none'`.
- Overwrite and trash: replacing an existing entry (move/copy `overwrite`, upload `overwrite`) is a
  delete in disguise and needs delete on the folder, read on the target and no denied nested folder.
  Trashed shared folders park their ACL rules (table `trash_rules`) and re-apply them on restore.
- Public links are evaluated against the link owner's current access (nested denies respected) and
  creation is refused over subtrees containing denied folders.
- Scanner: symlinked files are only indexed when they point to a file in the same folder (same
  permission root and ACL); names follow the upload rules (no backslash/control/bidi characters).
- Path safety: virtual paths are cleaned, `..`/NUL/control chars/backslashes rejected, every
  resolved path is checked to be inside its root after `EvalSymlinks`; symlinks pointing outside
  the data dir are ignored. New names: no `/`, no leading `.`, max 255 bytes, no control chars.
- Uploads: chunked, size declared upfront, per-user quota optional (open uploads count; re-checked at
  complete), free-space reserve (`PHOTORACK_MIN_FREE_BYTES`), extension must be supported, content sniffed
  (video containers by magic bytes); written to `.photorack/uploads` then atomically renamed.
- Bootstrap: `PHOTORACK_ADMIN_PASSWORD` must be at least 12 characters and not a placeholder/common
  password, otherwise the server refuses to start. The state directory is 0700 and the database
  files 0600.
- Deployment (compose): app and ml are on an `internal: true` network without internet access;
  only Caddy and `egress` also join the `edge` network. `egress` is a proxy that connects only to the addresses
  in `PHOTORACK_EGRESS_ALLOW` (none by default); the app uses it for backups to other hosts. `PHOTORACK_VAULT_TMP` is a tmpfs, `PHOTORACK_REQUIRE_2FA` defaults to
  true, base images are pinned to minor/point tags, the container healthcheck is
  `photorack healthcheck` (no curl in the image), and the build context is an allowlist.
- Responses: strict CSP, `X-Content-Type-Options: nosniff`, `Referrer-Policy: no-referrer`,
  `X-Frame-Options: DENY`, HSTS when `PHOTORACK_BASE_URL` is https. Originals are served with
  `Content-Security-Policy: sandbox` and correct Content-Type; SVG is not supported.
- Subprocesses: exec without shell, arguments after `--`, timeouts, ImageMagick `policy.xml` with
  resource limits and a coder allowlist (in the Docker image). Container runs as non-root.
- Audit log of logins, failed logins, 2FA changes, admin actions, shares, deletes.

## Releases and upgrades

- **Version.** The `VERSION` file at the repository root (`X.Y.Z`) is the single source of truth. The
  Dockerfile passes it with `-ldflags` into `config.Version` (plus `config.Commit`, `config.BuildDate`); a plain
  `go build` reports `dev`. `photorack version` prints version, commit and build date; `/meta/info` returns them.
- **App version.** `mobile/pubspec.yaml` (`X.Y.Z+build`) holds the release in which the app last changed, so a
  release that changes nothing in the app does not ask phones to update. `deploy/check-version.sh` (run in CI and
  before a release) compares `mobile/` (without tests) and the Flutter version with the previous release tag: when
  the app changed, it needs the version of the release and a higher build number; when not, it keeps both.
- **Images.** A `v*` tag builds the signed APK and multi-arch images `ghcr.io/fozo/photorack` and
  `ghcr.io/fozo/photorack-ml` (tags `X.Y.Z`, `X.Y`, `latest`). The server image contains the APK of that release
  in `/usr/share/photorack/app` (build context `app-dist/photorack.apk` + `.json`, optional). The image path is
  deliberately outside the state volume: a named volume would otherwise keep an old APK forever. The server serves
  the APK with the higher `versionCode` of `$PHOTORACK_APP_DIR` and the bundled directory, so updating the server
  offers the matching app update to phones through `/meta/app` (the app compares `versionCode`).
- **Schema.** Migrations are embedded SQL files `NNN_name.sql`; the schema number is the highest applied `NNN`.
  Before applying pending migrations to an existing database the server writes a consistent backup
  (`VACUUM INTO`, never a raw copy of a WAL database) to `$PHOTORACK_STATE_DIR/backups/photorack-<from>-to-<to>-<UTC timestamp>.db`
  (mode 0600, the newest 5 are kept) and refuses to start when that fails, unless `PHOTORACK_SKIP_MIGRATION_BACKUP=true`.
  A database whose schema is newer than the binary knows is never opened for writing: the server refuses to start
  (no downgrade). `photorack backup --out FILE` makes the same kind of online backup at any time (safe while the
  server runs).
- **Server backups** (`internal/backup`, guide: [BACKUP.md](BACKUP.md)). restic runs as a subprocess with a clean
  environment. A snapshot holds two trees: a stage directory (database made with `VACUUM INTO`, server key,
  manifest) and the library without `.photorack`. SFTP goes through `photorack sftp-pipe` (x/crypto/ssh, host key
  pinned when the task is created) because OpenSSH refuses a uid without an account. A backup does not run in
  storage safe mode, so that an unmounted library cannot push out good versions.
  *Merge* restores files with `--overwrite never`, scans, then adds records from the old database: users and
  groups are matched by name, media by path, people by the faces they share. Rules of a shared folder that was
  gone come back with it, so that it is not more open than it was. *Replace* takes a safety snapshot, blocks
  writes (503 `restoring`), moves newer files to the trash, restores the rest, and prepares the old database with
  what belongs to the present: trash, existing vaults, open sessions, backup tasks, `instance_id`. It is left in
  `restore-pending/` and put in place at the next start, before the database is opened; the replaced one is kept
  as `backups/before-restore-<ts>.db` (newest 3). Existing vaults are never touched: they cannot be compared.
- **Update check.** The server has no internet access by design. The admin's browser fetches
  `https://api.github.com/repos/FoZo/PhotoRack/releases/latest` (single constant `RELEASES_API_URL` in `web/src/lib/release.ts`;
  no credentials, `referrerPolicy: no-referrer`), caches the answer 12 h in memory and `localStorage`, compares
  semver and shows release notes as plain text with the update commands. It is controlled by the admin setting
  `checkUpdates` (default on). The CSP `connect-src` is `'self' https://api.github.com`, nothing else.
- **Compatibility.** The mobile app has a minimum supported server version (`kMinServerVersion`) and warns when
  the server is older or reports a newer `apiMajor`.

## Storage health

`internal/storage` runs at start and every 5 minutes and is exposed to admins as `GET /admin/storage`
(shapes in API.md). For the data and the state directory it resolves the mount through `/proc/self/mountinfo`
(longest mount-point match, octal escapes decoded; other platforms report `unknown`), statfs and a write probe:

- **Persistence verdict.** `not_persistent` when the path lives on a tmpfs/ramfs, or on the root overlay
  (`overlay`/`overlayfs`/`aufs` mounted at `/`) while a container is detected (`/.dockerenv`, `/run/.containerenv`,
  `/proc/1/cgroup`): data written there is lost when the container is recreated. Both directories on the same
  filesystem is fine. Free space below `PHOTORACK_STORAGE_WARN_FREE_PERCENT` (5) or `PHOTORACK_STORAGE_WARN_FREE_BYTES`
  (2 GiB) is a warning; a read-only or unwritable directory is a warning (data) or an error (state).
- **Markers.** The instance id is generated once and stored in the DB (`kv.instance_id`), `<data>/.photorack/instance.json`
  and `<state>/instance.json`. An existing DB with a missing/different data marker puts the library into **safe mode**
  (see API.md): scanner, watcher, trash purge and favorite pruning are suspended, library writes return 503, a red
  banner shows in the web admin and the mobile app. `photorack storage adopt` (or the admin button) rewrites the
  data marker to accept a new or moved library. An index that has files while the library has none and no marker
  exists (upgrade from a release without markers) is also safe mode (`index_without_library`).
- **Missing database.** If the DB file is missing while a data marker (or a state marker) exists, the server refuses to
  create a new empty database and prints what is probably wrong (state volume not mounted). Override with
  `PHOTORACK_ALLOW_NEW_DB=true` or run `photorack storage init-db`. When both directories are empty (first install) nothing is
  required.
- **Scan guard.** A full scan that would remove more than `PHOTORACK_SCAN_MAX_MISSING_PERCENT` (default 50) of at least
  10 indexed files applies additions and changes but no removals and no pruning, records the pending state (visible
  in `/admin/storage`) and waits for `confirm-scan` / `photorack storage confirm-scan`.

## Configuration (environment)

| Var                    | Default                 | Meaning                                         |
|------------------------|-------------------------|-------------------------------------------------|
| `PHOTORACK_LISTEN`            | `:8080`                 | listen address                                  |
| `PHOTORACK_BASE_URL`          | `https://$PHOTORACK_DOMAIN`, else `http://localhost:8080` | public URL (cookies, origin check, links, TOTP issuer) |
| `PHOTORACK_DOMAIN`            | -                       | public hostname; only used for the default of `PHOTORACK_BASE_URL` |
| `PHOTORACK_DATA_DIR`          | `/photos`               | library root                                    |
| `PHOTORACK_STATE_DIR`         | `/state`                | db, thumbs, transcodes                          |
| `PHOTORACK_WEB_DIR`           | `/app/web`              | built SPA (served with index.html fallback)     |
| `PHOTORACK_SECRET_KEY`        | (generated file)        | 32-byte hex/base64 key for secret encryption    |
| `PHOTORACK_ADMIN_USERNAME` / `PHOTORACK_ADMIN_PASSWORD` | -      | bootstrap admin when there are no users; with a username only, a password is generated and printed once to stderr |
| `PHOTORACK_SCAN_INTERVAL`     | `30m`                   | periodic full scan                              |
| `PHOTORACK_WORKERS`           | `#cpu/2`                | background jobs at once until an administrator sets it in Admin -> Server status |
| `PHOTORACK_CPU_LIMIT` / `PHOTORACK_ML_CPU_LIMIT` | (no cap) | compose only: CPUs the app / ml container may use (`cpus:`) |
| `PHOTORACK_TRANSCODE_ON_SCAN` | `false`                 | pre-transcode incompatible videos               |
| `PHOTORACK_RAW_CACHE_BYTES`   | `4294967296` (4 GiB)    | disk space for decoded RAW images of the RAW editor (about 10 MB a photo opened, 150 MB a 24 MP one zoomed or saved); `0` = none |
| `PHOTORACK_HWACCEL`           | (off)                   | `vaapi`: GPU video encoding for transcodes      |
| `PHOTORACK_HWACCEL_DEVICE`    | `/dev/dri/renderD128`   | DRM render node used with `vaapi`               |
| `PHOTORACK_REQUIRE_2FA`       | `false`                 | force TOTP enrollment                            |
| `PHOTORACK_TRUSTED_PROXIES`   | `127.0.0.1/32,::1/128`  | CIDRs allowed to set X-Forwarded-For            |
| `PHOTORACK_INSECURE_COOKIES`  | `false`                 | allow non-Secure cookies (plain http: development or a home-only installation) |
| `PHOTORACK_TRASH_DAYS`        | `30`                    | auto purge age                                  |
| `PHOTORACK_MAX_UPLOAD_BYTES`  | `21474836480` (20 GiB)  | max single file size                            |
| `PHOTORACK_LOG_LEVEL`         | `info`                  |                                                 |
| `PHOTORACK_APP_DIR`           | `$PHOTORACK_STATE_DIR/app`     | where the Android APK (+ .json version file) is served from |
| `PHOTORACK_BUNDLED_APP_DIR`   | `/usr/share/photorack/app` | APK shipped inside the image; used when it has a higher `versionCode` than `$PHOTORACK_APP_DIR` |
| `PHOTORACK_SKIP_MIGRATION_BACKUP` | `false`             | start even when the pre-migration database backup fails (not recommended) |
| `PHOTORACK_BACKUP_DIR`        | `/backup`               | where backups to a folder go (Admin > Backups); compose mounts `PHOTORACK_BACKUP_HOST_DIR` there |
| `PHOTORACK_EGRESS_PROXY`      | (empty = direct)        | HTTP proxy for backups to other hosts, `http://host:port` |
| `PHOTORACK_EGRESS_ALLOW`      | (empty = nothing)       | `photorack egress-proxy` only: `host:port,...` it may connect to |
| `TZ`                          | `UTC`                   | time zone of the backup schedule                |
| `PHOTORACK_ALLOW_NEW_DB`      | `false`                 | allow creating an empty database although markers show that one existed (state volume lost on purpose) |
| `PHOTORACK_STORAGE_WARN_FREE_PERCENT` | `5`             | storage health warns below this free percentage |
| `PHOTORACK_STORAGE_WARN_FREE_BYTES`   | `2147483648`    | storage health warns below this many free bytes |
| `PHOTORACK_SCAN_MAX_MISSING_PERCENT`  | `50`            | a full scan that would remove more than this percent of the index waits for confirmation (0 = off) |
| `PHOTORACK_IOS_APP_URL`       | -                       | optional TestFlight/App Store link shown in the UI |
| `PHOTORACK_VAULT_TMP`         | `$PHOTORACK_STATE_DIR/vault-tmp` | plaintext scratch dir for vault processing (use tmpfs; warning at startup when on the state filesystem) |
| `PHOTORACK_MIN_FREE_BYTES`    | `1073741824` (1 GiB)    | free space on the data volume uploads must leave untouched (0 = off) |
| `PHOTORACK_VAULT_KDF_MEMORY_MIB` | `256`                | Argon2id memory for vault passwords             |
| `PHOTORACK_ML_URL`            | (empty = faces off)     | base URL of the ML service, e.g. `http://ml:8090` |
| `PHOTORACK_ML_TOKEN`          | -                       | shared secret sent as `X-PhotoRack-ML-Token`            |
| `PHOTORACK_ML_TOKEN_FILE`     | -                       | file holding the secret, used when `PHOTORACK_ML_TOKEN` is empty |
| `PHOTORACK_FACE_THRESHOLD`    | `0.50`                  | cosine similarity to join a person               |
| `PHOTORACK_FACE_MIN_PX`       | `60`                    | smallest face (px) grouped automatically         |
| `PHOTORACK_FACE_MIN_CLUSTER`  | `3`                     | faces needed to create a new person automatically |
| `PHOTORACK_GEODATA_BUNDLED_DIR` | `/usr/share/photorack/geonames` | GeoNames files shipped in the Docker image; used when `$PHOTORACK_STATE_DIR/geonames` has none |
| `PHOTORACK_ALLOWED_ORIGINS`   | -                       | extra comma-separated `Origin` values accepted by the CSRF check (e.g. a Vite dev server `http://localhost:5173`) |

CLI: `photorack serve` (default), `photorack user create --username X --admin`,
`photorack user reset-password X`, `photorack user reset-2fa X`, `photorack user full-access X on|off`,
`photorack user set-admin X on|off` (never removes the last admin), `photorack user unlock X` (clears the login lockout, also in a running server within seconds), `photorack user allowed-ips X any|LIST` (allowed addresses of an account), `photorack security reset` (blocked addresses, captcha and lockout settings back to the defaults),
`photorack vault resync [ID]` (repair vault registry KDF copy), `photorack healthcheck`, `photorack rescan`,
`photorack geodata update [--dir D] [--no-alt]` (download GeoNames: https, size limits, zip CRC check, atomic replace),
`photorack version`, `photorack egress-proxy` (see `PHOTORACK_EGRESS_ALLOW`), `photorack backup --out FILE` (consistent online DB backup, refuses to overwrite),
`photorack storage status|adopt|confirm-scan|init-db` (storage health, accept the mounted library, confirm a held-back
mass removal, explicitly create a new empty database).

## UX inspiration

Synology Photos (folder view as first-class, personal/shared spaces, simple editing) and Immich
(timeline with date scrubber, justified grid, fast lightbox with info panel, mobile backup flow,
memories "on this day", map of geotagged photos, places grouped by country/city, people).
