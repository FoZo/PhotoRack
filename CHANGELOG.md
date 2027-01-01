# Changelog

All notable changes to PhotoRack are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses
[Semantic Versioning](https://semver.org/). The version lives in the `VERSION` file; the mobile app
(`mobile/pubspec.yaml`) carries the version of the release in which it last changed.

## [Unreleased]

## [1.21.0] - 2027-01-01

### Added
- RAW editor: a histogram (red, green, blue) above the sliders that follows every change, with marks for blown
  highlights and blocked shadows.
- RAW editor: decoded RAW files are kept on disk (up to 4 GB, `PHOTORACK_RAW_CACHE_BYTES`, `0` turns it off), so a
  photo opened before, its zoom and its saving no longer wait for the decoding, also after a restart. "Before" and
  settings shown a moment ago appear at once.
- Site: "Retry all" in the upload list, for canceled files too. The browser asks before the page is closed or reloaded
  while files are being sent.

### Changed
- Site: the X of the upload list no longer stops a running upload; "Cancel all" is a separate button under the list.

### Fixed
- Site: with a certain number of photos on the page the scrollbar kept appearing and disappearing and the whole grid
  shook.

## [1.20.4] - 2026-12-31

### Fixed
- Copying or moving many photos into a locked folder at once: the folder locked itself in the middle (after its idle
  time, or when the phone's screen went off) and the remaining files failed. It now stays open until the end, the files
  go in small groups, the app shows the progress, can be stopped, and says why files failed.

## [1.20.3] - 2026-12-31

### Fixed
- Site: a folder whose name starts with a dot (`.trip`) can be uploaded; it gets the name without the dot. Every file
  of it was refused before. Hidden and system folders inside an uploaded folder are left out.
- Site: "Clear list" and the close button of the upload list also remove the files that failed. They did nothing when
  every file had failed.

## [1.20.2] - 2026-12-31

### Fixed
- App: swiping through a large album no longer makes the app close by itself. Since double tap zoom was added, the
  large picture of every photo passed stayed in memory. Only those around the open photo are kept now.
- App: a turned or edited photo is shown at once in place of the old one. A photo whose file name ends in capital
  letters (`.JPG`, as cameras write it) kept showing the old picture. After turning a RAW file its turned copy opens.
- App: a message such as "moved to trash" is shown above the buttons of the viewer and no longer covers them.
- App: deleted photos are gone from the timeline at once, also over a slow connection.
- "Move to" and "Copy to" offer the own locked folders too, in the app and on the site: the folder is unlocked, then a
  place inside is chosen. Until now files got there only from inside the locked folder or by dragging on the site.
- App: the filmstrip item in the menu of the viewer is in line with the others.
- Overwriting an edited photo keeps capital letters in the file extension. The file was renamed to `.jpg` before and
  with that lost its favorite mark and its place in albums.

## [1.20.1] - 2026-12-30

### Fixed
- Administration: the list of users fits on the screen again. Password and two-step resets, switching off and deleting
  are in the menu at the end of the row, and on wide screens the sections are a list beside the content.

## [1.20.0] - 2026-12-30

### Added
- Administration, Users: "Sign in as…" opens the site as that user sees it, with their folders, albums and people,
  and changes are made on their behalf. For administrators with active full access, and not for other administrators.
  A band on top leads back to the own account. It ends after 8 hours at the latest, and everything is in the audit
  log under both names. Locked vaults, the password and the sign-in settings of the user stay out of reach.

### Changed
- Film looks (LUT files) are added and removed in Administration, Film looks, instead of in the RAW editor. They are
  for all users of the server, as before.
- Full access also works when signed in with a passkey, without an authenticator app. Whoever is signed in with a
  passkey since before this version has to sign in once more.
- An account with full access and a passkey, but without two-step verification, can change its sign-in settings only
  when signed in with the passkey.
- `photorack user reset-2fa` also removes the passkeys of the account.

### Fixed
- The built-in folders "All users", "Personal", "Shared" and "Shared with me" are shown in the language of the user.

## [1.19.0] - 2026-12-30

### Added
- RAW editor (site): recipes. One click gives the photo the look of a film: 26 films of Fuji, Kodak, Ilford, Agfa,
  Polaroid and Rollei from the public RawTherapee Film Simulation Collection (CC BY-SA 4.0), with a slider for the
  strength, and six looks made with the editor's own sliders (Classic Chrome, Classic Negative, Eterna, Gold 200,
  CineStill 800T, Acros + R).
- An administrator can add more film looks from `.cube` or HaldCLUT files (sRGB), for all users of the server.
- Own recipes: "Save as recipe" keeps the current look under a name, for that user only, to use on other photos.

### Fixed
- RAW editor: the color mixer no longer makes dark or colorful patches in nearly white places.

## [1.18.1] - 2026-12-29

### Changed
- App: uses less battery. The automatic backup (every hour and whenever the app is opened) first looks whether the
  chosen albums changed since the last complete backup, and otherwise ends at once: without going through all photos
  and without the network. A whole run is still made once a day.
- App: does not search for TVs and does not ask for new notifications while it is not on screen, and updates the
  progress notification only when it changes.

## [1.18.0] - 2026-12-29

### Added
- Videos larger than 1080p can be watched in a smaller copy (1080p), for a slow connection: a quality list in the bar of
  the viewer on the site, "Watch in 1080p" in the menu of the viewer in the app. The video goes on from the same place.
- On mobile data the app plays the 1080p copy of such a video when it is ready. When it is not, the original starts at
  once and the copy is made for the next time. On Wi-Fi it is always the original.

### Changed
- Videos play as their original, in full quality, whenever the device or the TV can play it. Until now a 1080p copy
  that had been made before was preferred, so videos watched with an older version stayed in 1080p.

### Fixed
- App: the albums to back up can be chosen after the first question of Android about the photos was skipped, refused or
  answered with selected photos only. Android does not ask again by itself, so the app saw few albums or none. It now
  asks once more, says what is missing and opens the settings of the phone.
- The converted copy of an upright video has 1080 pixels on its short side, as that of a lying one, instead of 608.

## [1.17.1] - 2026-12-28

### Fixed
- Photos and videos that the app uploaded before 1.17.0 get back the place they were taken at. After a backup started
  in the app, it compares the photos on the phone with those on the server and sends only the few missing bytes, not
  the whole files. Albums, faces, favorites and folders stay as they are, and no second copies appear. It works for
  photos that are still on the phone and needs both the server and the app at 1.17.1.
- The place of videos from phones is found: it was never read when the camera writes it at the end of the file, as
  most do. Videos already in the library are looked through once in the background.

## [1.17.0] - 2026-12-28

### Added
- App: PhotoRack is in the "Share" menu of the phone's gallery and other apps. Select photos and videos, share them
  to PhotoRack and choose an album, make a new one, or only save them on the server. New photos are saved next to
  the backup of the phone or in a folder you choose; a photo that is already in the library is added to the album
  without a second copy.

### Fixed
- App: photos and videos uploaded from the phone keep the place they were taken at. Android blanks it out for apps
  that do not ask for a separate permission, and the app did not, so backed up photos were missing from the map.
  The app now asks; when it may already read the photos, Android usually grants it without a question. Photos that
  were backed up before stay as they are on the server.
- App: closing a photo no longer throws a long album, folder or other list back towards its start. When the library
  was refreshed meanwhile (a finished backup, a favorite), only the first 200 photos were loaded again. The list also
  shows the photo that was open last, and keeps its place when the phone is turned.

## [1.16.1] - 2026-12-26

### Changed
- App: the cast button of the viewer is always there, also when no TV has been found. The list of TVs it opens
  searches harder and says what to check when none is found or casting cannot start, with a technical line that shows
  what the phone sees.
- App: on narrow screens the filmstrip switch of the viewer is in the menu, so that all buttons fit.
- The app keeps its version when a release changes nothing in it, so phones are no longer offered an update with
  nothing new in it. The app's version is the release in which it last changed: server 1.17.1 can come with app 1.17.0.

## [1.16.0] - 2026-12-26

### Added
- Themes in seven colors for light and dark mode, and own colors: the main color and the page background in light
  and in dark mode. The other colors follow, so that text stays readable. They are saved in the account and are the
  same on the web and in the app. Web: Settings > Display. App: Settings > Colors. Viewing a photo stays dark.
- Administrators can put a picture on the sign-in page, also shown in the app: Administration > Sign-in page, or "Use
  on the sign-in page" in the menu of a photo. Everybody who opens the page sees it. The copy that is used has no
  place, date or camera in it.

### Changed
- Videos in HEVC, such as those recorded by newer phones, start at once: the app and browsers that can play them get
  the original in full quality. The server makes a converted copy only when the device cannot play it.
- New sign-in page on the web and in the app.
- Import from Synology: the albums are listed by owner, and only your own are ticked. An administrator with active
  full access can import for another user.

## [1.15.0] - 2026-12-26

### Added
- Albums > Import from Synology takes over the albums of Synology Photos. A command shown there writes them to a
  file; PhotoRack finds the photos by name, size and folder, shows how many it found, and creates the chosen albums.
  Guide: `docs/SYNOLOGY.md`.

## [1.14.2] - 2026-12-24

### Fixed
- Web: the list of countries on the map covered the information panel of a photo opened from there.
- Web: photos on the map ran out of their white frame, panoramas most of all.

## [1.14.1] - 2026-12-23

### Fixed
- Shared folders where the user can open only some of the subfolders (often "Shared" itself) looked closed, with a
  lock and no cover. On the web and in the app they now look like every other folder. The cover is always a photo
  the user may see.
- Web: buttons at the bottom of a dialog no longer run out of it when their texts are long, such as in the dialog
  that changes whose face it is.

## [1.14.0] - 2026-12-23

### Added
- Admin > Backups shows how much is copied, the speed and the time left while a backup or a restore runs.
- A speed limit for each backup, so that it leaves the disks and the network free for other things.

### Changed
- When the backup folder is not mounted because `docker-compose.yml` is older than 1.13.0, Admin > Backups says
  so instead of reporting a folder that is not writable.

## [1.13.0] - 2026-12-23

### Added
- **Backups of the server in Admin > Backups**: scheduled copies of the database and settings and, if you
  want, the photos and vaults, to a folder (another disk), another computer (SSH/SFTP) or S3 storage. Only what
  changed is copied, several versions are kept (daily, weekly, monthly), and the copy can be encrypted with a
  password. A failed backup is announced to the administrators.
- Restore by date: *merge* brings back what is missing and touches nothing else, *full replace* makes everything as
  it was, with newer photos in the trash and the present state saved first. It also works on a freshly
  installed server. Guide: [docs/BACKUP.md](docs/BACKUP.md).

### Upgrade notes
- **Take the new `docker-compose.yml`** (or `docker-compose.gpu.yml`) for backups: it mounts the backup folder
  (`PHOTORACK_BACKUP_HOST_DIR`, default `./backup`) and adds the small `egress` service. The app still has no
  internet access; `egress` connects only to the addresses in `PHOTORACK_EGRESS_ALLOW`, none by default. Set
  `TZ` in `.env` for the hour of the backups.

## [1.12.2] - 2026-12-23

### Fixed
- Large panoramas open: the preview failed with "The photo could not be loaded" because the photo was
  decoded at full size and did not fit in the container's small temporary space. JPEG panoramas are
  now decoded at a fraction of their size (and much faster), other formats use the state volume. The
  same goes for editing them.

## [1.12.1] - 2026-12-22

### Fixed
- App: a double tap on a photo always zooms in, at the tapped spot, and a second double tap goes
  back to the whole photo. Before it stepped through "fill the screen" and "original size", and a
  step that changed nothing looked like a missed tap.

## [1.12.0] - 2026-12-21

### Added
- Photos are grouped by date everywhere, as in the timeline: a heading per month and day on the
  site and per day in the app, in folders (when sorted by date, also with subfolders), albums,
  favorites, search, places, the vault and public links.
- Casting a video from the app: a seek bar, 10-second jumps and a pause button that follows the TV.
- The vault in the app can be sorted (date, name, size) and filtered (all, photos, videos), like
  the other folders.

### Changed
- Casting a video browsers cannot play (HEVC, also VP9 and AV1 in MP4/MOV) sends the original to
  the TV at once: Google TV devices play it themselves, so there is no wait for a conversion. When
  the TV cannot play it, the site and the app switch to the converted copy as before.

### Fixed
- The "With subfolders" button on the site has the height of the buttons next to it.
- App: the video player shows the time and the progress bar on one line.
- App: the auto-lock choice when a folder becomes a vault no longer squeezes its title into a
  narrow vertical column.

## [1.11.0] - 2026-12-20

### Added
- "With subfolders" in a folder (site and app): the folder then lists the photos and videos of all
  its subfolders too, with the usual sorting (date, name, size) and type filter. Subfolders the
  user may not open stay out.
- The app has the "All / Photos / Videos" filter in Folders and in the Timeline, like the site.
- Faces in videos: up to six frames of every video are searched for faces, and each person found
  is kept once per video, so videos appear on the people's pages. Off by default (each video costs
  about as much as six photos, once): Admin > Faces > "Search videos for faces too".

