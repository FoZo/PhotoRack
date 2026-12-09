#!/usr/bin/env bash
# Builds the PhotoRack Android release APK and publishes it for the server:
#
#   deploy/build-apk.sh [TARGET_APP_DIR]
#
# TARGET_APP_DIR defaults to ./app-dist and should be the server's PHOTORACK_APP_DIR
# (default $PHOTORACK_STATE_DIR/app). The script writes
#   photorack.apk        the release APK
#   photorack.apk.json   {"version":"1.1.0","versionCode":2} from mobile/pubspec.yaml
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
# Keep key.properties and *.jks out of version control (add them to your .gitignore). Back the keystore up: losing it means users
# must uninstall the app before they can install an update.
set -euo pipefail

FLUTTER_IMAGE="${FLUTTER_IMAGE:-ghcr.io/cirruslabs/flutter:3.50.2}"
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
    echo "Building in $FLUTTER_IMAGE (version $VERSION+$CODE)"
    # The image runs as root; chown the outputs back afterwards. key.properties must reference a
    # keystore inside mobile/ when building in Docker (the host path is not mounted).
    docker run --rm -v "$MOBILE:/app" -w /app "$FLUTTER_IMAGE" bash -c \
      'flutter pub get && flutter build apk --release; rc=$?; chown -R '"$(id -u):$(id -g)"' /app/build /app/.dart_tool /app/android/.gradle 2>/dev/null; exit $rc'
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
