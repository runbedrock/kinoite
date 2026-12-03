#!/usr/bin/env bash
set -euo pipefail
unset GITHUB_OUTPUT
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
digest=$(printf '%064d' 1)
for version in 43 44 45; do
  printf 'FROM quay.io/fedora-ostree-desktops/kinoite:%s@sha256:%s\n' "$version" "$digest" > "$dir/Dockerfile"
  actual=$(bash .github/scripts/image-metadata.sh "fedora/$version" "$dir/Dockerfile")
  grep -Fxq "version=$version" <<< "$actual"
  grep -Fxq "base=quay.io/fedora-ostree-desktops/kinoite:$version@sha256:$digest" <<< "$actual"
  grep -Fxq 'base-short=000000000000' <<< "$actual"
done
! bash .github/scripts/image-metadata.sh fedora/44 "$dir/Dockerfile" 2>/dev/null || exit 1
! bash .github/scripts/image-metadata.sh fedora/46 "$dir/Dockerfile" 2>/dev/null || exit 1
printf 'FROM quay.io/fedora-ostree-desktops/kinoite:44\n' > "$dir/Dockerfile"
! bash .github/scripts/image-metadata.sh fedora/44 "$dir/Dockerfile" 2>/dev/null || exit 1
cat >"$dir/releases.json" <<'JSON'
[
  {"subvariant":"Kinoite","arch":"x86_64","version":"47 Beta"},
  {"subvariant":"Workstation","arch":"x86_64","version":"48"},
  {"subvariant":"Kinoite","arch":"aarch64","version":"47"},
  {"subvariant":"Kinoite","arch":"x86_64","version":"45"},
  {"subvariant":"Kinoite","arch":"x86_64","version":"46"},
  {"subvariant":"Kinoite","arch":"x86_64","version":"46"},
  {"subvariant":"Kinoite","arch":"x86_64","version":"Rawhide"}
]
JSON
[[ $(bash .github/scripts/fedora-window.sh "$dir/releases.json") == '[44,45,46]' ]]
printf '[]\n' >"$dir/releases.json"
! bash .github/scripts/fedora-window.sh "$dir/releases.json" 2>/dev/null || exit 1