### Changed
- Shared folder permissions: every inherited rule of a subfolder now has a "Change here" and a
  "Remove here (no access)" button, so a right given on a parent folder can be changed or taken
  away for one subfolder without picking the user or group again.
- The screen stays on while a slideshow runs, in the app and on the site, so it no longer stops when
  the phone or computer would lock; this matters most while casting to a TV.

## [1.10.0] - 2026-12-20

### Added
- Cast photos and videos to a Chromecast or Google TV: a cast button in the viewer of the app
  (Android) and of the site (Chrome and Edge, on https). Once a TV is chosen, every photo opened or
  swiped to follows on the TV, the slideshow too; videos play on the TV. The TV gets a signed link
  for one item at a time that works only while the session that sent it exists; vault content is
  never cast.

## [1.9.0] - 2026-12-19

### Added
- Two-step verification by e-mail, as an alternative to the authenticator app (an account uses one
  of the two): at sign-in a 6-digit code is mailed (valid 10 minutes, 5 tries, "Send again"). Set up
  in Settings > Security (web) or Settings > Two-step verification (app), also when the server makes
  two-step verification mandatory. The mail goes through the mail server of the e-mail channel in
  Administration > Notifications (it may be switched off for notifications). Full access still needs
  the authenticator app. Recovery codes work for both.
