# PhotoRack HTTP API v1 (contract)

Base: `/api/v1`. JSON everywhere (UTF-8, camelCase), times are RFC 3339 UTC strings.
This document is the contract between `server/`, `web/` and `mobile/`.

## Conventions

- **Auth**: web uses the session cookie set by login; mobile sends `Authorization: Bearer <token>`.
- **CSRF**: every cookie-authenticated request with method other than GET/HEAD must send header
  `X-PhotoRack-Request: 1` (web client sends it on every request). Bearer requests do not need it.
- **Errors**: non-2xx with body `{"error":{"code":"<code>","message":"<human text>"}}`.
  `code` is stable and never localized (clients translate by code); every error response, including 404/405 from the router, carries one. Per-item failures in `/fs/move`/`/fs/copy` results carry `errorCode` with the same values.
  Codes: `bad_request`, `unauthorized`, `mfa_required`, `mfa_enrollment_required`, `forbidden`,
  `not_found`, `conflict`, `too_many_requests`, `payload_too_large`, `unsupported_type`,
  `quota_exceeded`, `internal`. `429` responses carry `Retry-After`.
- **Virtual paths**: see ARCHITECTURE.md. Always absolute, `/` separated, no trailing slash
  (root is `/`). Encoded as query param `path=` (URL-encoded) or JSON string.
- **Pagination**: `offset` + `limit` (default 200, max 1000); responses include `total`.

## Rights

Permissions are expressed as a set of rights: `read`, `create`, `edit`, `move`, `delete`,
`share` (meaning in ARCHITECTURE.md). In requests and rule objects they are an array of strings
(`[]` = explicit no access). On Folder, Media and browse responses the caller's effective rights
are an object `"rights":{"read":true,"create":true,"edit":false,"move":false,"delete":false,"share":false}`.
The legacy summary field `"permission"` stays: `"none"` (no rights, traverse-only), `"read"`
(only read), `"write"` (read plus anything else). Clients must use `rights` to decide which
actions to offer; the server enforces them on every request (403 `forbidden`).

## Shared object shapes

```jsonc
// User
{"id": 1, "username": "alice", "displayName": "Alice", "isAdmin": true,
 "totpEnabled": true, "disabled": false, "createdAt": "...", "quotaBytes": null, "usedBytes": 123,
 "groups": [{"id": 2, "name": "Family"}],   // explicit groups (Everyone is implicit, not listed)
 "fullAccess": false,          // flag set (see ARCHITECTURE.md "Full access")
 "fullAccessActive": false,    // actually effective: flag set, and TOTP enabled or this session was made with a passkey (for other accounts: a passkey is registered)
 "hasPasskey": false}

// Group
{"id": 2, "name": "Family", "builtin": false, "memberCount": 3,
 "members": [{"id": 4, "username": "maria", "displayName": "Maria"}]}  // builtin Everyone: members = []

// Media
{"id": 123, "path": "/personal/Trips/2024/IMG_1.jpg", "name": "IMG_1.jpg",
 "type": "image",            // "image" | "video"
 "ext": "jpg", "category": "image",  // "image" | "raw" | "video"
 "mime": "image/jpeg", "size": 2345678,
 "width": 4032, "height": 3024,      // display (orientation applied); null if unknown
 "durationMs": null,                 // videos only
 "takenAt": "2024-07-01T10:22:03Z",  // best known capture time
 "modifiedAt": "...",
 "favorite": false,
 "hasRaw": false,                    // a RAW sibling is hidden behind this item (rawPairs "jpeg")
 "rawId": null,                      // id of that RAW sibling
 "thumbVersion": "a1b2c3d4",         // changes when content changes; append as ?v= for caching
 "permission": "write",              // summary of the caller's rights on the containing folder
 "rights": {"read":true,"create":true,"edit":true,"move":true,"delete":true,"share":true}}
// "path" is null and "permission" is "read" when the caller can reach the item only through an
// album shared with them (no folder access).

// MediaDetail = Media + 
{"exif": {"make": "Apple", "model": "iPhone 15", "lens": "...", "iso": 50,
          "exposureTime": "1/120", "fNumber": 1.8, "focalLength": 6.9,
          "latitude": 42.69, "longitude": 23.32, "videoCodec": null, "orientation": 1},
 "place": {"country": "Bulgaria", "countryCode": "BG", "region": "Sofia-Capital", "city": "Sofia"},  // null without GPS/geodata
 "folderPath": "/personal/Trips/2024",   // null when reachable only through an album
 "albums": [{"id": 5, "name": "Best of 2024"}],   // albums containing it that the caller can see
 "faces": [{"faceId": 91, "box": {"x":0.41,"y":0.22,"width":0.1,"height":0.14},
            "personId": 12, "personName": "Maria"}]}   // [] when faces disabled; personId/personName may be null

// Folder
{"path": "/personal/Trips", "name": "Trips", "itemCount": 42, "folderCount": 3,
 "coverId": 123, "coverThumbVersion": "a1b2c3d4", "modifiedAt": "...",
 "coverCustom": false,   // true when the cover was chosen by hand (PUT /folders/cover)
 "permission": "write", "shared": false,   // shared: has user shares or public links on it
 "rights": {"read":true,"create":true,"edit":true,"move":true,"delete":true,"share":true},
 "favorite": false,   // the caller marked this folder as favorite
 "vault": null}   // for a vault root folder: {"id": 3, "locked": true}; its counts/cover are hidden while locked
// permission "none" = traverse-only folder (caller has no access here but has access to
// something below it); browsing it lists only the subfolders leading there, no media.
// The /browse response has "permission" and "rights" for the browsed folder as well.

// Breadcrumb
{"name": "Trips", "path": "/personal/Trips"}
```

## Auth

| Method | Path | Body | Response |
|---|---|---|---|
| POST | `/auth/login` | `{"username","password","client":"web"\|"mobile","deviceName"?,"knownDevice"?,"captcha"?}` | `{"mfaRequired":true,"mfaToken":"..."}` or `{"user":User,"token"?:"...","knownDevice"?:"...","enrollmentRequired":bool}` (`token` and `knownDevice` only for mobile; web gets the session cookie and a `photorack_known` cookie) |
| POST | `/auth/login/totp` | `{"mfaToken","code","knownDevice"?}` (6-digit or recovery code `xxxxx-xxxxx`) | same as successful login |
| POST | `/auth/login/email` | `{"mfaToken"}` | mails a new sign-in code (accounts with codes by e-mail): `{"sentTo"}`; 429 while an unused code was sent less than 45 s ago or 10 this hour |
| POST | `/auth/logout` | - | 204 |
| GET | `/auth/me` | - | `{"user":User,"enrollmentRequired":bool,"settings":Settings,"actingBy":null\|{"username","displayName"}}` (`actingBy`: the administrator who is signed in as this user) |
| POST | `/auth/login-as/end` | - | 204, back to the administrator's own session; 409 when not signed in as another user; 401 when the own session is over |
| GET | `/auth/allowed-ips` | - | `{"allowedIps":[...],"yourIp"}`; addresses and CIDR ranges the caller's account may be used from, empty = everywhere |
| PUT | `/auth/allowed-ips` | `{"password","allowedIps":[...]}` | same. 400 `bad_ip`, 409 `own_ip_missing` when a non-empty list lacks the current address, 403 wrong password |
| POST | `/auth/password` | `{"currentPassword","newPassword"}` | 204, revokes other sessions |
| POST | `/auth/totp/setup` | `{"password"}` | `{"secret":"BASE32","otpauthUrl":"otpauth://...","qrPng":"data:image/png;base64,..."}` |
| POST | `/auth/totp/enable` | `{"code"}` | `{"recoveryCodes":["abcde-fghij", ...10]}` |
| POST | `/auth/totp/disable` | `{"password","code"}` | 204 (403 if `PHOTORACK_REQUIRE_2FA`); turns off two-step verification by app or by e-mail |
| POST | `/auth/email-2fa/setup` | `{"password","email"}` | mails a code to confirm the address: `{"sentTo"}`; 409 `mail_not_configured` without a mail server (the first e-mail channel of the notifications, on or off), 409 when two-step verification is on, 502 `mail_failed` |
| POST | `/auth/email-2fa/enable` | `{"code"}` | turns on codes by e-mail: `{"recoveryCodes"}`; ends the other sessions |
| POST | `/auth/email-2fa/send` | - | mails a code to confirm turning it off or new recovery codes (the `code` of those calls) |
| POST | `/auth/totp/recovery-codes` | `{"password","code"}` | `{"recoveryCodes":[...]}` (regenerate) |
| POST | `/auth/passkey/login/begin` | - | `{"token","options":{"publicKey":{...}}}`: WebAuthn options for `navigator.credentials.get` (no user name: the device offers its passkeys); 409 `passkeys_unavailable` |
| POST | `/auth/passkey/login/finish` | `{"token","credential","client","deviceName"?,"knownDevice"?}` | the device's answer (JSON, base64url byte strings) -> the same as a finished `/auth/login`; 401 when not accepted |
| GET | `/auth/passkeys` | - | `{"passkeys":[{"id","name","createdAt","lastUsedAt","synced"}],"info":{"available","rpId","origin"}}` |
| POST | `/auth/passkeys/register/begin` | `{"password","code"?}` | WebAuthn options for `navigator.credentials.create`; `code` when two-step verification is on |
| POST | `/auth/passkeys/register/finish` | `{"name","credential"}` | the new passkey; 409 when already registered or at 20 |
| PATCH | `/auth/passkeys/{id}` | `{"name"}` | 204 |
| DELETE | `/auth/passkeys/{id}` | - | 204 |
| GET | `/auth/sessions` | - | (current session first, then by lastSeenAt desc; expired sessions are not listed) `[{"id","client","deviceName","ip","userAgent","createdAt","lastSeenAt","current":bool}]` |
| DELETE | `/auth/sessions/{id}` | - | 204 |
| POST | `/auth/sessions/revoke-others` | - | `{"revoked":N}` signs out every session of the caller except the current one |

