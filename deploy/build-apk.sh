#!/usr/bin/env bash
# Builds the PhotoRack Android release APK and publishes it for the server:
#
#   deploy/build-apk.sh [TARGET_APP_DIR]
#
# TARGET_APP_DIR defaults to ./app-dist and should be the server's PHOTORACK_APP_DIR
# (default $PHOTORACK_STATE_DIR/app). The script writes
#   photorack.apk        the release APK
#   photorack.apk.json   {"version":"1.1.0","versionCode":2} from mobile/pubspec.yaml
# For a source build of the image, leave them in ./app-dist: `docker build` bundles
# app-dist/photorack.apk(.json) into the image (/usr/share/photorack/app).
# The server serves both at /download/photorack.apk and /api/v1/meta/app, and the
# mobile app offers the update when versionCode is higher than the installed one.
#
# Build mode:
#   BUILD_MODE=auto (default)  local Flutter + Android SDK when `flutter` and an SDK are found,
#                              otherwise the Docker image below
#   BUILD_MODE=local | docker
# Signing: if mobile/android/key.properties exists the APK is signed with that keystore,
# otherwise it is debug-signed (installable for testing; Android will refuse to update an
# app that was signed with a different key, so use one keystore consistently).
#
# Create the keystore OUTSIDE the repository, once:
#   keytool -genkeypair -v -keystore ~/photorack-release.jks -alias photorack \
#           -keyalg RSA -keysize 4096 -validity 10000
#   cat > mobile/android/key.properties <<EOP
#   storeFile=/home/you/photorack-release.jks
#   storePassword=...
#   keyAlias=photorack
#   keyPassword=...
#   EOP
# Docker mode mounts that keystore directory read-only, so a path outside the repository works.
# Keep key.properties and *.jks out of version control (add them to your .gitignore). Back the keystore up: losing it means users
# must uninstall the app before they can install an update.
set -euo pipefail

# Docker mode: the official Flutter SDK (FLUTTER_VERSION, checksum-verified, cached in a Docker
# volume) on top of ANDROID_IMAGE; Gradle and the Android SDK (with the NDK and platforms the
# build adds) are cached in volumes too. Set FLUTTER_IMAGE to use a ready image with Flutter instead.
# Keep FLUTTER_VERSION in step with .github/workflows/*.yml.
FLUTTER_VERSION="${FLUTTER_VERSION:-3.50.2}"
ANDROID_IMAGE="${ANDROID_IMAGE:-ghcr.io/cirruslabs/android-sdk:36}"
FLUTTER_IMAGE="${FLUTTER_IMAGE:-}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MOBILE="$ROOT/mobile"
TARGET="${1:-$ROOT/app-dist}"
MODE="${BUILD_MODE:-auto}"

version_line="$(grep -E '^version:' "$MOBILE/pubspec.yaml" | head -1 | sed -E 's/^version:[[:space:]]*//')"
VERSION="${version_line%%+*}"
CODE="${version_line##*+}"
if [[ -z "$VERSION" || "$CODE" == "$version_line" || ! "$CODE" =~ ^[0-9]+$ ]]; then
  echo "pubspec.yaml version must look like 1.2.3+4 (got '$version_line')" >&2
  exit 1
fi

sdk_present() {
  [[ -n "${ANDROID_HOME:-}" && -d "${ANDROID_HOME}/platforms" ]] || \
  [[ -n "${ANDROID_SDK_ROOT:-}" && -d "${ANDROID_SDK_ROOT}/platforms" ]] || \
  [[ -d "$HOME/Android/Sdk/platforms" ]]
}

if [[ "$MODE" == "auto" ]]; then
  if command -v flutter >/dev/null 2>&1 && sdk_present; then MODE=local; else MODE=docker; fi
fi