- Passkeys: sign in on the web with the phone's or computer's screen lock (fingerprint, face or PIN),
  without the password and the second step. Added in Settings > Security after confirming the
  password; listed there with when each was last used, and can be renamed or removed. They need the
  server's address in `PHOTORACK_BASE_URL` to be https with a host name, and work only at that
  address. The password keeps working. An admin's reset of the password or of two-step verification
  removes the account's passkeys.
- Locked folders (vaults) can lock "when I leave it": every opening asks for the password (or the
  fingerprint in the app). They lock on leaving the folder, closing the tab or the app, or sending
  the app to the background; the server locks them after 5 idle minutes in case a device could not
  say so. Chosen in the vault's settings or when locking a folder.
- Locked folders open with a PIN or a pattern of their own, as a phone's secure folder: set up in
  the folder's settings, separately on each phone and each browser (the fingerprint unlock of the
  app stays). The PIN works only together with a key kept on that device; after 5 wrong tries it is
  removed and the password is needed again.

## [1.8.2] - 2026-12-19

### Fixed
- Android app: the background backup failed every time ("Backup stopped", or the notification
  about an interrupted copy) and only the backup started in the app worked. Without a screen the
  gallery library could not check the permission and stopped with an error; the background job now
  relies on the access given in the app.

## [1.8.1] - 2026-12-18

### Added
- RAW editor: zoom (mouse wheel, + and − buttons, double click for 100%; drag to move). When zoomed
  in, the visible part is rendered by the server at full size, so sharpening and noise reduction
  look as in the saved JPEG. The first zoom on a photo takes a few seconds (it decodes the whole RAW).

### Changed
- Web viewer: one edit button. On a RAW file it opens the RAW editor, on anything else the ordinary
  editor (the separate RAW editor button is gone). A photo with a hidden RAW version shows an orange
  "RAW" mark in the top bar instead of the black dot; clicking it opens the RAW.
- Android app: a background backup that cannot reach the server (the phone away from home, say) no
  longer leaves "Backup stopped" in the notifications every hour: it just tries again. Other stops
  say why.

## [1.8.0] - 2026-12-16

### Added
- Android app: a fast scroll thumb on every long list and grid (folders, albums, people, search,
  favorites, trash, a person's photos, ...), shown while scrolling; dragging it shows the month (or the
  album/folder) where it is. The photos of a person in date order have month headings.
- Web: the photos of a person in date order have the date scrubber of the timeline; all their pages
  load one after the other so that it reaches the whole history.
- Notifications (a bell in the web's top bar; "Notifications" in the app's More, with the count on the
  More tab): a folder or an album was shared with you, new people were found in your photos, someone
  added photos to a shared folder you can read (one notification per batch), your public link was opened.
- People: names from your group. When a member of one of your groups (not Everyone) named a person with
  the same faces, an unnamed person shows "Miri calls this person Maria" with a button to use the name
  (only faces on photos you can see count).
- People: a face in a photo can be made the picture of its person (click the face, "Use as their photo";
  in the app, in the faces list under the photo).
- People: the selected people can be merged into another person that is not selected; the Android app
  can select several people too ("Select" in the top bar) and merge them into one of them or into
  another person.
- People (web and Android app): Maybe the same person. A person's page suggests people who may be the
  same person (the grouping keeps a person apart when it is not sure). Merge them, or mark them as not
  the same, which is remembered. Nothing is merged automatically. Only faces in photos you can open are
  compared.

### Changed
- Web: the RAW editor button shows whenever a photo has a RAW file. Without the right to create files
  in the folder (the developed photo is a new JPEG beside the RAW) it says so when clicked, instead of
  being missing while the editor of the photo itself was offered.