`mfaToken` is valid 5 minutes, max 5 attempts.

Two-step verification by e-mail: the answer to the right password is `{"mfaRequired":true,"mfaToken","mfaMethod":"email","sentTo":"g•••i@example.com","mailError"?}` and the code is mailed at once (valid 10 minutes, 5 tries); `mailError` is `mail_failed`, or `too_many_requests` while an unused code is still on its way. With the app `mfaMethod` is `totp`. An account uses one of the two; full access needs the app or a sign-in with a passkey. `/meta/info` has `features.emailCodes` when a mail server is set up; users carry `mfaEmail` ("" when not used).

Passkeys sign in alone: no password and no second step (the device checks its screen lock). They work
when `PHOTORACK_BASE_URL` is https with a host name (or `http://localhost`); a passkey belongs to that
host name and works only on pages there. `/meta/info` has `features.passkeys`: the host name, "" when off.
Adding one needs the password and, with two-step verification, a code. An admin's password or
two-step reset of an account removes its passkeys.

Login lockout: failures are counted per (client IP, username) pair (5 failures -> 15 min, doubling),
per IP (25) and per username across all IPs (30). The per-username lock is looser and does NOT apply
to a client presenting a valid **known-device token** for that account: the server issues a signed
token (HMAC with the server secret, bound to the username, 180 days) after every successful login.
Web clients get it as the HttpOnly cookie `photorack_known` (path `/api/v1/auth`); mobile clients receive it
in the login response as `knownDevice`, should store it securely (e.g. next to the session token)
and send it back in the `knownDevice` field of `/auth/login` and `/auth/login/totp`. IPv6 clients are
rate limited per /64. Attempts are reserved atomically before the password is checked. An admin can
clear a lock with `photorack user unlock <name>`. Enabling TOTP (`/auth/totp/enable`) signs out all
other sessions. When `enrollmentRequired` is true, every endpoint
except `/auth/*` and `/meta/*` returns 403 `mfa_enrollment_required`.

## Settings

```jsonc
// Settings
{"visibleExtensions": ["jpg","jpeg","mp4"],   // null = all supported extensions
 "rawPairs": "jpeg",                         // RAW + JPEG/HEIC/... pairs: "jpeg" | "raw" | "both"
 "hideRawDuplicates": true,                  // older form of rawPairs: true = "jpeg", false = "both"
 "language": "bg",                           // a language code: "en", "bg", "pt-BR", ...
 "backupFolder": "MobileBackup",             // relative to /personal; created on save (400 vault_backup inside a vault)
 "defaultView": "timeline",                  // "timeline" | "folders"
 "theme": {"name": "ocean", "accent": "", "bgLight": "", "bgDark": ""}}  // from 1.16.0, see below
```

| Method | Path | Body | Response |
|---|---|---|---|
| GET | `/me/settings` | - | Settings |
| PUT | `/me/settings` | Settings (partial allowed) | Settings |
| GET | `/meta/app` | - (no auth) | `{"android":{"available":bool,"version":"1.2.0","versionCode":12,"size":N,"sha256":"..","url":"/download/photorack.apk"},"ios":{"url":null\|"https://testflight.apple.com/..."}}` |
| GET | `/download/photorack.apk` | (not under /api/v1; no auth) | the APK from `$PHOTORACK_APP_DIR/photorack.apk` (or, when that has none or an older `versionCode`, the APK bundled in the image at `$PHOTORACK_BUNDLED_APP_DIR`, default `/usr/share/photorack/app`; the higher `versionCode` wins, a tie goes to `$PHOTORACK_APP_DIR`) with `Content-Type: application/vnd.android.package-archive`, `Content-Disposition: attachment`; 404 if absent. Version info is read from `$PHOTORACK_APP_DIR/photorack.apk.json` (`{"version","versionCode"}`), sha256 computed at start/on change |
| GET | `/meta/privacy` | - (auth) | `{"fullAccessUsers":[{"id","username","displayName","active":bool}]}` accounts that can see every user's private space |
| GET | `/meta/formats` | - (no auth) | `{"categories":[{"key":"image","extensions":[...]},{"key":"raw",...},{"key":"video",...}]}` |
| GET | `/meta/info` | - (no auth) | `{"name":"PhotoRack","version":"x.y.z","commit":"abc1234","buildDate":"2026-01-31T12:00:00Z","apiMajor":1,"require2fa":bool,"storageOk":bool,"features":{"faces":bool,"places":bool,"rawEditor":bool,"emailCodes":bool,"passkeys":bool,"cast":true,"folderRecursive":true},"geodataAttribution":"...","serverId":"32 hex","loginPicture":"45602deeab5f02e7"}` (`version` = contents of the repository `VERSION` file, `"dev"` for an unversioned build; `commit`/`buildDate` are `""` when unknown; `apiMajor` = major version of this API, bumped only for breaking changes; `storageOk` = false while the library is in storage safe mode (see "Storage health"), a bare flag without any path or detail; `faces` = ML service configured; `places` = GeoNames dataset loaded; `rawEditor` = LibRaw (`dcraw_emu`) is installed, see "RAW editor"; `cast` = `POST /media/{id}/cast` exists (from 1.10.0); `folderRecursive` = `/browse` understands `recursive=true` (from 1.11.0); `geodataAttribution` is the text the UI must show wherever place names appear, CC BY 4.0; `serverId` = random id of this server, created once and the same at every address: the app checks it before it sends its session to a new address of the server; `loginPicture` = version of the picture on the sign-in page, `""` when there is none, from 1.16.0) |
| GET | `/meta/login-picture` | `v` (no auth) | the picture on the sign-in page (WebP), 404 when there is none. With `v` = `loginPicture` it may be cached forever |
| GET | `/meta/health` | - (no auth) | `{"status":"ok"\|"degraded"}`, HTTP 200 when ok and 503 when degraded (storage safe mode, scanner removal guard waiting for confirmation, state directory not writable, or a not-persistent verdict). No details; for uptime monitors. The container HEALTHCHECK deliberately does not use it (it stays healthy so admins can reach the UI) |

`theme` holds the colors of the interface: `name` is a theme known to the clients (`green`, `ocean`, `violet`, `rose`,
`terracotta`, `gold`, `graphite`; `""` = the default), the others are own colors as `#rrggbb` that replace those of the
theme (`""` = not set): the accent and the page background in light and in dark mode. The clients work out all other
colors from these two (`web/src/lib/palette.ts`, `mobile/lib/ui/palette.dart`). Light or dark mode is kept per device.

## Browsing