APK=""
case "$MODE" in
  local)
    echo "Building locally with $(command -v flutter) (version $VERSION+$CODE)"
    (cd "$MOBILE" && flutter pub get && flutter build apk --release)
    APK="$MOBILE/build/app/outputs/flutter-apk/app-release.apk"
    ;;
  docker)
    command -v docker >/dev/null 2>&1 || { echo "docker not found and no local Flutter + Android SDK" >&2; exit 1; }
    # The image runs as root; chown the outputs back afterwards. A keystore outside mobile/ that
    # key.properties names by absolute path is mounted read-only at the same path.
    KEYMOUNT=()
    store="$(sed -nE 's/^storeFile=[[:space:]]*//p' "$MOBILE/android/key.properties" 2>/dev/null | head -1)"
    if [[ "$store" == /* && -f "$store" && "$store" != "$MOBILE"/* ]]; then
      KEYMOUNT=(-v "$(dirname "$store"):$(dirname "$store"):ro")
    fi
    BUILD='flutter pub get && flutter build apk --release; rc=$?; chown -R '"$(id -u):$(id -g)"' /app/build /app/.dart_tool /app/android/.gradle 2>/dev/null; exit $rc'
    if [[ -n "$FLUTTER_IMAGE" ]]; then
      echo "Building in $FLUTTER_IMAGE (version $VERSION+$CODE)"
      docker run --rm -v "$MOBILE:/app" -w /app "${KEYMOUNT[@]}" "$FLUTTER_IMAGE" bash -c "$BUILD"
    else
      echo "Building with Flutter $FLUTTER_VERSION in $ANDROID_IMAGE (version $VERSION+$CODE)"
      docker run --rm -v "$MOBILE:/app" -w /app "${KEYMOUNT[@]}" \
        -v "photorack-flutter-$FLUTTER_VERSION:/opt/flutter-sdk" \
        -v photorack-gradle-cache:/root/.gradle \
        -v "photorack-android-sdk-${ANDROID_IMAGE##*:}:/opt/android-sdk-linux" \
        -e FLUTTER_VERSION="$FLUTTER_VERSION" -e FLUTTER_SUPPRESS_ANALYTICS=true \
        "$ANDROID_IMAGE" bash -c '
          set -euo pipefail
          if [[ ! -x /opt/flutter-sdk/flutter/bin/flutter ]]; then
            command -v xz >/dev/null && command -v git >/dev/null || \
              { apt-get update -qq && apt-get install -y -qq xz-utils git curl unzip >/dev/null; }
            meta="$(curl -fsSL https://storage.googleapis.com/flutter_infra_release/releases/releases_linux.json)"
            read -r archive sum < <(printf "%s" "$meta" | grep -A8 "\"version\": \"$FLUTTER_VERSION\"" | \
              grep -E "\"(archive|sha256)\"" | sed -E "s/.*: \"([^\"]+)\".*/\1/" | head -2 | paste -sd" ")
            [[ "$archive" == stable/* ]] || { echo "Flutter $FLUTTER_VERSION not found in the release index" >&2; exit 1; }
            echo "Downloading Flutter $FLUTTER_VERSION"
            curl -fsSL -o /tmp/flutter.tar.xz "https://storage.googleapis.com/flutter_infra_release/releases/$archive"
            echo "$sum  /tmp/flutter.tar.xz" | sha256sum -c -
            tar -xf /tmp/flutter.tar.xz -C /opt/flutter-sdk && rm /tmp/flutter.tar.xz
          fi
          git config --global --add safe.directory "*"
          export PATH="/opt/flutter-sdk/flutter/bin:$PATH"
          flutter --disable-analytics >/dev/null 2>&1 || true
          '"$BUILD"
    fi
    APK="$MOBILE/build/app/outputs/flutter-apk/app-release.apk"
    ;;
  *)
    echo "unknown BUILD_MODE '$MODE'" >&2; exit 1 ;;
esac

[[ -f "$APK" ]] || { echo "APK not found at $APK" >&2; exit 1; }
mkdir -p "$TARGET"
cp "$APK" "$TARGET/photorack.apk"
printf '{"version":"%s","versionCode":%s}\n' "$VERSION" "$CODE" > "$TARGET/photorack.apk.json"
if [[ -f "$MOBILE/android/key.properties" ]]; then SIGN="release keystore"; else SIGN="debug key (no mobile/android/key.properties)"; fi
echo "Wrote $TARGET/photorack.apk ($(du -h "$TARGET/photorack.apk" | cut -f1), signed with $SIGN)"
echo "Wrote $TARGET/photorack.apk.json: $(cat "$TARGET/photorack.apk.json")"
