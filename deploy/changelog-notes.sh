#!/usr/bin/env bash
# Prints the CHANGELOG.md section of one version (without its heading): deploy/changelog-notes.sh 1.3.0
# Exits non-zero when the version has no non-empty section, so a release cannot ship without notes.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
V="${1:?usage: changelog-notes.sh X.Y.Z}"
V="${V#v}"
out="$(awk -v v="$V" '
  /^## \[/ { if (on) exit; if (index($0, "## [" v "]") == 1) { on = 1; next } }
  on && /^\[[^]]+\]: / { next }
  on { print }
' "$ROOT/CHANGELOG.md")"
if [[ -z "$(printf '%s' "$out" | tr -d '[:space:]')" ]]; then
  echo "CHANGELOG.md has no section for version $V" >&2
  exit 1
fi
printf '%s\n' "$out"
