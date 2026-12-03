#!/usr/bin/env bash
# Run only on a fresh fedora/44 or fedora/45 branch. Does not commit or push.
set -euo pipefail
version=${1:-}
case "$version" in
  43) digest=fedb64ab692c2234f094c077cd9f03a62df834df2158f3b95196725ffb53412f ;;
  44) digest=874c1d66eea6f3a714ebeaedf4b212e5e27e68bd856e30a5f6cb1e24497a057e ;;
  45) digest=6a7b13560a644b8dac319efb8549d7a906c1f6181d55c7287cea1e0c6cbdf95e ;;
  *) echo 'Usage: init-fedora-line.sh {43|44|45}' >&2; exit 1 ;;
esac
if [[ $(git branch --show-current) != "fedora/$version" ]]; then
  echo "Switch to a new fedora/$version branch first" >&2
  exit 1
fi
cd "$(git rev-parse --show-toplevel)"
if [[ -n $(git status --porcelain) ]]; then
  echo 'Start from a clean worktree' >&2
  exit 1
fi
if ! grep -Eq '^FROM quay\.io/fedora-ostree-desktops/kinoite:43@sha256:7675a82f2294e304d29ca553321f4eb02183fd4cbe6ad63a46179a8c4f6dd440$' Dockerfile; then
  echo 'Expected the original Fedora 43 base; refusing to reinitialize an existing release line' >&2
  exit 1
fi
# The Ubuntu and Fedora contributor environments both provide GNU sed.
sed -i -E "s|^(FROM quay.io/fedora-ostree-desktops/kinoite):43@sha256:[a-f0-9]{64}$|\1:$version@sha256:$digest|" Dockerfile
git grep -lz 'kinoite-workstation[/\:]43' -- README.md README.de.md docs .task |
  xargs -0r sed -i -E "s|(kinoite-workstation[/:])43\b|\1$version|g"
GITHUB_OUTPUT=/dev/stdout bash .github/scripts/image-metadata.sh "fedora/$version"