- Web: a photo with a hidden RAW file (RAW + JPEG pair) is marked with a small black dot instead of the
  +RAW label, in the grid and in the viewer; hovering it says so, clicking it in the viewer opens the
  RAW file. The RAW editor button (sun) in the viewer is orange.
- People (web and Android app): only the named people are shown at first; Show unnamed lists the others
  too. With thousands of people found in a large library the page was huge. The list loads in pages
  while scrolling instead of all at once. `GET /people` takes `offset` and `limit` and returns `total`
  and `unnamed`; without `limit` it still returns everybody.

### Fixed
- People: a merge could come undone a moment later: the next grouping of the faces split the person's
  own faces off into a new unnamed person. A merge now confirms all the faces of the person that
  stays, and a grouping pass that started before a merge or a face change no longer writes over it.
- People: after a merge, rename or hide the pages waited for all the user's faces to be grouped again
  (long with tens of thousands of faces), so they seemed not to refresh. The grouping now runs in the
  background; only a change of what the user can see still waits for it.
- People: when an unnamed person is merged with a named one, the named one stays (web and app).
- Viewer: the large preview of big JPEG photos (about 30 MP and more, e.g. 40 MP Fujifilm) failed with
  415 on slower servers: the photo was decoded at full size and the preview timed out. It is decoded at a
  fraction of the size again, about ten times faster: 2.5 to 3 s for the large preview of a 40, 61 or
  102 MP photo. Photos up to 300 MP (was 100 MP) get previews, so medium format (102 MP) and pixel-shift
  images too.
- Web: tables with buttons (groups, users, ...) were out of line: the button cell was not a table cell,
  so borders and rows did not match. The buttons stay on one line where there is room, the many buttons
  of a user wrap in two or three rows on narrower screens, and a user's groups no longer spread across
  the row on a phone.
- Shared space rights: once a folder got a rule of its own, the rules it inherits disappeared from the
  page although they still apply to everybody without a rule there. They are always shown now, and those
  replaced by the folder's own rules (a rule for the user, or for a group the user is in) are marked.
- Android app viewer: when the large preview cannot be made the app no longer tries again in a loop
  (the photo seemed to vanish and come back); the medium preview stays, drawn over the small one.

## [1.7.2]

### Added
- Android app: a person's photos can be sorted like on the web: newest or oldest first, by album or by
  folder, and the albums or folders ordered by name, date or number of photos. The choice is remembered.

### Fixed
- Web viewer: when the preview of a photo could not be loaded (the server busy), a broken image was shown.
  It now tries again twice, falls back to the smaller preview, and otherwise says so with a Try again button.
- Android app viewer: the same problem (a broken image icon instead of the photo). It now tries again
  twice, shows the smaller preview meanwhile, and otherwise keeps it with a Retry button.
- Server: a preview that cannot be made is now logged with the reason (before, only small thumbnails were).

## [1.7.1]

### Added
- Web: when a person's photos are shown by album or by folder, a second menu orders the albums or folders:
  by name, newest or oldest first, or most photos first. The choice is remembered.

### Fixed
- People: while the faces were being recognized again with the new model, People, a person's photos and
  even the people's pictures loaded very slowly, and renaming or hiding a person lagged: every request
  loaded all faces of the library only to find that grouping had to wait. It now checks that first, at
  almost no cost.
- ML service: no more deprecation warnings in its log.

## [1.7.0]

### Added
- Web: RAW editor. A RAW file (or the RAW file of a RAW + JPEG pair) opens from the viewer's sun button
  with sliders like a RAW converter's: exposure, contrast, highlights, shadows, whites, blacks, white
  balance (temperature, tint), vibrance, saturation, sharpening and noise reduction, a tone curve (RGB
  and per channel) and a color mixer (hue, saturation and luminance of eight colors). The picture is
  developed from the RAW data on the server and updates while a slider moves; Before shows the photo as
  shot. Save makes a full-size JPEG next to the RAW file with its metadata, and saving again replaces
  that JPEG; the settings are remembered. The RAW file is never changed. The server image now includes
  LibRaw (`libraw-tools`).
- Web: the photos of a person can be sorted newest or oldest first, under a heading per month, or shown
  by album (a photo in two albums in both, the rest under "Not in an album") or by folder. The choice is
  remembered. API: `GET /people/{id}` accepts `order=asc` and `albums=1`.

### Changed
- Faces are recognized with ArcFace (InsightFace), which tells look-alikes such as brothers and sisters
  apart much better than SFace: in a test with two sisters SFace could not separate them at any threshold,
  ArcFace with a clear margin. Its licence allows non-commercial use only, so the model is not in the image:
  the new one-shot `ml-models` service of the compose file downloads it once (about 290 MB, checked against
  a pinned SHA-256) and the ML service, still without internet access, reads it from the new `ml-models`
  volume. **Take the new compose file** (or copy those parts into yours, see docs/UPGRADING.md); without it
  the ML service keeps using SFace. The ML memory default rises to 1.5 GB.
- After the switch every image with faces is recognized again in the background (Admin > Server status
  shows the queue). The people stay as they are until that is done; then they are grouped again once:
  a person that turns out to be two keeps its name for the larger part, and names and manual assignments
  are kept.
- Faces are compared with how a person looked around the date of the photo instead of with all of their
  photos, and new people are formed in date order: a younger child's baby photos no longer join an older
  brother or sister, whose baby photos they resemble. Grouping is also faster, and uses all CPU cores.
- Admin > Server status (`/admin/status`) also reports the face model.

### Fixed
- App (Android): the phone backup kept stopping. Android froze a backup started in the app as soon as the
  screen turned off or another app came to the front, and stopped a background backup after 10 minutes.
  A backup now runs as a foreground service with its progress notification, in the app and in the
  background, so it goes on until it is done. Android only allows that in the background when the app is
  exempted from battery optimization: the Backup screen asks for it when the backup is turned on and
  shows a warning with an Allow button while it is missing (on Samsung phones also with where to take
  PhotoRack out of the sleeping apps).
