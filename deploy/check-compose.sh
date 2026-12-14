#!/bin/sh
# docker-compose.gpu.yml must be docker-compose.yml plus lines ending in "# gpu", so that a change to
# one file cannot be forgotten in the other.
set -eu
cd "$(dirname "$0")"
if sed '/# gpu$/d' docker-compose.gpu.yml | diff -u docker-compose.yml -; then
  echo "compose files agree"
else
  echo "docker-compose.yml and docker-compose.gpu.yml differ outside the '# gpu' lines" >&2
  exit 1
fi
