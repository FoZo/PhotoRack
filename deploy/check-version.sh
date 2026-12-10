#!/usr/bin/env bash
# Fails when the version files disagree: VERSION (single source of truth) must equal the
# version part of mobile/pubspec.yaml ("X.Y.Z+build"), and the pinned Flutter SDK version must
# agree between the workflows and deploy/build-apk.sh. Used by CI.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
V="$(tr -d '[:space:]' < "$ROOT/VERSION")"
if ! [[ "$V" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "VERSION must look like 1.2.3 (got '$V')" >&2; exit 1
fi
line="$(grep -E '^version:' "$ROOT/mobile/pubspec.yaml" | head -1 | sed -E 's/^version:[[:space:]]*//')"
P="${line%%+*}"
if [[ "$P" != "$V" ]]; then
  echo "version mismatch: VERSION=$V but mobile/pubspec.yaml has $P" >&2; exit 1
fi
if ! [[ "$line" =~ ^[0-9]+\.[0-9]+\.[0-9]+\+[0-9]+$ ]]; then
  echo "mobile/pubspec.yaml version must look like $V+<build number> (got '$line')" >&2; exit 1
fi
# The Flutter SDK version must be the same in CI, the release build and deploy/build-apk.sh.
FV="$(sed -nE 's/^FLUTTER_VERSION="\$\{FLUTTER_VERSION:-([^}]+)\}"/\1/p' "$ROOT/deploy/build-apk.sh")"
[[ -n "$FV" ]] || { echo "FLUTTER_VERSION default not found in deploy/build-apk.sh" >&2; exit 1; }
for wf in "$ROOT"/.github/workflows/*.yml; do
  while read -r fv; do
    if [[ "$fv" != "$FV" ]]; then
      echo "Flutter version mismatch: $(basename "$wf") uses $fv, deploy/build-apk.sh uses $FV" >&2; exit 1
    fi
  done < <(sed -nE 's/^[[:space:]]*flutter-version:[[:space:]]*([^[:space:]]+).*/\1/p' "$wf")
done
# A release tag (when given as $1 or GITHUB_REF_NAME) must match too.
TAG="${1:-${GITHUB_REF_NAME:-}}"
if [[ "$TAG" =~ ^v[0-9] && "${TAG#v}" != "$V" ]]; then
  echo "tag $TAG does not match VERSION $V" >&2; exit 1
fi
echo "version OK: $V (pubspec $line, Flutter $FV)"