- Web: in the light theme, the photo editor's texts were almost invisible (light grey on white) when it was opened from the
  viewer.

## [1.6.1]

### Changed
- People: two faces of the same photo are never put into the same person, and a face that looks almost
  equally like two people (often brothers and sisters) is left unnamed instead of being given to one of
  them. Existing automatic groupings are checked again under these rules after the update; faces
  assigned by hand are not changed.

### Fixed
- Places (web and app): a country or city whose newest photo has no thumbnail (it could not be made)
  showed a broken image as its cover; the newest photo with a thumbnail is used instead, and the web shows
  the map icon if a cover still fails to load.
- Thumbnails: in a folder with many RAW files on slow storage, some thumbnails failed for good ("not
  supported") because their time limit ran while they were still waiting in the queue. Waiting no longer
  counts, a thumbnail that is not ready in time is tried again, the web grid retries it and shows a
  placeholder instead of a broken image, and JPEG thumbnails are made about three times faster. The
  server log now says why a thumbnail could not be made.

## [1.6.0]

### Added
- App: several servers and accounts. Tapping your name in More lists them: switch between them, sign in
  again, add another server or account, or remove one from the phone. Signing out keeps the account in
  the list, so signing in again keeps what the phone already backed up there.
- App: the phone backup goes to one chosen server (Backup -> Backup goes to, shown when there is more than
  one); what was uploaded is remembered per server, so switching never makes the app skip or repeat files.
- App: Settings -> Change address moves the app to a new address of the same server, for example after a
  domain change, without signing in again; the error screen offers it too when the server cannot be
  reached. The session is sent to the new address only after the server there proved to be the same one.
- Server: `/meta/info` has `serverId`, a random id of the server that is the same at every address.

### Fixed
- App: after signing out and in to another server, the backup still counted the files uploaded to the
  first one as done and did not upload them.

## [1.5.1]

### Added
- Photo viewer (web and app): when a photo has a RAW file beside it, the yellow "+RAW" button in the tools
  opens the RAW file in its place, to view or edit it (an edit of a RAW is saved as a new file); "RAW ✕"
  goes back to the photo.

### Changed
- A photo with a RAW file beside it is marked "+RAW" instead of "RAW" in the web viewer, so it no longer
  looks as if the RAW were shown. The app's photo grid no longer marks it at all.
- Web, Folders: the folder path sits in the top bar after the folder tree button, the "Up" button is gone
  (the path does that), and New folder and Upload here moved into the "..." menu at the right end.

### Fixed
- App: the Backup icon in More moved into the corner of its box while a backup was running.
- App: the More tab always opens on its list; it used to come back to the page last opened from it.
- Uploads and phone backup: a picture whose name says .jpg but which really is WebP, HEIC, AVIF, PNG or GIF
  (messaging apps such as Viber save them like that) was refused as "file type not supported". It is now
  kept, with the extension of what it really is (IMG-...-V.jpg becomes IMG-...-V.webp).
- Release images: the web UI, the server binary and the place dataset are built without arm64 emulation,
  which could hang the build for hours.

## [1.5.0]

### Added
- Phone backup into folders that already hold the photos: when the server already has a photo (for example
  an older backup copied from another NAS), the app does not upload it again. The server puts the existing
  file into the backup folder instead, without taking the space twice: as a reflink on btrfs, XFS, bcachefs
  and ZFS, or as a hard link on ext4 and other filesystems (only inside one user's space or inside the shared
  space). The best way is chosen for each filesystem by itself; Admin -> Server status -> Identical files can
  limit it to reflinks, allow full copies, or turn placing off. Deleting one of the copies never deletes the
  other.
- Duplicate scan in Admin -> Server status: how many photos are stored more than once and how much space the
  extra copies take, and "Deduplicate", which makes identical files share their disk space (no photo is
  deleted and nothing changes for the users). New uploads can share blocks with identical files on their own.
- Phone backups in Admin -> Server status: the last backup of every phone of every user, with what was
  uploaded, what was already on the server, what is left and the errors.
- The backup folder set in Settings (web or app) is created when it does not exist yet; a vault is refused.
- App: the backup folder is chosen from the folders of the personal space (or a new one), and the subfolders
  below the phone's folder can be year and month (as before), year, or none. After each run the app says
  how many files were uploaded and how many were already on the server, and it asks before uploading more
  than 500 files.
- App: the phone's folder is named after the device name set in the phone's settings; it can still be
  changed. Phones that backed up before keep their folder.
- Limits for background processing in Admin -> Server status, applied without a restart: how many jobs run at once
  (1 up to the number of CPUs), low priority for the programs it starts (on by default, so the interface
  stays responsive), and when it runs: always, only between two times of day (e.g. 22:00-06:00) or paused.
  Viewing a photo or playing a video is never held back. A hard CPU cap per container can be set in `.env`
  with `PHOTORACK_CPU_LIMIT` and `PHOTORACK_ML_CPU_LIMIT` (no cap by default).
- Translations into any language: one file per language for the web interface
  (`web/src/i18n/locales/<code>.json`) and the app (`mobile/lib/l10n/app_<code>.arb`), picked up by
  themselves and listed in Settings by their own names; plural forms follow each language's rules and
  right-to-left languages switch the page direction. `docs/TRANSLATING.md` explains how to add a language or
  correct a text, and a GitHub issue form asks for one. Every language must contain every text (the tests
  check it, `CONTRIBUTING.md` states the rule).
- Sixteen more languages for the web interface and the app: Arabic, Chinese (Simplified), Dutch, French, German,
  Greek, Hindi, Italian, Japanese, Polish, Portuguese, Romanian, Russian, Spanish, Turkish and Ukrainian. They are
  machine translations; `docs/TRANSLATING.md` lists their status and corrections from speakers are welcome.
- The language picker in headers and on the sign-in page lists every language instead of switching between two.

### Changed
- Photo viewer (web and app): by default only Back (Close on the web) and a Tools button are shown, so the photo
  has the screen; Tools shows the other buttons and the filmstrip, and the choice is remembered. On the web the
  E key does the same.
- The timeline, search, memories and the map show identical files (same content in two folders) once.
- The default backup folder is `MobileBackup` (was `Mobile Backup`). Accounts that used the old default keep it.
- RAW + JPEG pairs: each user chooses in Settings (web and app) whether the image (JPEG, HEIC, PNG, ...)
  is shown, the RAW, or both; the image stays the default. An image with a RAW pair now has a "+RAW" badge
  instead of "RAW", which made it look as if only RAW files were shown. Older apps keep working with their
  on/off switch.
- A new account starts in the language of the browser or phone (if PhotoRack has it, else English) instead
  of Bulgarian, and keeps it on the server after the first sign-in. Existing accounts keep their language.
- Deleting a user asks once, in one dialog, whether the files go to the Trash or stay on disk; closing it
  cancels. The delete button is disabled, with the reason, for yourself and for the last administrator or
  full-access account (the server already refused these).
- Creating a user: the name comes first and the username is filled in from it (lowercase, Cyrillic
  transliterated, words joined with a dot, e.g. "Георги Василев" -> `georgi.vasilev`); it can still be edited,
  capitals typed into it become lowercase, and the allowed characters are shown below it. In Bulgarian
  "Показвано име" is now "Име".
- App: the bottom bar is Timeline, Folders, Albums, More. Backup moved into More (a dot on More shows while
  it runs); its long name wrapped out of the bar. Tab labels never wrap any more.
- App: the actions on a person are easier to find. Press and hold a person in People to name, merge or
  hide them (a hint says so), and an opened person shows buttons for these in the top bar instead of a menu.

### Fixed
- Far fewer wrong face matches. A face now joins a person only when it resembles the person's
  average **and** enough of the person's own faces; before, faces that shared only sunglasses (or a mask)
  could gather into one "person". Tiny faces (under 60 px, `PHOTORACK_FACE_MIN_PX`) and uncertain
  detections are no longer grouped automatically, and the default `PHOTORACK_FACE_THRESHOLD` is now 0.50
  (was 0.40). After the update every user's faces are grouped again on their own: wrong automatic matches
  are taken away, names and manual choices stay. Some people may now be split in two: merge them.
- App: back (button and swipe) works as expected. A swipe closed the open screen of every tab, also
  the hidden ones, so back seemed to do nothing or jumped elsewhere; now it closes only what you see.
  At the root of a tab back goes to the start tab, and only from there leaves the app. Search opened
  from the timeline and folders opened from "Shared with me" now stay in their tab, so back returns there.
- A folder that holds only subfolders (such as Personal or Shared) shows how many instead of "Empty",
  in the app and on the web.

## [1.4.2]

### Security
- The images now install the newest fixed versions of their base system packages (Alpine, Debian) at build
  time, so a release or a daily security rebuild no longer waits for the base images to be refreshed.
  The 1.4.1 images have fixable high-severity vulnerabilities in busybox, OpenSSL, glibc, PAM, util-linux,
  zlib and zstd for this reason.

### Changed
- **The compose files listen only on `127.0.0.1:8080` by default**, as plain HTTP for a reverse proxy you
  already run, instead of on ports 80/443 of every interface. New settings in `.env`: `PHOTORACK_TLS`
  (`off`, `auto` = Let's Encrypt as before, `internal`), `PHOTORACK_LISTEN_ADDRESS`, `PHOTORACK_HTTP_PORT` and
  `PHOTORACK_HTTPS_PORT`. **If PhotoRack does HTTPS itself, add `PHOTORACK_TLS=auto`,
  `PHOTORACK_LISTEN_ADDRESS=` (empty), `PHOTORACK_HTTP_PORT=80` and `PHOTORACK_HTTPS_PORT=443` to `.env`
  before taking the new compose file.** Images updated with `docker compose pull` are not affected.
- Behind a reverse proxy Caddy takes the client's address from the proxy's `X-Forwarded-For` (read from the
  right, so a made-up value cannot win) and passes exactly one address on to the app.
- `tls internal` is now `PHOTORACK_TLS=internal` instead of a line to uncomment.
- The compose files use `caddy:2` instead of `caddy:2.9`, so `docker compose pull` brings every Caddy 2.x
  release with its fixes.
- The daily security scan also checks the Caddy image and reports its findings in a GitHub issue labelled
  `security` (opened, commented when the findings change or a rebuild is published, closed when clean).
- Dependabot also proposes updates of the ML service's Python packages and of the compose files' images.

## [1.4.1]

### Changed
- Simpler installation: one compose file and a domain name. `docker-compose.yml` no longer needs the repository,
  a separate Caddyfile or any generated secret, and `.env` is optional (values can be written into the compose
  file). Both compose files and the commented `env.example` are attached to every GitHub release.
  With an `.env` that has only the domain the new files need the images of this release, not 1.4.0.
- `docker-compose.gpu.yml` is now a complete file to use instead of `docker-compose.yml`. Starting with both
  files, as in 1.4.0, still works.
- `deploy/Caddyfile` moved into the compose file (`CADDYFILE`). If you changed yours, repeat the change there.
- With `PHOTORACK_ADMIN_USERNAME` set but no password, the first start creates the administrator with a generated
  password and prints it once in the log.
- Updated Go to 1.27, Debian 13.8 (build stages) and React Router 7.
- Every `PHOTORACK_*` variable in `.env` now reaches the app. `PHOTORACK_FACE_THRESHOLD`,
  `PHOTORACK_FACE_MIN_CLUSTER` and `PHOTORACK_MIN_FREE_BYTES` were documented there but had no effect.

### Added
- `PHOTORACK_DOMAIN` (default for `PHOTORACK_BASE_URL`) and `PHOTORACK_ML_TOKEN_FILE`.

## [1.4.0]

### Added
- Admin > Security: number of wrong passwords before blocking and length of the first block, the list of
  current blocks with "Unblock", blocked addresses and ranges, and `photorack security reset` as the way
  back in.
- Each user can restrict the own account to chosen addresses and ranges (Settings > Security);
  administrators can set it for others, and `photorack user allowed-ips` lifts it from the command line.
- Optional sign-in captcha (off, after two wrong attempts, or always): a proof of work that the browser
  or app solves by itself, without an outside service. Older app versions cannot sign in while it is
  asked for.
- Optional notifications to administrators about sign-ins from new devices or addresses, browser sessions
  used from a new address, repeated wrong passwords, and account or security changes, by e-mail, ntfy,
  Pushover or a webhook to any address.
- Daily security check of the published images: fixable high/critical vulnerabilities in their
  system packages trigger a rebuild of the latest release (same tags plus a dated `X.Y.Z-YYYYMMDD`),
  govulncheck reports Go vulnerabilities, and Dependabot proposes dependency updates weekly. See
  "Security fixes without a new version" in docs/UPGRADING.md.
- Hardware video encoding with an Intel or AMD GPU (VAAPI) for playback transcodes:
  `PHOTORACK_HWACCEL=vaapi`, or `deploy/docker-compose.gpu.yml` with Docker Compose (see "Hardware
  video encoding" in the README). Tested once at start; falls back to the CPU on its own. Admin >
  Server shows which encoder is in use.
- Single version source (`VERSION`), build information (commit, build date) in `/api/v1/meta/info`,
  `photorack version`, and `deploy/check-version.sh` in CI.
- Release pipeline: signed APK, multi-arch images on GHCR (`ghcr.io/fozo/photorack`,
  `ghcr.io/fozo/photorack-ml`) and GitHub Releases with checksums.
- The server image bundles the APK of the same version, so updating the server offers the matching
  app update to phones. The higher `versionCode` of the bundled and the `PHOTORACK_APP_DIR` APK is served.
- New-version detection in the admin's browser (Admin > Updates, setting "Check for updates", default
  on), an update badge on the Admin entry, and release notes with the exact update commands. The CSP
  allows `https://api.github.com` for `connect-src` only.
- Automatic consistent database backup before schema migrations (`<state>/backups`, last 5 kept,
  start refused if it fails), refusal to start on a database from a newer release, and
  `photorack backup --out FILE` for online backups.
- Storage health: mount/persistence detection (container root overlay, tmpfs), free space,
  identity markers for the library and the state directory, storage safe mode that suspends scanning
  and all removals when the library volume is missing or replaced, scanner guard against mass
  removal, refusal to create a new empty database next to an existing library, `/admin/storage`,
  `/meta/health`, the Admin > Storage page and `photorack storage status|adopt|confirm-scan|init-db`.
- Mobile: server version in Settings, warnings for a too old server, a newer API major, and an
  unavailable photo library.
- `docs/UPGRADING.md`.
- Project logo (`docs/brand`): web favicon and apple-touch icon, brand mark in the web UI and on the
  mobile login screen, Android adaptive and themed (monochrome) launcher icons in place of the default
  Flutter icon, iOS app icons; `deploy/make-icons.sh` regenerates all of them. The product name is set
  in DM Sans Bold (SIL OFL 1.1, self-hosted Basic Latin subset; `docs/brand/make-wordmark.py`).

### Changed
- Go 1.26.12 instead of 1.26.0, which has known vulnerabilities in the standard library.
- The server image is based on Alpine instead of Debian: about 300 MB instead of 680 MB. HEIC
  and AVIF can now be edited (rotated, cropped...) and JPEG XL gets thumbnails and edits. The user
  (uid 1000), paths and volumes are unchanged; if you run commands inside the container, the shell
  is `sh` (no `bash`) and packages come from `apk`.
- The automatic folder cover prefers photos directly in the folder; only a folder without its own
  photos takes one from its subfolders (previously the first item by path in the whole tree).
- Page headers: every button, dropdown and switch has the same height; album and person pages
  get a back arrow next to the title, and an album keeps only sorting and Share in view (edit,
  download and delete are under "More").
- Mobile backup album picker: the camera album comes first and is suggested on first setup; "All
  photos" comes last and says that it also holds screenshots and images saved by chat apps.
- "Add to album" is one field that finds an album or creates one with the typed name (Enter adds to
  the only match); albums are listed most recently changed first and the list scrolls on its own.
  The mobile sheet gets a search field with more than six albums.
- Photo viewer: a favorite shows a filled heart; other active toggles (filmstrip, info, slideshow)
  are highlighted instead of turning pink.
- `deploy/docker-compose.yml` uses the published images (`PHOTORACK_VERSION`), with the source build
  kept as a commented alternative.
- Photo viewer: a click on the photo or the dark area around it shows or hides the toolbar instead of
  closing the viewer (Esc and the close button still close it); the toolbar no longer hides by itself
  while browsing, only during a slideshow; while hidden, the top edge and a small button bring it back.
- Folder covers: any photo can become the cover of its folder or of any folder above it, up to the
  top of its space ("Use as folder cover" in the photo viewer, web and mobile); "Use automatic cover"
  in the folder menu undoes it. The choice is shared by everybody who can open the folder and needs
  the edit right.
- Settings are split into tabs (Profile, Display, File types, Security, App and version); the selected
  tab is kept in the address (`/settings?tab=security`).
- Slideshow transitions: fade with a slow zoom (default), fade, or none, chosen next to the interval.
  A running slideshow only shows: favorite, rotate, edit, share, delete and the More menu are hidden,
  their keys (Delete, F) do nothing and the info panel is read-only; zooming in pauses the slideshow.
- Redesigned sign-in page: brand and tagline at the top of the panel, an illustration of prints on
  shelves in the style of the logo below, and the logo above the form on phones.
- `deploy/build-apk.sh` in Docker mode installs the pinned official Flutter SDK (checksum-verified,
  cached in a Docker volume) on an Android SDK image and mounts a keystore that lives outside the
  repository; `deploy/check-version.sh` checks that CI and the script pin the same Flutter version.
- A folder with nothing visible but RAW files shows them even when their types are hidden in the
  settings (also in albums and favorites). Hidden types could and can always be uploaded.

### Fixed
- A portrait photo as album or folder cover showed only its top part instead of being centered.
- `docker build` from source failed when `app-dist/` (the optional bundled Android app) was absent.
- The theme button (login page, top bar, public links, app page) always switches to the opposite of
  what is on screen and shows the matching icon; with a dark OS theme it previously showed a sun and
  every third click did nothing. Theme changes now reach every open view and other tabs.
- After rotating or editing a photo that was zoomed to full resolution, the viewer kept showing the old
  image from the browser cache; original-file URLs now carry the file version.
- Web: the viewer's filmstrip stayed empty when scrolled far from the current photo, did not load the
  rest of a big folder, and its scrollbar cut off the thumbnails. The mouse wheel now scrolls it too.

## [1.3.0]

### Added
- Favorite folders next to favorite photos (web and mobile), shown in the Favorites view.
- Folders can be linked into albums (folder albums): the album follows the folder's content.

## [1.2.0]

### Added
- Vaults: locked and encrypted folders with Argon2id password, recovery key and per-device keys,
  idle auto-lock, plaintext scratch space on tmpfs.
- Full-access accounts (superuser flag that only works with two-factor authentication).
- Places: offline reverse geocoding with the GeoNames dataset, country and city browsing, map.

### Security
- Hardening after a review: stricter login and API rate limits, lockout handling, CSRF checks,
  download-token handling, sandboxed media responses, ImageMagick and ffmpeg argument hardening,
  limits on uploads and SSE streams.

## [1.1.0]

### Changed
- The project was renamed from PhotoFolder to PhotoRack (environment `PF_*` to `PHOTORACK_*` with a
  fallback, `.photofolder` to `.photorack`, database and APK file names, Android application id
  `com.photorack.app`). Existing data is migrated automatically; see README "Upgrading from PhotoFolder".

### Added
- Android app update flow through the server (`/meta/app`, `/download/photorack.apk`).

## [1.0.0]

### Added
- Filesystem-first photo and video library: the directory tree is the source of truth, a scanner
  and watcher keep the index in sync, direct drops into the library appear in the app.
- Web UI (Bulgarian and English): timeline, folders, search, map, memories, albums, trash,
  chunked resumable uploads, photo editing, video transcoding.
- Users, groups, sharing between users, shared space with folder ACLs, public links, two-factor
  authentication and an audit log.
- Optional local face recognition (ML service) with people and clusters.
- Android app with background backup of the camera roll.
- Docker Compose deployment behind Caddy with automatic HTTPS and an isolated internal network.

[Unreleased]: https://github.com/FoZo/PhotoRack/compare/v1.18.1...HEAD
[1.21.0]: https://github.com/FoZo/PhotoRack/releases/tag/v1.21.0
[1.20.4]: https://github.com/FoZo/PhotoRack/releases/tag/v1.20.4
[1.20.3]: https://github.com/FoZo/PhotoRack/releases/tag/v1.20.3
[1.20.2]: https://github.com/FoZo/PhotoRack/releases/tag/v1.20.2
[1.20.1]: https://github.com/FoZo/PhotoRack/releases/tag/v1.20.1
[1.20.0]: https://github.com/FoZo/PhotoRack/releases/tag/v1.20.0
[1.19.0]: https://github.com/FoZo/PhotoRack/releases/tag/v1.19.0
[1.18.1]: https://github.com/FoZo/PhotoRack/releases/tag/v1.18.1
[1.18.0]: https://github.com/FoZo/PhotoRack/releases/tag/v1.18.0
[1.17.1]: https://github.com/FoZo/PhotoRack/releases/tag/v1.17.1
[1.17.0]: https://github.com/FoZo/PhotoRack/releases/tag/v1.17.0
[1.16.1]: https://github.com/FoZo/PhotoRack/releases/tag/v1.16.1
[1.16.0]: https://github.com/FoZo/PhotoRack/releases/tag/v1.16.0
[1.15.0]: https://github.com/FoZo/PhotoRack/releases/tag/v1.15.0
[1.14.2]: https://github.com/FoZo/PhotoRack/releases/tag/v1.14.2
[1.14.1]: https://github.com/FoZo/PhotoRack/releases/tag/v1.14.1
[1.14.0]: https://github.com/FoZo/PhotoRack/releases/tag/v1.14.0
[1.13.0]: https://github.com/FoZo/PhotoRack/releases/tag/v1.13.0
[1.12.2]: https://github.com/FoZo/PhotoRack/releases/tag/v1.12.2
[1.12.1]: https://github.com/FoZo/PhotoRack/releases/tag/v1.12.1
[1.12.0]: https://github.com/FoZo/PhotoRack/releases/tag/v1.12.0
[1.11.0]: https://github.com/FoZo/PhotoRack/releases/tag/v1.11.0
[1.10.0]: https://github.com/FoZo/PhotoRack/releases/tag/v1.10.0
[1.9.0]: https://github.com/FoZo/PhotoRack/releases/tag/v1.9.0
[1.8.2]: https://github.com/FoZo/PhotoRack/releases/tag/v1.8.2
[1.8.1]: https://github.com/FoZo/PhotoRack/releases/tag/v1.8.1
[1.8.0]: https://github.com/FoZo/PhotoRack/releases/tag/v1.8.0
[1.7.2]: https://github.com/FoZo/PhotoRack/releases/tag/v1.7.2
[1.7.1]: https://github.com/FoZo/PhotoRack/releases/tag/v1.7.1
[1.7.0]: https://github.com/FoZo/PhotoRack/releases/tag/v1.7.0
[1.6.1]: https://github.com/FoZo/PhotoRack/releases/tag/v1.6.1
[1.6.0]: https://github.com/FoZo/PhotoRack/releases/tag/v1.6.0
[1.5.1]: https://github.com/FoZo/PhotoRack/releases/tag/v1.5.1
[1.5.0]: https://github.com/FoZo/PhotoRack/releases/tag/v1.5.0
[1.4.2]: https://github.com/FoZo/PhotoRack/releases/tag/v1.4.2
[1.4.1]: https://github.com/FoZo/PhotoRack/releases/tag/v1.4.1
[1.4.0]: https://github.com/FoZo/PhotoRack/releases/tag/v1.4.0
