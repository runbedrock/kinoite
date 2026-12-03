#!/usr/bin/env bash
# Read the exact version and pinned digest used by the build.
set -euo pipefail

ref=${1:-}
dockerfile=${2:-Dockerfile}
base=$(awk '$1 == "FROM" { print $2 }' "$dockerfile")
if [[ ! $base =~ ^quay\.io/fedora-ostree-desktops/kinoite:([0-9]+)@(sha256:[a-f0-9]{64})$ ]]; then
  echo "Expected exactly one digest-pinned Fedora Kinoite FROM in $dockerfile" >&2
  exit 1
fi
version=${BASH_REMATCH[1]}
digest=${BASH_REMATCH[2]}
case "$ref" in
  fedora/43|fedora/44|fedora/45)
    if [[ ${ref#fedora/} != "$version" ]]; then
      echo "$ref must build Fedora ${ref#fedora/}, not $version" >&2
      exit 1
    fi
    ;;
  fedora/*)
    echo "Unsupported Fedora release branch: $ref" >&2
    exit 1
    ;;
esac
{
  printf 'version=%s\n' "$version"
  printf 'base=%s\n' "$base"
  printf 'base-short=%.12s\n' "${digest#sha256:}"
} >> "${GITHUB_OUTPUT:-/dev/stdout}"
