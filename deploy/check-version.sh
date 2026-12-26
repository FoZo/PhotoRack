#!/usr/bin/env bash
# Checks the version files. Used by CI and before a release: deploy/check-version.sh [vX.Y.Z]
#
# VERSION is the version of the release. mobile/pubspec.yaml ("X.Y.Z+build") holds the release in
# which the app last changed, so phones are offered an update only when there is something new:
#   - it is never newer than VERSION
#   - when the app changed since the previous release, it must equal VERSION with a higher build
#     number (phones compare only the build number)
# The pinned Flutter SDK version must agree between the workflows and deploy/build-apk.sh.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
V="$(tr -d '[:space:]' < "$ROOT/VERSION")"
if ! [[ "$V" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "VERSION must look like 1.2.3 (got '$V')" >&2; exit 1
fi
line="$(grep -E '^version:' "$ROOT/mobile/pubspec.yaml" | head -1 | sed -E 's/^version:[[:space:]]*//')"
if ! [[ "$line" =~ ^[0-9]+\.[0-9]+\.[0-9]+\+[0-9]+$ ]]; then
  echo "mobile/pubspec.yaml version must look like $V+<build number> (got '$line')" >&2; exit 1
fi
P="${line%%+*}"
CODE="${line##*+}"
if [[ "$(printf '%s\n%s\n' "$P" "$V" | sort -V | tail -1)" != "$V" ]]; then
  echo "mobile/pubspec.yaml has $P, which is newer than VERSION=$V" >&2; exit 1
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

# Compare the app with the previous release. Tests and the readme are not part of the app; another
# Flutter version is a change of the app.
git_() { git -C "$ROOT" "$@"; }
app_check() {
  if ! git_ rev-parse --git-dir >/dev/null 2>&1 || [[ "$(git_ rev-parse --is-shallow-repository)" == true ]]; then
    if [[ "$TAG" =~ ^v[0-9] ]]; then
      echo "the full git history is needed to compare the app with the previous release" >&2; return 1
    fi
    echo "app not compared with the previous release (no git history)"; return 0
  fi
  # VERSION is already released and work goes on: the next release decides about the app's number.
  if git_ merge-base --is-ancestor "v$V^{commit}" HEAD 2>/dev/null \
     && [[ "$(git_ rev-parse "v$V^{commit}")" != "$(git_ rev-parse HEAD)" ]]; then
    return 0
  fi
  local base old old_fv changed
  base="$(git_ describe --tags --abbrev=0 --match 'v[0-9]*' --exclude "v$V" HEAD 2>/dev/null)" || {
    echo "app not compared with the previous release (no earlier release tag)"; return 0
  }
  old="$(git_ show "$base:mobile/pubspec.yaml" | sed -nE 's/^version:[[:space:]]*//p' | head -1)"
  old_fv="$(git_ show "$base:deploy/build-apk.sh" | sed -nE 's/^FLUTTER_VERSION="\$\{FLUTTER_VERSION:-([^}]+)\}"/\1/p')"
  changed="$(git_ diff --name-only "$base" -- mobile \
    ':!mobile/test' ':!mobile/test_live' ':!mobile/README.md' ':!mobile/pubspec.yaml')"
  if ! diff -q <(git_ show "$base:mobile/pubspec.yaml" | grep -v '^version:') \
               <(grep -v '^version:' "$ROOT/mobile/pubspec.yaml") >/dev/null; then
    changed+=$'\nmobile/pubspec.yaml'
  fi
  [[ "$old_fv" == "$FV" ]] || changed+=$'\n'"Flutter $old_fv -> $FV"
  changed="$(sed '/^$/d' <<<"$changed")"
  if [[ -n "$changed" ]]; then
    if [[ "$P" != "$V" ]] || (( CODE <= ${old##*+} )); then
      echo "the app changed since $base: set mobile/pubspec.yaml to $V+$(( ${old##*+} + 1 )) (it is $line). Changed:" >&2
      head -10 <<<"$changed" | sed 's/^/  /' >&2
      return 1
    fi
  elif [[ "$line" != "$old" ]]; then
    echo "the app did not change since $base: keep mobile/pubspec.yaml at $old (it is $line)," >&2
    echo "otherwise phones are offered an update with nothing new in it" >&2
    return 1
  fi
}
app_check
echo "version OK: $V (app $line, Flutter $FV)"
