#!/usr/bin/env bash
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cp -R packages "$tmp"
mkdir "$tmp/bin"
cat > "$tmp/bin/rpm-ostree" <<'STUB'
#!/bin/sh
printf '%s\n' "$@"
STUB
chmod +x "$tmp/bin/rpm-ostree"
export PATH="$tmp/bin:$PATH"

for version in 43 44 45; do
  printf 'ID=fedora\nVERSION_ID="%s"\n' "$version" > "$tmp/os-release"
  sh "$tmp/packages/install.sh" "$tmp/os-release" "$tmp/repos-$version" > "$tmp/arguments"
  {
    printf 'install\n'
    grep -Ev '^($|#|@repo )' "packages/$version.txt"
  } | diff -u - "$tmp/arguments"
  if [[ $version == 43 ]]; then
    [[ ! -e "$tmp/repos-43/rpmfusion-free-updates.repo" ]]
  else
    cmp packages/repos/rpmfusion-free-updates.repo "$tmp/repos-$version/rpmfusion-free-updates.repo"
  fi
done
printf 'ID=fedora\nVERSION_ID=46\n' > "$tmp/os-release"
! sh "$tmp/packages/install.sh" "$tmp/os-release" "$tmp/repos-46" 2>/dev/null || exit 1
script="$(pwd)/.github/scripts/seed-package-list.sh"
(
  cd "$tmp"
  git init -q
  bash "$script" 46
  cmp packages/45.txt packages/46.txt
  printf 'restic\n' > packages/46.txt
  bash "$script" 46
  [[ $(cat packages/46.txt) == restic ]]
  git add packages/45.txt
  git -c user.name='CI' -c user.email='ci@example.invalid' commit -qm 'Original manifest'
  printf 'restic\n' > packages/45.txt
  git -c user.name='CI' -c user.email='ci@example.invalid' commit -qam 'Reviewed manifest'
  git branch fedora/45
  git clone -q --bare . upstream.git
  git remote add origin "file://$tmp/upstream.git"
  git checkout -q --detach HEAD~1
  rm packages/46.txt
  bash "$script" 46
  [[ $(cat packages/46.txt) == restic ]]
  sh "$tmp/packages/install.sh" "$tmp/os-release" "$tmp/repos-46" > "$tmp/arguments"
  printf 'install\nrestic\n' | diff -u - "$tmp/arguments"
)
