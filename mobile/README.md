# PhotoRack mobile (Flutter)

Android (priority) and iOS client for the PhotoRack server. It talks only to the HTTP API described in
`../docs/API.md` (Bearer token auth, `client: "mobile"`).

Features: login with TOTP and forced 2FA enrollment, timeline (lazy months, pinch columns 3/4/5/7, fast
scroller, memories), folders (browse, create/rename/move/copy/delete, share with users, public links, ZIP download),
multi-select actions, viewer with video playback, server-side editor (rotate/flip/crop/adjust, video trim/mute),
upload from device (chunked, resumable), device backup (foreground and periodic background), favorites, search,
memories, shared with me, trash, settings (visibility filter, sessions, password, 2FA, language bg/en, theme, cache).

## Requirements

- Flutter stable (developed with 3.50 / Dart 3.14), Android SDK (API 24+ device, compileSdk from Flutter), JDK 17.
- iOS builds need macOS with Xcode and CocoaPods (deployment target 15.0).

## Build

```sh
cd mobile
flutter pub get
flutter gen-l10n          # generated automatically by `flutter pub get` / build, listed for clarity
flutter analyze
flutter test

# Android
flutter build apk --release          # build/app/outputs/flutter-apk/app-release.apk
flutter build appbundle --release    # build/app/outputs/bundle/release/app-release.aab

# iOS (on macOS)
flutter build ipa --release          # or open ios/Runner.xcworkspace in Xcode and archive
```

Signing: the Android release build currently uses the debug key (`android/app/build.gradle.kts`). Create a keystore
and a `signingConfigs.release` block before publishing. For iOS set your team and bundle id in Xcode
(`com.photorack.app` by default).

Run on a device: `flutter run`.

## Server address and HTTP

Enter the server URL on first start (validated through `/api/v1/meta/info`). `https://` is strongly recommended.
Plain `http://` is allowed (Android cleartext enabled, iOS ATS exceptions) so you can use a LAN server, but the app
shows a prominent warning because passwords and photos are then unencrypted.

## Backup

Backup tab: pick device albums, then enable. For every asset the app computes the SHA-1 of the original file
(cached in a local SQLite database keyed by asset id and modification time, so unchanged assets are never
re-hashed), asks `/backup/check` which hashes the server already has, and uploads the rest with `dedupe: true` as
original bytes (HEIC/RAW/video are not recompressed) using resumable 8 MiB chunks into
`/personal/<backupFolder>/<deviceName>/<YYYY>/<MM>/`. The file modification time on the server is set to the
asset's creation time. Interrupted uploads resume from the server-reported offset.

- Foreground: runs when the app opens or resumes (if enabled and the Wi-Fi/charging constraints hold), or with
  "Back up now". A progress notification is shown.
- Background: WorkManager periodic task (about hourly, Android minimum 15 minutes) with constraints: unmetered
  network when "Wi-Fi only" is on, charging when "Only while charging" is on, battery not low. Settings changes
  reschedule the task.

### Limits

- Android: the OS decides when periodic work runs (Doze, battery optimizations, vendor task killers). Exclude the app
  from aggressive battery optimization for reliable background backup. Large initial backups are best done in the
  foreground while charging. Android 13+ asks for the notification permission; Android 14+ may grant only partial
  photo access ("selected photos") which limits what can be backed up.
- iOS: there is no true periodic background execution. The app registers a BGAppRefresh task
  (`com.photorack.backup.periodic`) and a BGProcessing task (`com.photorack.backup.processing`); iOS runs them
  opportunistically (typically while charging, on Wi-Fi, at night, and only for apps the user opens regularly) and
  stops them after about 30 seconds (refresh) or a few minutes (processing). Do not expect continuous uploads when
  the app is closed; open the app and keep it in the foreground for large backups. Originals stored only in iCloud
  are downloaded first, which needs network and time. "Limited" photo access only exposes the selected items.

## Layout

- `lib/api` - models, API client, chunked uploader
- `lib/backup` - backup logic (pure), SQLite state, engine, notifications, WorkManager entry point
- `lib/core` - providers (auth, theme, language), secure storage, preferences
- `lib/features` - screens (auth, timeline, folders, viewer, editor, backup, library, settings, upload)
- `lib/l10n` - ARB files (Bulgarian is the template and default, English included)
- `test` - unit tests (JSON models, chunking and resume against a fake server, backup diff, crop math, layout)