| Method | Path | Query | Response |
|---|---|---|---|
| GET | `/browse` | `path`, `sort`=`name`\|`date`\|`size` (default `date` for media, folders always by name), `order`=`asc`\|`desc`, `offset`, `limit`, `type`=`image`\|`video` (optional), `recursive`=`true` (optional, from 1.11.0), `lang` (optional, from 1.20.0: the language of the built-in folder names; otherwise the one in the settings) | `{"path","name","permission","breadcrumbs":[Breadcrumb],"folders":[Folder],"media":[Media],"total":N}` (`total` counts media; folders are not paginated; with `recursive=true` `media` and `total` cover the folder and every subfolder the user may read, a file kept twice in the tree is listed once, and `folders` are still the direct subfolders; ignored on public links) |
| GET | `/timeline/buckets` | `scope`=`all`\|`personal`\|`shared` (default `all`), `type` | `{"buckets":[{"month":"2024-07","count":120}]}` newest first |
| GET | `/timeline` | `month`=`2024-07`, `scope`, `type`, `offset` (default 0), `limit` (default and max 20000) | `{"media":[Media],"total":N,"nextOffset":N\|null}` sorted by takenAt desc; `nextOffset` is non-null while more items of the month follow (request it as `offset`). Without paging parameters the first 20000 items are returned, so old clients keep working; the web UI pages with `limit=5000` |
| GET | `/search` | `q` (filename/folder substring, camera model, city/country name), `countryCode`, `city` (exact, with countryCode), `from`,`to` (dates), `type`, `favorite`=`true`, `scope`, `offset`, `limit` | `{"media":[Media],"total":N}` |
| GET | `/favorites` | `offset`,`limit` | `{"media":[Media],"total":N,"folders":[Folder]}` (`media`/`total` unchanged; `folders` are the caller's favorite folders that still exist and that the caller can currently read or, for a vault root, own; newest favorite first; not paginated) |
| GET | `/memories` | - | `{"memories":[{"yearsAgo":3,"date":"2021-12-08","media":[Media]}]}` (same day/month in previous years, max 20 media each) |
| GET | `/map` | `scope` | `{"points":[{"id":123,"lat":42.6,"lon":23.3,"thumbVersion":"..."}],"truncated":bool}` at most 50000 points (newest first); `truncated` is true when more geotagged items exist |
| GET | `/places` | `scope` | `{"countries":[{"countryCode":"BG","country":"Bulgaria","count":120,"coverId":5,"coverThumbVersion":"..","lat":42.7,"lon":25.4,"cities":[{"city":"Sofia","region":"Sofia-Capital","count":80,"coverId":7,"coverThumbVersion":"..","lat":42.69,"lon":23.32}]}]}` countries and cities sorted by count desc; lat/lon = centroid for map fly-to. Names follow the caller's `language` setting: `bg` returns Bulgarian names where the optional GeoNames alternate-names file is installed, otherwise English; `city=` in `/search` accepts either spelling. A country-only match (no city within 50 km, nearest city within 250 km) counts for the country but has no city entry |
| GET | `/events` | - | Server-Sent Events, `event: change` `data: {"paths":["/personal/Trips"]}` (virtual folder paths affected, for this user); comment ping every 25s. Limits: 8 streams per user, 16 per client IP (429 above), a stream ends after 1 hour (clients reconnect) and immediately when its session is revoked/logged out or the user is disabled/deleted |

`/browse?path=/` returns virtual root folders: `/personal` ("Personal"), `/shared` ("Shared", only if
the user has any access), and one entry per share received under `/with-me/<shareId>`
(name = `"<folder name> (<owner>)"`). Media list is empty at `/`.
`/browse?path=/with-me` lists the received shares as folders.
For effective full-access users the root also contains `/users` ("All users"); `/browse?path=/users`
lists one folder per user (name = display name, path `/users/<username>`), and everything below is
browsable/editable with all rights. Their own space is still `/personal` (and also reachable as
`/users/<me>`). Media `path` values for other users' files use `/users/<username>/...`.

`scope=all` means personal + shared + received shares. `scope=library` (full-access users only,
403 otherwise) means the whole library (all users' spaces + shared). `scope` accepts the same values
on `/timeline`, `/timeline/buckets`, `/search`, `/map`, `/places`; `/people` accepts `?scope=library`
too (otherwise people are built from the `all` scope). All list endpoints apply the user's
visibility filter.

## Media

| Method | Path | Notes |
|---|---|---|
| GET | `/media/{id}` | MediaDetail |
| GET | `/media/{id}/thumb/{size}` | size `sm`\|`md`\|`lg`. Returns `image/webp`. Generated on demand. `Cache-Control: private, max-age=31536000, immutable` when `?v=` present. |
| GET | `/media/{id}/original` | original bytes, HTTP Range, `?download=1` -> `Content-Disposition: attachment` |
| GET | `/media/{id}/playback` | `?direct=hevc,vp9,av1` (from 1.16.0) names codecs the client can decode itself: such a video in MP4/MOV is answered with the original and `"direct":true` instead of being converted (before 1.18.0: unless a converted copy exists). If it does not play, ask again without `direct`. `quality` (from 1.18.0) is for videos with more than 1080 pixels on the short side: `1080` = the converted copy, also when it has to be made first; `auto` = the copy when it is ready, otherwise the original at once while the copy is made; anything else = the original. The answer has `"quality":"original"` or `"1080"` when the client can have both. Videos: `{"status":"ready","url":"/api/v1/media/123/original","mime":"video/mp4"}` or `{"status":"ready","url":"/api/v1/media/123/video",...}` or `{"status":"processing","progress":0.42}` (starts transcode if needed) or `{"status":"failed"}` |
| GET | `/media/{id}/video` | transcoded MP4, HTTP Range |
| POST | `/media/{id}/cast` | a link a TV (Chromecast, Google TV) can open without signing in: `{"status":"ready","url","path","mime","title","image":bool}` (photos: the large WebP preview; videos: the original or the converted MP4) or `{"status":"processing","progress"}` while a video converts. From 1.12.0 a video browsers cannot play but Google TV devices usually can (HEVC, VP9, AV1 in MP4/MOV with AAC/MP3 or no audio) comes at once as its original with `"direct":true` (before 1.18.0: unless a converted copy already exists); when the TV cannot play it the client asks again with `?convert=1` and gets the converted copy as before. `url` is absolute on `PHOTORACK_BASE_URL`, `path` the same without the origin: clients send the TV their own server address + `path`. The link works 6 hours, only while the session that asked for it exists and the user can still read the item. 415 `unsupported_type` when the item cannot be shown |
| GET | `/cast/{token}` | the cast link itself (no session): the item's bytes with HTTP Range, `Cross-Origin-Resource-Policy: cross-origin`; 404 when the link is changed, expired, its session ended or access is gone |
| PUT | `/media/{id}/favorite` | 204 |
| DELETE | `/media/{id}/favorite` | 204 |
| POST | `/media/{id}/edit` | see below, returns Media (the edited/new item) |
| GET | `/media/{id}/develop` | RAW editor state of a RAW file: `{"name","settings":Settings,"saved":bool,"output":Media\|null}`, see "RAW editor" |
| POST | `/media/{id}/develop/preview` | `{"settings":Settings}` -> `image/jpeg`, the settings rendered at 1600 px |
| POST | `/media/{id}/develop/detail` | `{"settings":{...},"region":{"x":0.4,"y":0.3,"w":0.1,"h":0.1}}` (fractions of the image, at most 4096 px a side): that part rendered at full size, a JPEG (the editor's zoom). The first call for a file decodes it at full size; it is kept in memory for 3 minutes. Previews carry `X-Full-Size: WxH` |
| GET | `/develop/films` | film looks for `Settings.film`: `{"films":[{"id":"std:kodak-portra-400","name":"Kodak Portra 400","group":"color"\|"bw"\|"own"}]}`, from 1.19.0; `own` = added by an administrator |
| POST | `/develop/films?name=<file name>` | administrators; the body is a 3D `.cube` file or a HaldCLUT PNG for sRGB (at most 40 MB) -> the look, for all users. One of the same name is replaced and keeps its id. 400 `bad_lut` when it is not usable |
| DELETE | `/develop/films/{id}` | administrators; 204. Settings that use the look then fail with 400 `film_missing` |
| GET | `/develop/recipes` | the caller's own recipes: `{"recipes":[{"id","name","settings":Settings}]}`, from 1.19.0. The built-in ones are part of the web app |
| POST | `/develop/recipes` | `{"name","settings":Settings}` -> the recipe; one of the same name is replaced. Name of 1 to 60 characters, at most 200 recipes per user (else 400) |
| DELETE | `/develop/recipes/{id}` | 204; 404 when it is not the caller's |
| POST | `/media/{id}/develop` | `{"settings":Settings}` -> `{"media":Media,"replaced":bool}`: a full-size JPEG next to the RAW file |
| PATCH | `/media/{id}` | `{"takenAt":"..."}` writes capture date into the file's metadata (exiftool), returns Media |

### Edit

```jsonc
{"saveMode": "overwrite",          // "overwrite" (original goes to trash) | "copy" (new file "<name>_edited.<ext>")
 "ops": [                          // applied in order
   {"op": "rotate", "degrees": 90},              // 90 | 180 | 270, clockwise; images and videos
   {"op": "flip", "direction": "horizontal"},    // "horizontal" | "vertical"; images and videos
   {"op": "crop", "x": 0.1, "y": 0.05, "width": 0.8, "height": 0.9},  // fractions 0..1 of the image as it looks after previous ops; images and videos
   {"op": "adjust", "brightness": 10, "contrast": -5, "saturation": 20}, // -100..100; images only
   {"op": "resize", "maxEdge": 2048},            // images only
   {"op": "trim", "startMs": 1000, "endMs": 5000},  // videos only
   {"op": "mute"}                                // videos only
 ]}
```
RAW files can only be edited with `saveMode: "copy"` and the result is a JPEG.
Video edits are slow; the request may take minutes (server timeout 30 min for this route).

### RAW editor

Develops a RAW file from its sensor data (LibRaw's `dcraw_emu`, then PhotoRack's own processing) instead of
its embedded JPEG. All three routes need a RAW file (`category: "raw"`, else 400), the right to create files
in its folder (as saving an edited copy; not through an album, else 403) and LibRaw on the server (else 501
`unavailable`). The RAW file is never changed.

```jsonc
{"temperature": 0, "tint": 0,      // white balance on top of the camera's, -100..100 (warmer, magenta positive)
 "exposure": 0.0,                  // stops, -5..5
 "contrast": 0, "highlights": 0, "shadows": 0, "whites": 0, "blacks": 0,  // -100..100
 "vibrance": 0, "saturation": 0,   // -100..100
 "sharpen": 0, "denoise": 0,       // 0..100
 "curves": {"rgb": [[0,0],[0.5,0.6],[1,1]], "r": [], "g": [], "b": []},  // 2-16 points, inputs increasing, 0..1; [] = unchanged
 "hsl": {"hue": [8 x -100..100], "saturation": [...], "luminance": [...]}} // red, orange, yellow, green, aqua, blue, purple, magenta
 // (from 1.19.0, beside "hsl") "film": "std:kodak-portra-400" ("" = none), "filmAmount": 0..100
```
Missing fields are 0 / empty. Saving writes `<name>_edited.jpg` with the RAW file's metadata (orientation
reset) and remembers the settings; the next save replaces that JPEG (the old one goes to the trash) while it
is still in the same folder, otherwise it makes a new one. The preview takes a second or two the first time
(the RAW file is decoded) and a fraction of a second after that; decoded files are kept on disk
(`PHOTORACK_RAW_CACHE_BYTES`), so this also holds when the editor is opened again later.

## Filesystem operations (rights per operation: see ARCHITECTURE.md)

| Method | Path | Body | Response |
|---|---|---|---|
| POST | `/fs/mkdir` | `{"path":"/personal/New Album"}` | Folder (HTTP 201; 409 if it exists) |
| PUT | `/folders/favorite` | `{"path":"/personal/Trips"}` | 204; marks the folder as favorite for the caller. Needs `read` (virtual nodes like `/`, `/with-me`, `/users` -> 400; a vault root is allowed for its owner only; anything inside a vault -> 404). Idempotent |
| DELETE | `/folders/favorite` | `{"path":...}` (JSON body, or `?path=`) | 204; idempotent. Also works for a folder the caller can no longer read (resolvable path) so stale entries can be cleared |
| PUT | `/folders/cover` | `{"path":"/personal/Trips","mediaId":123}` | 204; makes the item the cover of the folder, for everybody who can open it. Needs `edit` on the folder and `read` on the item, which must be inside the folder's tree (a subfolder item is fine; otherwise 400). Virtual nodes, vault roots and anything inside a vault -> 403; missing folder -> 404. Replaces an earlier choice |
| DELETE | `/folders/cover` | `?path=` | 204; the folder goes back to its automatic cover. Needs `edit` |
| POST | `/fs/rename` | `{"path","newName"}` (file or folder) | `{"path": newPath}` |
| POST | `/fs/move` | `{"paths":[...],"destination":"/personal/X","conflict":"rename"\|"skip"\|"overwrite"}` (`overwrite` trashes the existing target, so it needs `edit` AND `delete` on the destination folder, `read` on the target and no nested folder the caller cannot read; otherwise that entry fails with `forbidden`) | `{"results":[{"path","newPath"?,"error"?,"errorCode"?}]}` |
| POST | `/fs/copy` | same as move | same |
| POST | `/fs/delete` | `{"paths":[...]}` | `{"trashed":N}` (moved to trash) |
| POST | `/fs/download` | `{"paths":[...]}` (files and/or folders) | `{"url":"/api/v1/fs/download/<token>"}` (single-use, 5 min) |
| GET | `/fs/download/{token}` | - | streaming ZIP (store, no compression), folder structure preserved, visibility filter NOT applied for folders (everything supported is included). A token minted by a logged-in user (`POST /fs/download`, album/vault downloads) can only be redeemed by a request authenticated as that same user (cookie or `Authorization: Bearer`; anyone else gets 404 and the token is not consumed); public link tokens are bearer. At most 50 outstanding tokens per user. If the archive cannot be completed the connection is aborted instead of ending cleanly |

Paths of media can be used anywhere a path is accepted. Moving between spaces (personal <-> shared)
is allowed when the user holds the needed rights on both sides (`move` on the source parent, `create` on the destination). Name conflicts with `rename` produce `name (1).ext`.

## Trash

Trash items are visible and restorable to users holding the `delete` right on the original parent
folder (owners of personal folders implicitly) AND who could read the entry before it was deleted:
when a shared folder is trashed its ACL rules (including those of nested folders) are parked with
the trash entry and re-applied to the restored path (also when it comes back as `name (1)`). Entries
whose subtree contained a folder denied to the viewer are not listed for them (no name, no size) and
cannot be restored or purged by them.

| Method | Path | Body | Response |
|---|---|---|---|
| GET | `/trash` | - | `{"items":[{"id":"t_abc","name","originalPath","isDir","size","deletedAt","mediaType":"image"\|"video"\|null}]}` |
| GET | `/trash/{id}/thumb` | - | `image/webp` small thumb (files only, 404 otherwise) |
| POST | `/trash/restore` | `{"ids":[...]}` | `{"restored":N}` (conflict -> restored as `name (1)`) |
| POST | `/trash/purge` | `{"ids":[...]}` (empty array or missing = everything visible to caller) | `{"purged":N}` |

## Uploads (chunked, resumable)

1. `POST /uploads` `{"directory":"/personal/X","filename":"IMG_1.HEIC","size":12345,
   "relativePath":"sub/dir/IMG_1.HEIC"?, "sha1":"..."?, "modifiedAt":"..."?,
   "conflict":"rename"|"skip"|"overwrite" (default "rename"), "dedupe":false}`
   - `relativePath` (folder upload) creates intermediate folders under `directory`; the caller needs
     `create` on every intermediate folder, existing or not (403 otherwise, so existence of denied
     folders is not revealed).
   - Open uploads reserve their size: the quota check counts the sizes of the caller's other open
     uploads into the same personal space and is repeated at `complete`; the data volume must keep
     `PHOTORACK_MIN_FREE_BYTES` (default 1 GiB) free after all pending uploads (507 `insufficient_storage`
     otherwise); at most 50 open uploads per user (429).
   - `conflict:"overwrite"` on an existing file needs `edit` and `delete` on the folder (the old file
     goes to the trash) and read on the target; folders are never replaced by an upload.
   - Video files (all video extensions) must start with a recognised binary container signature
     (mp4/mov/3gp, matroska/webm, avi, mpeg-ts/ps, flv, asf/wmv, ogg); text, XML (DASH manifests),
     playlists and the like are refused with 415 `unsupported_type`.
   - An image whose content is another image format than its extension says (a WebP, HEIC, AVIF, PNG
     or GIF named `.jpg`) is stored with the extension of its content: the returned `media.path` then
     differs from `directory`/`filename`. Inside a vault it is refused with 415 `unsupported_type`.
   - `dedupe:true` + `sha1`: if a file with this sha1 already exists anywhere in the caller's
     personal space -> `{"status":"exists","media":Media}`.
   - `reuse:true` + `sha1` (1.17.0+): if the caller can read a file with this sha1 anywhere in the
     library -> `{"status":"exists","media":Media}` with that file (the caller's own copy first) and
     nothing is put into `directory`. Used by the app when a phone photo is shared to an album. Older
     servers ignore it, so send `dedupe:true` as well.
   - `conflict:"skip"` and the target exists -> `{"status":"skipped"}`.
   - otherwise `{"status":"created","uploadId":"u_...","chunkSize":8388608,"offset":0}`.
2. `PUT /uploads/{uploadId}` with header `Content-Range: bytes <start>-<end>/<total>` and raw
   body (max chunkSize, 8 MiB). Start must equal the current offset, otherwise 409 with body
   `{"error":{"code":"conflict","message":"offset mismatch..."},"offset":N}` (top-level `offset`
   is the server's current offset; clients may also `GET` the status). Response `{"offset":N}`.
3. `GET /uploads/{uploadId}` -> `{"offset":N,"size":N}` (resume after interruption; uploads expire
   after 24h of inactivity).
4. `POST /uploads/{uploadId}/complete` -> `{"status":"done","media":Media}`. Server verifies size
   (and sha1 if supplied, 422-like `bad_request` on mismatch), sets mtime from `modifiedAt`,
   atomically moves into place and indexes immediately.
5. `DELETE /uploads/{uploadId}` -> 204.

## Mobile backup

| Method | Path | Body | Response |
|---|---|---|---|
| POST | `/backup/check` | `{"sha1s":["...", ... up to 5000],"directory"?:"/personal/MobileBackup"}` | `{"existing":["..."],"placing":bool,"elsewhere"?:["..."]}` |
| POST | `/backup/places/check` | `{"sizes":[4711, ... up to 5000]}` | `{"sizes":[...]}`: those of which the caller may edit a file that has no place (1.17.1+) |
| POST | `/backup/places/restore` | `{"size","sha1","blockSize","blocks":["<sha1 of block 0>", ... up to 8192],"data"?:{"<block>":"<base64>"}}` | `{"status":"need","blocks":[0]}`, `{"status":"done","restored":n}` or `{"status":"none"}` (1.17.1+) |
| POST | `/backup/report` | `{"device","folder","appVersion","status":"finished"\|"failed"\|"cancelled","message","onDevice","backedUp","uploaded","already","placed","failed","errors":[{"name","error"}] (at most 20),"startedAt","finishedAt"}` | 204; keeps the last run of each (user, device) for Admin -> Server status |

`/backup/places/*` give photos their place back that the app sent before 1.17.0 with the place blanked
out by Android. The app offers the original by the sha1 of its blocks (`blockSize` 4 KiB to 4 MiB), gets
the numbers of the blocks that differ and sends the same request again with them in `data` (at most
4 MiB). The server writes them only where its file has zeros (or a `free` box in a video) and only when
the result has the given `sha1`; the item keeps its id, path, time, albums and faces.

Without `directory`, `existing` lists the sha1s present anywhere in the caller's personal space (older
apps). With `directory` and placing on (`placing:true`, Admin -> Server status -> Identical files), it
lists only the files already inside that folder, and `elsewhere` lists the others that the caller can
see somewhere in the library: their upload (`dedupe:true`) puts the existing copy into the folder
without receiving the bytes and answers `{"status":"exists","placed":"reflink"|"hardlink"|"copy","media":...}`.
A placed file is a separate file (reflink) or a second name of the same file (hard link, only inside
one user's personal space or inside the shared space); deleting either never deletes the other.

The mobile app uploads to `/personal/<settings.backupFolder>/<deviceName>/<YYYY>/<MM>/` (or
`<YYYY>/` or nothing below the device folder, as chosen on the phone) using `dedupe:true`,
`conflict:"rename"`, and the asset's sha1 and original creation time as `modifiedAt`. Photos shared to
the app from the phone's gallery go to the same folder with `reuse:true` when they are added to an own
album (1.17.0+). Until 1.17.0 the app read photos without the place Android blanks out, so the sha1 of
older uploads can differ from that of the photo on the phone.

## Shares between users and groups

```jsonc
// Share (as seen by its owner)
{"id": 7, "path": "/personal/Trips", "rights": ["read","create"], "createdAt": "...",
 "granteeType": "user",                                       // "user" | "group"
 "grantee": {"id": 4, "username": "maria", "displayName": "Maria"},  // null for group shares
 "granteeGroup": null}                                        // {"id","name"} for group shares
```

| Method | Path | Body | Response |
|---|---|---|---|
| GET | `/users/lookup` | `?q=` (min 2 chars) | `[{"id","username","displayName"}]` (for share dialogs) |
| GET | `/groups/lookup` | `?q=` (may be empty) | `[{"id","name"}]` all groups incl. Everyone, for share dialogs |
| GET | `/shares` | - | `[Share]` shares I created |
| POST | `/shares` | `{"path":"/personal/Trips","username":"maria" \| "groupId":2,"rights":["read","create"]}` (exactly one of username/groupId; `share` not allowed; must include read) | Share |
| PATCH | `/shares/{id}` | `{"rights":[...]}` | Share |
| DELETE | `/shares/{id}` | - | 204 |
| GET | `/shares/received` | - | `[{"id","name","owner":{"id","username","displayName"},"rights":{...object...},"permission","path":"/with-me/<id>","viaGroup":null\|{"id","name"}}]` |

Only folders in `/personal` can be shared this way (shared space access is via the admin ACL).
A user never receives their own folder (group shares skip the owner).

## Public links

| Method | Path | Body | Response |
|---|---|---|---|
| GET | `/links` | - | `[{"id","path","token","url","expiresAt","hasPassword","allowDownload","createdAt","views"}]` |
| POST | `/links` | `{"path","expiresAt"?,"password"?,"allowDownload":true}` | link object (`url` = `PHOTORACK_BASE_URL/s/<token>`) |
| PATCH | `/links/{id}` | `{"expiresAt"?,"password"?,"allowDownload"?}` (`password:""` removes) | link object |
| DELETE | `/links/{id}` | - | 204 |

Public (no auth; token in path; all rate limited):

| Method | Path | Notes |
|---|---|---|
| GET | `/public/{token}` | `{"name","isFolder","requiresPassword":bool,"allowDownload","expiresAt"}` (`requiresPassword` is true only while the link is locked for this client); if unlocked/no password also `"browse"` like `/browse` result for the root of the link |
| POST | `/public/{token}/unlock` | `{"password"}` -> sets cookie `photorack_link_<id>` (HttpOnly, path `/api/v1/public/<token>`, 12h) |
| GET | `/public/{token}/browse?path=` | `path` relative to the link root (`/` = root, e.g. `/sub`), same shape as `/browse` with paths relative to link root |
| GET | `/public/{token}/media/{id}/thumb/{size}` | only media inside the link root |
| GET | `/public/{token}/media/{id}/original` | inline view always allowed for images; `?download=1` only if `allowDownload` |
| GET | `/public/{token}/media/{id}/playback` and `/video` | as above |
| POST | `/public/{token}/download` | `{"paths":[...]}` relative, only if `allowDownload` -> `{"url"}` |

A public link shows what its **owner** may read at the time of the request, restricted to the link
root: nested folders the owner is denied (also rules added after the link was created) are invisible
in browse, thumbnails, originals, playback and zip. Creating a link over a folder whose subtree
contains folders the creator cannot read is refused (403). All paths in link responses are relative
to the link root (`/`, `/sub/x.jpg`), never real or `/shared/...` paths. The visibility filter
(hidden extensions) is not applied; unsupported files are never shown.

Album links and album shares: only items in folders where the album **owner currently holds the
`share` right** (their own personal space, or shared folders with `share`) are visible to anyone but
the owner (grantees and public links); read-only items stay in the owner's private album view. Adding
an item to an album still only requires read. The same holds for media reached through folders linked to the album.

## Albums

Folder sources (linked folders): an album may link folders. Its content is the explicit items
UNION the media currently in the linked folders (recursive or not), deduplicated. All aggregates
(`itemCount`, dates, cover), `GET /albums/{id}`, zip download, public links and album shares use the
same rules as explicit items (see above): the owner's view shows what the owner can currently read;
everyone else only sees items in folders where the owner holds `share`. Vault folders (and
anything inside) cannot be linked (403 `forbidden`; 404 for non-owners) and are skipped by the snapshot endpoint. Linked folders follow renames and moves made
through the API; a source whose folder disappeared stays with `"missing":true`.

```jsonc
// Album
{"id": 5, "name": "Best of 2024", "description": "",
 "owner": {"id": 1, "username": "alice", "displayName": "Alice"},
 "coverId": 123, "coverThumbVersion": "a1b2", "itemCount": 40,
 "startDate": "2024-01-02T...", "endDate": "2024-12-30T...",   // takenAt range, null if empty
 "createdAt": "...", "updatedAt": "...",
 "permission": "owner",      // "owner" | "write" | "read"
 "shared": false,           // has shares or public links
 "folders": [{"id": 7, "name": "Trips", "path": "/personal/Trips", "recursive": true, "missing": false,
              "folder": Folder | null}]}
// folders: linked folder sources visible to the caller. The owner sees all; other viewers only the
// ones they can read AND whose owner holds share on (never a path they cannot open). "path" is the
// caller's virtual path. "folder" (a full Folder object, for rendering a card) is only filled by
// GET /albums/{id}; it is null in lists and when missing. Public links never expose folders.
// AlbumShare
{"id": 3, "permission": "read", "granteeType": "user",
 "grantee": {"id","username","displayName"} | null, "granteeGroup": {"id","name"} | null, "createdAt": "..."}
```

Album shares stay simple: `"permission":"read"` (view, download) or `"write"` (also add/remove
items, rename the album). Album owners only can share albums.

| Method | Path | Body | Response |
|---|---|---|---|
| GET | `/albums` | `?scope=mine\|shared\|all` (default all) | `[Album]` newest updated first |
| POST | `/albums` | `{"name","description"?,"mediaIds"?:[...]}` | Album (201) |
| POST | `/albums/import` | `?albums=7,9`; body: export of Synology Photos, plain text, one JSON object per line and file (`album`,`name`,`owner`,`created`,`item`,`major`,`folder`,`file`,`size`; the query is in `web/src/lib/synology.ts`), max 48 MB | `{"albums":[{"id","name","owner","items","found","missing":[up to 5 paths],"exists","albumId"?,"added"}]}`. Without `albums` only a preview; with it these albums are created for the caller, or added to when they have one of that name. Only files the caller can read are found (from 1.15.0). `?user=id` does the same for another user, with that user's rights and as owner of the albums: only with effective full access, 403 otherwise (from 1.16.0) |
| GET | `/albums/{id}` | `?offset&limit&order=asc\|desc` (by takenAt, default asc) | `{"album":Album,"media":[Media],"total":N}` (visibility filter applied) |
| PATCH | `/albums/{id}` | `{"name"?,"description"?,"coverId"?}` | Album (owner or write) |
| POST | `/albums/{id}/folders` | `{"path","recursive"?:bool}` | AlbumFolder `{"id","name","path","recursive","missing","folder":null}` (201; 200 and the flag updated when the folder is already linked). owner/write; the caller and the owner need `read` on the folder; vault folders -> 403; max 200 sources per album (409 `conflict`) |
| DELETE | `/albums/{id}/folders/{sourceId}` | - | 204 (owner/write); explicit items are untouched |
| POST | `/albums/{id}/folder-items` | `{"paths":["/personal/Trips"],"recursive"?:bool}` | `{"added":N}`; snapshot: adds the media currently in these folders (and subfolders when `recursive`) that the caller AND the owner can read (nested denies and the visibility filter respected; vaults never). Later changes in the folder are not followed. owner/write |
| DELETE | `/albums/{id}` | - | 204, owner only, files untouched |
| POST | `/albums/{id}/items` | `{"mediaIds":[...]}` | `{"added":N}` (owner/write; caller must be able to read each media) |
| POST | `/albums/{id}/items/remove` | `{"mediaIds":[...]}` | `{"removed":N}` (owner/write) |
| GET | `/albums/{id}/shares` | - | `[AlbumShare]` (owner) |
| POST | `/albums/{id}/shares` | `{"username" \| "groupId","permission"}` | AlbumShare (owner) |
| PATCH | `/albums/{id}/shares/{shareId}` | `{"permission"}` | AlbumShare |
| DELETE | `/albums/{id}/shares/{shareId}` | - | 204 |
| POST | `/fs/download` | also accepts `{"albumId":5}` instead of paths | zip of the album's media (flat, visibility filter applied) |

Public links also accept `{"albumId":5}` instead of `path` (owner only). The link object then has
`"albumId"` and `"path":null`; `GET /public/{token}` returns `"isAlbum":true` and its `browse`
contains the album's media (no folders; media `path` is null); `/public/{token}/browse?path=/` works the same way.

## Notifications (the bell)

Each user's own notifications. Events of the same kind and key join one unread item (its `count` grows) until it is read; a user keeps the newest 200. A new item also sends a live `change` event to the user.

| Method | Path | Body / query | Response |
|---|---|---|---|
| GET | `/inbox` | `?limit=` (1..200, default 50) | `{"items":[InboxItem],"unread":N}` newest first |
| GET | `/inbox/unread` | - | `{"unread":N}` |
| POST | `/inbox/read` | `{"ids":[...]}` or `{"all":true}` | 204; 400 when neither is given |
| DELETE | `/inbox` | - | 204, removes all the caller's items |

InboxItem: `{"id","kind","data":{...},"count","createdAt","updatedAt","read"}`. Kinds and their data:
`share` (a folder was shared with the user: `by`, `name`), `album_share` (`by`, `name`, `albumId`),
`new_people` (new unnamed people were found in the user's photos; `count` people; not on the first grouping),
`shared_add` (someone added files to a shared folder the user can read: `by`, `name`, `path` (real); `count` files,
announced after 45 s without more), `link_opened` (the user's public link was opened: `name`, `linkId`; `count` times), `backup_failed`
(administrators, from 1.13.0: a scheduled backup failed: `name`).

## People (faces)

All endpoints return 404 `not_found` when faces are disabled. People are per user.

```jsonc
// Person
{"id": 12, "name": "Maria", "faceCount": 87, "hidden": false,
 "coverFaceId": 91, "thumbVersion": "c0ffee"}   // thumb: /api/v1/people/12/thumb?v=c0ffee
```

| Method | Path | Body | Response |
|---|---|---|---|
| GET | `/people` | `?hidden=true` to include hidden, `?named=true` only named, `?offset=&limit=` (1..500) one page | `{"people":[Person],"total":N,"unnamed":N}` named first by name, then by faceCount desc; `total` counts the matching people, `unnamed` those without a name (hidden only with `hidden=true`); without `limit` all |
| GET | `/people/{id}` | `?offset&limit&order=desc\|asc&albums=1` | `{"person":Person,"media":[Media],"total":N}` newest first (`order=asc`: oldest first); with `albums=1` also `"albums":{"<mediaId>":[{"id","name"}]}`, the albums each returned item is in that the caller can see. For an unnamed person, on the first page, also `"nameSuggestions":[{"name","by","faces"}]`: names that members of the caller's own groups (not Everyone) gave to people with the same faces, counting only faces on media the caller can read |
| GET | `/people/{id}/thumb` | - | `image/webp` 256x256 face crop |
| PATCH | `/people/{id}` | `{"name"?,"hidden"?,"coverFaceId"?}` | Person (setting a name equal to an existing person's name does NOT merge) |
| POST | `/people/{id}/merge` | `{"sourceIds":[...]}` | Person (sources deleted, their faces moved, become manual) |
| GET | `/people/{id}/similar` | `?limit=` (1..50, default 8), `?scope=library` | `{"people":[Person+{"similarity":0.42}]}` people who may be the same person: not hidden, not marked different, similarity (closest mean faces of each period of the photos) at least 0.3, most similar first; only faces of media the caller can read are compared |
| POST | `/people/{id}/not-same` | `{"personId":N}` | 204; the two people are not suggested for each other again |
| GET | `/media/{id}/faces` | - | `[{"faceId","box","personId","personName"}]` |
| GET | `/media/{id}/cover-folders` | - | `{"folders":[{"path","name","isCover"}]}`: the folders on the item's branch, from its own folder up to the root of its space (nearest first), whose cover the caller may set to it (`edit`, no vaults); `isCover` = the item is that folder's cover now. Empty for items reachable only through an album |
| PATCH | `/faces/{faceId}` | `{"personId":12}` or `{"newPersonName":"Ivan"}` or `{"personId":null}` | `{"faceId","box","personId","personName"}` (manual assignment) |
| GET | `/search` | additionally `personId=` | media of that person |
| POST | `/admin/faces/reindex` | - | 202, re-detect faces in all images |

`/admin/status` additionally returns `"faces":{"enabled":bool,"mlReachable":bool,"model":"arcface"|"sface"|"","detected":N,"queue":N}`. `model` = the ML service's face recognition model (`""` until it has answered), `detected` = images analysed so far, `queue` = images waiting for detection (after a model change also the images with faces that are recognized again with the new model). Re-detecting (`/admin/faces/reindex`) keeps face ids and manual assignments when the detected box still matches (IoU >= 0.5); faces of a file whose content changed are re-detected and unmatched faces are dropped.

Videos (from 1.11.0, while the admin setting `faceVideos` is on; off by default): up to 6 frames of a video, one per two seconds and each in the middle of an equal part, are searched like photos, and one face per person is kept (the most certain and largest; faces as similar as clustering needs to join a person count as the same person). Such a face carries the moment of its frame internally: its crop comes from that frame and its box belongs to that frame, so clients do not draw the boxes of a video over the playing video. A video counts in `detected`/`queue` like an image. Turning the setting off stops new videos; faces already found stay.

## Vaults (locked & encrypted folders)

Owner only. For anyone else (including admins and full-access users) all `/vaults/{id}...`
endpoints return 404; such users see the vault root folder in listings with `"vault":{"locked":true}`
and cannot enter it. Errors: 423 `vault_locked` (unlock first), 409 `vault_busy` (encrypt/decrypt
job running), HTTP 400 with code `vault_bad_secret` for a wrong password/key (429 with Retry-After once
rate-limited or locked out). `POST /vaults/{id}/fs/delete` deletes permanently and returns
`{"deleted":N}` (no trash).

```jsonc
// Vault
{"id": 3, "path": "/personal/Private", "name": "Private", "locked": true,
 "autoLockMinutes": 5, "createdAt": "...", "itemCount": 120,     // itemCount null while locked
 "job": null,               // or {"type":"encrypt"|"decrypt","progress":0.42,"error":null}
 "plaintextFound": 0,       // plaintext files dropped into the vault dir (only while unlocked)
 "devices": [{"id": "d_ab12", "name": "Pixel 8", "createdAt": "...", "lastUsedAt": "..."}]}
// VaultItem (Media-like, ids are strings unique within the vault)
{"id": "k3f9...", "vaultId": 3, "path": "/personal/Private/Trip/IMG_1.jpg", "name": "IMG_1.jpg",
 "type": "image", "ext": "jpg", "category": "image", "mime": "image/jpeg", "size": 123,
 "width": 4000, "height": 3000, "durationMs": null, "takenAt": "...", "modifiedAt": "...",
 "thumbVersion": "..."}
```

| Method | Path | Body | Response |
|---|---|---|---|
| GET | `/vaults` | - | `[Vault]` caller's vaults |
| POST | `/vaults` | `{"path":"/personal/Private","password","autoLockMinutes"?:5}` (`autoLockMinutes` 0..60; 0 = lock whenever it is left: the clients lock it when they leave the vault's pages, close or go to the background, and the server locks it after 5 idle minutes as a safety net; new or existing folder in /personal, not inside another vault, no shares/links on it or below - remove them first; password min 10 chars) | `{"vault":Vault,"recoveryKey":"XXXXXXX-XXXXXXX-... (8 groups of 7)"}` (existing content -> encrypt job) |
| POST | `/vaults/{id}/unlock` | `{"password"}` or `{"recoveryKey"}` or `{"deviceId","deviceKey"}` | Vault (unlocked for this session). Lockout counters are separate per secret type (password / recovery key / device key), so password guessing never locks out a device or recovery unlock. Recovery and device unlocks do not depend on the KDF copy in the database |
| POST | `/vaults/{id}/lock` | - | Vault |
| PATCH | `/vaults/{id}` | `{"autoLockMinutes"}` (unlocked; 0..60) | Vault |
| POST | `/vaults/{id}/password` | `{"currentPassword" \| "recoveryKey","newPassword"}` | 204 (re-wraps the DEK, no re-encryption) |
| POST | `/vaults/{id}/recovery-key` | `{"password"}` | `{"recoveryKey"}` (rotates it) |
| POST | `/vaults/{id}/devices` | `{"name","password","pin"?}` (vault must be unlocked AND the vault password is re-verified: 400 when `password` is missing, 400 `vault_bad_secret` when wrong) | `{"deviceId","deviceKey"}` (base64, returned once; store behind biometrics). With `pin` (at least 4 characters: digits, or a pattern as `P` + its dots) the device also needs that PIN: unlock with `{"deviceId","deviceKey","pin"}`; a wrong PIN answers 400 `vault_bad_secret` with `attemptsLeft`, and the 5th wrong one removes the device (409 `vault_pin_removed`) |
| DELETE | `/vaults/{id}/devices/{deviceId}` | optional `{"password"}` | 204. Needs a currently unlocked session or the vault password in the body (423 `vault_locked` otherwise) |
| POST | `/vaults/{id}/decrypt` | `{"password"}` (unlocked) | Vault with decrypt job; at the end the folder is a normal folder again and the vault record is gone |
| DELETE | `/vaults/{id}` | `{"password"}` (body) | 204, permanently deletes the vault AND all its content (no trash) |
| POST | `/vaults/{id}/encrypt-plaintext` | - (unlocked) | Vault with encrypt job for plaintext files found inside |
| GET | `/vaults/{id}/browse` | `?path=/sub` (relative to vault root, `/` = root), `sort`,`order`,`offset`,`limit`,`type` | `{"path","name","breadcrumbs","folders":[{"path","name","itemCount","coverId","coverThumbVersion"}],"media":[VaultItem],"total"}` (paths relative to the vault root) |
| GET | `/vaults/{id}/items/{itemId}` | - | VaultItem + `"exif"` + `"place":null` |
| GET | `/vaults/{id}/items/{itemId}/thumb/{size}` | - | `image/webp`, `Cache-Control: private, no-store` |
| GET | `/vaults/{id}/items/{itemId}/original` | `?download=1` | decrypted bytes, Range, `Cache-Control: no-store` |
| GET | `/vaults/{id}/items/{itemId}/playback` and `/video` | - | as for media |
| POST | `/vaults/{id}/items/{itemId}/edit` | same body as media edit | VaultItem |
| POST | `/vaults/{id}/fs/mkdir` \| `rename` \| `move` \| `copy` \| `delete` | like `/fs/*` with vault-relative paths; `delete` is permanent; `copy` duplicates files and folders recursively inside the vault, re-encrypting each file under a new file id and key (thumbnails regenerate lazily), refuses copying a folder into itself or a descendant, and supports `conflict` like `move` (the mobile app offers "Copy to..." in a vault and calls it) | like `/fs/*` |
| POST | `/vaults/{id}/import` | `{"paths":[...virtual paths outside the vault...],"mode":"move"\|"copy"}` (unlocked; caller needs move/read on sources) | `{"results":[...]}` encrypts into the vault root (or `"into":"/sub"`). The vault stays open until the request ends. For many files send several requests with a few paths each |
| POST | `/vaults/{id}/export` | `{"items":[...],"destination":"/personal/X","mode":"move"\|"copy"}` (each entry is an item id or an absolute vault-relative path starting with `/`; folders by path only) | `{"results":[...]}` decrypts out |
| POST | `/vaults/{id}/download` | `{"items":[...]}` | `{"url"}` single-use zip of decrypted content |

Uploads into a vault: `POST /uploads` with `"directory":"/personal/Private/sub"` (the vault must be
unlocked by this session); on `complete` the server encrypts the file into the vault and returns
`{"status":"done","vaultItem":VaultItem}`. Dedupe never applies to vaults (no plaintext hashes are
kept). `/browse` of a path inside a vault returns 423 `vault_locked` when locked and, when
unlocked, redirects clients by returning 409 code `use_vault_api` with `{"vaultId"}` - clients use
the vault endpoints for everything inside a vault.

## Admin (isAdmin only)

| Method | Path | Body | Response |
|---|---|---|---|
| GET | `/admin/users` | - | `[User]` |
| POST | `/admin/users` | `{"username","password","displayName"?,"isAdmin":false,"quotaBytes"?:null,"groupIds"?:[...]}` | User (creates `users/<username>/`) |
| PATCH | `/admin/users/{id}` | `{"displayName"?,"isAdmin"?,"disabled"?,"password"?,"quotaBytes"?,"resetTotp"?:true,"groupIds"?:[...],"fullAccess"?:bool,"allowedIps"?:[...]}` (`allowedIps` for other accounts only, see `/auth/allowed-ips`; `fullAccess` only by an effective full-access caller; 403 otherwise; cannot remove the last one). A caller without effective full access gets 403 when changing `password`, `resetTotp`, `allowedIps`, `disabled` or `isAdmin` of a full-access account. `password` for the caller's own account is refused (400, use `/auth/password`). The last-administrator and last-full-access guards run in the same transaction as the update (409) | User (disable/password reset revokes sessions; password/TOTP resets are audited as `admin_password_reset` / `admin_totp_reset`) |
| POST | `/admin/users/{id}/login-as` | - | 204 and the session cookie of that user (browser only, at most 8 hours). 403 unless the caller has effective full access, and for oneself, administrators, full-access and disabled accounts. In such a session `/auth/*` (except `me`, `logout`, `login-as/end`) and every change below `/vaults` answer 403 `not_while_acting` |
| DELETE | `/admin/users/{id}` | `?deleteFiles=false` | 204 (files kept unless deleteFiles=true -> moved to trash dir; 403 for a full-access account unless the caller has effective full access; 409 for the last admin / last full-access account; the user's vault registry rows are removed) |
| GET | `/admin/groups` | - | `[Group]` (Everyone first) |
| POST | `/admin/groups` | `{"name","memberIds":[...]}` | Group (name 1-64 chars, unique, case-insensitive) |
| PATCH | `/admin/groups/{id}` | `{"name"?,"memberIds"?}` (memberIds = full replace) | Group (400 for builtin) |
| DELETE | `/admin/groups/{id}` | - | 204, also deletes its ACL rules and group shares (400 for builtin) |
| GET | `/admin/shared-acl` | `?path=` optional: only rules on that exact folder | `{"entries":[AclEntry]}` sorted by path |
| PUT | `/admin/shared-acl` | `{"entries":[{"path","subject":{"type","id"},"rights":[...]}]}` | full replace of ALL rules; returns `{"entries":[AclEntry]}` |
| PUT | `/admin/shared-acl/folder` | `{"path":"/shared/Family","entries":[{"subject":{"type","id"},"rights":[...]}]}` | replaces the rules of one folder only (empty list = inherit); returns `{"entries":[AclEntry]}` for that folder |
| GET | `/admin/shared-acl/effective` | `?path=/shared/Family/Kids` | `{"path","users":[{"id","username","displayName","rights":[...],"traverseOnly":bool,"source":{"path","subject":{"type","id","name"}} \| null}]}` effective permission of every non-disabled user on that folder and the rule that decided it (null source = no rule, or admin) |

```jsonc
// AclEntry
{"id": 3, "path": "/shared/Family/Kids",            // "/shared" or any folder below it
 "subject": {"type": "group", "id": 2, "name": "Family"},   // type "user" | "group"; name = username or group name
 "rights": ["read","create"],                       // [] = explicit no access
 "missing": false}                                  // folder does not exist on disk (anymore)
```

| Method | Path | Body | Response |
|---|---|---|---|
| GET | `/admin/status` | - | `{"version","commit","buildDate","schema":{"current":N,"latest":N,"lastBackup":null\|{"file","at","fromSchema","toSchema"}},"uptimeSec","media":{"images","videos","raw","totalBytes"},"queue":{"metadata","thumbnails","hash","transcode"},"scan":{"running":bool,"lastFullScanAt","lastDurationMs"},"tools":{"ffmpeg":"8.1","imagemagick":"7.1","exiftool":"13.0"},"disk":{"dataFreeBytes","dataTotalBytes"}}` |
| GET | `/admin/dedupe` | - | `{"settings":{"mode":"auto"\|"reflink"\|"off","allowCopy":bool,"mergeUploads":bool},"caps":{"fs","reflink","hardlink","dedupe"},"job":DedupeJob}` |
| PUT | `/admin/dedupe` | settings | the same object; 400 for an unknown mode |
| POST | `/admin/dedupe/run` | `?kind=scan\|merge` | 202 DedupeJob; 409 while one runs. `scan` counts identical files, `merge` makes them share their disk blocks (reflink filesystems) or, inside one space, turns them into hard links. No photo is deleted |
| GET | `/admin/backups` | - | `{"devices":[{"userId","username","displayName","device","folder","appVersion","status","message","onDevice","backedUp","uploaded","already","placed","failed","errors","startedAt","finishedAt","updatedAt"}]}` |
| GET | `/admin/server-backup` | - | ServerBackup (below, from 1.13.0): backups of the server itself |
| POST | `/admin/server-backup/tasks` | BackupTask without `id` + `"password"?` (of the backup, needed when `encrypted`), `"sshPassword"?`, `"secretKey"?` | `{"task":BackupTask,"existing":bool}`. Connects to the place and sets it up; `existing` = versions were found there. 400 `bad_request` with `field`, `backup_wrong_password`, `backup_ssh_auth`; 502 `backup_not_allowed` (not in `PHOTORACK_EGRESS_ALLOW`), `backup_unreachable` |
| PUT | `/admin/server-backup/tasks/{id}` | BackupTask | BackupTask; `kind`, `target` and `encrypted` are ignored, they cannot change |
| DELETE | `/admin/server-backup/tasks/{id}` | - | 204; the versions stay where they are |
| POST | `/admin/server-backup/tasks/{id}/run` | - | 202 BackupRun; 409 `backup_busy` |
| GET | `/admin/server-backup/tasks/{id}/snapshots` | - | `{"snapshots":[{"id","time","bytes","files","photos":bool}]}`, newest first |
| POST | `/admin/server-backup/tasks/{id}/restore` | `{"snapshot","mode":"merge"\|"replace","files":bool,"albums","favorites","people","shares","password"}` | 202 BackupRun. `password` is the administrator's own (403 when wrong). `albums`, `favorites`, `people`, `shares` count for `merge` only. During the second half of a `replace` writes answer 503 `restoring`; then the server restarts |
| POST | `/admin/server-backup/cancel` | - | 204; 409 when nothing can be stopped |
| GET | `/admin/settings` | - | `{"checkUpdates":bool,"faceVideos":bool}` (`checkUpdates` default true, `faceVideos` default false, from 1.11.0: see "People (faces)") |
| PATCH | `/admin/settings` | `{"checkUpdates"?:bool,"faceVideos"?:bool}` | the same object. When on, the admin's browser (never the server) asks `https://api.github.com/repos/FoZo/PhotoRack/releases/latest` for the newest release; see "Update check" in ARCHITECTURE.md |
| PUT | `/admin/login-picture` | `{"mediaId":n}`, or the picture file itself as the body with `?name=file.ext` (at most 60 MB) | `{"loginPicture":"..."}`. Sets the picture on the sign-in page (from 1.16.0). Everybody can see it without an account, so a photo of the library needs the `share` right. A copy of at most 2560 px without metadata is stored in the database |
| DELETE | `/admin/login-picture` | - | 204, back to the drawn background |
| GET | `/admin/security` | - | SecurityStatus (below) |
| PATCH | `/admin/security` | `{"maxFailures"?:3-20,"lockMinutes"?:1-1440,"captcha"?:"off"\|"auto"\|"always","blockedIps"?:[...]}` | SecurityStatus. `blockedIps` is a full replace of addresses and CIDR ranges (at most 500); 400 `bad_ip` for anything else, 409 `own_ip` when an entry contains the caller's address |
| POST | `/admin/security/unlock` | `{"id"}` from `locks` | SecurityStatus; ends that sign-in lock now |
| PUT | `/admin/security/notifications` | `{"enabled","lang":"bg"\|"en","events":{...},"channels":[Channel]}` | SecurityStatus. Full replace, at most 10 channels. `token`, `password` and `header` are write-only: missing = keep the stored value, `""` = remove it. 400 `secret_required` when the server of a channel changes and its secret is not sent again, 400 `bad_channel` for invalid values |
| POST | `/admin/security/notifications/{id}/test` | - | `{"ok":bool,"error"?}` sends a test message through one saved channel |
| GET | `/admin/storage` | - | StorageStatus (below) |
| POST | `/admin/storage/check` | - | StorageStatus after an immediate re-check |
| POST | `/admin/storage/adopt` | `{"confirm":true}` | StorageStatus. Accepts the library that is mounted now as the library of this instance: (re)writes `<data>/.photorack/instance.json` with this instance's id and leaves safe mode. 409 when the data directory is not usable |
| POST | `/admin/storage/confirm-scan` | - | 202. Confirms the pending mass-removal of the scanner (see below) and starts a rescan; 409 when nothing is pending |
| POST | `/admin/rescan` | `{"path"?}` virtual path, optional | 202 |
ServerBackup: `{"available":bool,"tasks":[BackupTask],"runs":[BackupRun] (last 20),"running":null\|BackupRun + {"phase","percent":0-1,"done","total" (bytes),"speed" (bytes/s, 0 = unknown),"secondsLeft" (0 = unknown),"cancelable"},"restarting":bool,"serverTime":"HH:MM","timeZone","folder":{"path","ready","error","freeBytes","totalBytes"},"sshKey","proxied":bool}`.
BackupTask: `{"id","name","enabled","kind":"folder"|"sftp"|"s3","target":{"path","host","port","user","endpoint","bucket","region","accessKey"},"encrypted","photos","vaults","at":"HH:MM","weekday":-1 (daily)..6 (0 = Sunday),"keepDaily","keepWeekly","keepMonthly","limitMB" (MB/s, 0 = no limit; from 1.14.0),"nextRunAt","lastRun":null|BackupRun,"lastSuccess"}`. Secrets are write-only.
BackupRun: `{"id","taskId","kind":"backup"|"merge"|"replace","scheduled","status":"running"|"ok"|"warning"|"failed"|"cancelled","snapshot","result":{"files","bytes","added","trashed",...},"error","startedAt","finishedAt"}`.

DedupeJob: `{"running","kind","started","finished"?,"error"?,"groups","files","bytes","unhashed","done","merged","hardlinks","saved","already","skipped","failed"}`.

| Method | Path | Body | Response |
|---|---|---|---|
| GET | `/admin/audit` | `?offset&limit&userId` | `{"entries":[{"id","time","userId","username","ip","action","target","details"}],"total"}` |

Usernames: `^[a-z0-9][a-z0-9._-]{1,31}$`. Username is the folder name under `users/` and is immutable.

## Security settings

```jsonc
// SecurityStatus
{"maxFailures": 5, "lockMinutes": 15, "captcha": "off", "blockedIps": ["203.0.113.0/24"],
 "locks": [{"id": "p:198.51.100.7|u:bob", "ip": "198.51.100.7", "username": "bob", "until": "..."}], // ip or username missing = any
 "yourIp": "192.168.1.20",
 "notifications": {"enabled": true, "lang": "bg",
   "events": {"newLogin":true,"sessionIp":true,"failures":true,"account":true,"login":false,"links":false,"backup":true},
   "channels": [{"id":"a1b2...","kind":"ntfy","enabled":true,"url":"https://ntfy.sh/my-topic",
                 "secrets":["token"],                       // stored, never returned
                 "lastSentAt":"...","lastError":"...","lastErrorAt":"..."}]}}
// Channel fields by kind
// ntfy:     url (server + topic), token?
// pushover: token (application), user (user or group key)
// webhook:  url (placeholders {title} {message} {event} {user} {ip}), method "POST" (JSON) | "GET", header? ("Name: value")
// email:    host, port, security "starttls" | "tls" | "none", username?, password?, from, to (comma separated)
```

A webhook receives `{"app":"PhotoRack","event","title","message","user","ip","device","time","text","content"}`;
`text` and `content` repeat the message for Slack, Mattermost and Discord.

An account with `allowedIps` gets 403 `ip_not_allowed` on every request from elsewhere; the session stays
valid. A sign-in from elsewhere gets the same 401 as a wrong password.

Requests from a blocked address get 403 `ip_blocked` everywhere except `/meta/health`.

**Sign-in captcha.** When it is needed, `/auth/login` answers 428 `captcha_required` with
`"captcha":{"salt","expires","bits","count","sig"}`. For every `i` from 0 to `count-1` the client finds
a number `n` for which SHA-256 of the text `salt:i:n` starts with `bits` zero bits, and repeats the
request with `"captcha":{...the challenge, "nonces":[n0,n1,...]}`. A challenge is valid for 3 minutes,
once, for the same address and username. The 428 does not count as a failed attempt.

## Storage health

Run at start and every 5 minutes; `/admin/storage` returns the last result. All paths are admin-only.

```jsonc
// StorageStatus
{"checkedAt": "2026-01-31T12:00:00Z", "level": "ok",     // "ok" | "warning" | "error" (worst of everything below)
 "container": true,                                      // running inside a container
 "instanceId": "b3f1...",                                // random id of this installation (null before the first run finished)
 "safeMode": {"active": false, "reason": null, "message": null},
   // reason: "data_marker_missing" | "data_marker_mismatch" | "data_marker_unreadable" | "index_without_library"
 "scanGuard": null,                                      // or {"removed": 900, "total": 1000, "percent": 90, "since": "..."} while a scan is held back
 "markers": {"db": "b3f1...", "data": "ok", "state": "ok"},   // data/state: "ok" | "missing" | "mismatch" | "unreadable"
 "data":  Volume, "state": Volume,
 "warnings": [{"code": "data_not_persistent", "severity": "error", "message": "english text"}]}
// Volume
{"path": "/photos", "mountPoint": "/photos", "fsType": "ext4", "source": "/dev/sda1", "readOnly": false,
 "writable": true, "persistence": "persistent",           // "persistent" | "not_persistent" | "unknown"
 "persistenceReason": null,                              // e.g. "container_root_overlay", "tmpfs"
 "freeBytes": 1, "totalBytes": 2, "freePercent": 41.5, "lowSpace": false}
```

Warning codes: `data_not_persistent`, `state_not_persistent`, `data_read_only`, `state_read_only`,
`data_not_writable`, `state_not_writable`, `data_low_space`, `state_low_space`, `safe_mode`,
`scan_guard`, `state_marker_mismatch`, `mount_unknown`.

Identity markers: the first start writes the same random instance id to
`$PHOTORACK_DATA_DIR/.photorack/instance.json`, `$PHOTORACK_STATE_DIR/instance.json` and the database
(`kv.instance_id`). When the database knows the id but the data marker is missing or different (volume not mounted,
another library mounted) the server enters **storage safe mode**: the scanner and watcher do nothing, no index row,
favorite, album link or trash entry is removed, writes that would change the library (uploads, folder operations,
trash, edits, ... every non-GET request outside `/auth`, `/me`, `/meta`, `/admin`) fail with 503
`{"error":{"code":"storage_unavailable"}}` and `storageOk` is false in `/meta/info`. The mode ends when the
marker matches again (checked every 5 minutes and by `POST /admin/storage/check`) or after `adopt`.
Independently of markers, a full scan that would mark more than `PHOTORACK_SCAN_MAX_MISSING_PERCENT` (default 50) percent of
at least 10 indexed files as missing applies nothing destructive until an admin confirms (`confirm-scan`, or the CLI).
