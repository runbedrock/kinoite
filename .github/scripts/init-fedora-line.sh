#!/usr/bin/env bash
# Prepare a release checkout, with a verified Quay manifest pin. Does not commit or push.
set -euo pipefail
version=${1:-}
mode=${2:-init}
if [[ ! $version =~ ^[1-9][0-9]{1,2}$ || ! $mode =~ ^(init|refresh)$ ]]; then
  echo 'Usage: init-fedora-line.sh VERSION [init|refresh]' >&2
  exit 1
fi
cd "$(git rev-parse --show-toplevel)"
if [[ -n $(git status --porcelain) ]]; then
  echo 'Start from a clean worktree' >&2
  exit 1
fi
old=$(GITHUB_OUTPUT=/dev/stdout bash .github/scripts/image-metadata.sh "" | sed -n 's/^version=//p')
if [[ $mode == refresh && $old != "$version" ]]; then
  echo "Refusing to refresh Fedora $version: Dockerfile pins Fedora $old" >&2
  exit 1
fi
headers=$(curl -fsSI --retry 2 --max-time 25 \
  -H 'Accept: application/vnd.oci.image.index.v1+json, application/vnd.docker.distribution.manifest.list.v2+json' \
  "https://quay.io/v2/fedora-ostree-desktops/kinoite/manifests/$version")
digest=$(awk 'tolower($1) == "docker-content-digest:" { sub(/\r$/, "", $2); print $2 }' <<< "$headers")
if [[ ! $digest =~ ^sha256:[a-f0-9]{64}$ ]]; then
  echo "No valid Quay manifest digest for Fedora $version" >&2
  exit 1
fi
sed -i -E "s|^(FROM quay\\.io/fedora-ostree-desktops/kinoite):[0-9]+@sha256:[a-f0-9]{64}$|\1:$version@$digest|" Dockerfile
if [[ $mode == init && $old != "$version" ]]; then
  git grep -l -z -E "kinoite-workstation[/:]$old([^0-9]|$)" -- README.md README.de.md docs .task |
    xargs -0r sed -i -E "s|(kinoite-workstation[/:])$old\b|\1$version|g"
fi
if [[ $mode == init ]]; then
  bash .github/scripts/seed-package-list.sh "$version"
elif [[ ! -s packages/$version.txt ]]; then
  echo "Missing packages/$version.txt on Fedora release branch" >&2
  exit 1
fi
GITHUB_OUTPUT=/dev/stdout bash .github/scripts/image-metadata.sh "fedora/$version"
