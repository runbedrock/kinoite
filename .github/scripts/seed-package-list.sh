#!/usr/bin/env bash
# Seed an unseen major from the nearest predecessor's reviewed package manifest.
set -euo pipefail
version=${1:-}
[[ $version =~ ^[1-9][0-9]{1,2}$ ]] || { echo 'Expected a Fedora major version' >&2; exit 1; }
path="packages/$version.txt"
if [[ -f $path ]]; then
  [[ -s $path ]] || { echo "Empty package manifest: $path" >&2; exit 1; }
  exit 0
fi
# For a predecessor that already has a maintenance branch, prefer that branch's
# package list to its copy on main. Never replace an explicitly maintained list.
for ((previous=version-1; previous>=version-3 && previous>0; previous--)); do
  source="packages/$previous.txt"
  ref="refs/heads/fedora/$previous"
  remote=
  if git remote get-url origin >/dev/null 2>&1; then
    remote=$(git ls-remote --heads origin "$ref")
  fi
  if [[ -n $remote ]]; then
    git fetch --no-tags --depth=1 origin "$ref"
    if git cat-file -e "FETCH_HEAD:$source" 2>/dev/null; then
      tmp=$(mktemp)
      trap 'rm -f "$tmp"' EXIT
      git show "FETCH_HEAD:$source" > "$tmp"
      [[ -s $tmp ]] || { echo "Empty package manifest: $ref:$source" >&2; exit 1; }
      install -m 0644 "$tmp" "$path"
      echo "Seeded $path from $ref:$source"
      exit 0
    fi
  fi
  if [[ -s $source ]]; then
    cp -- "$source" "$path"
    echo "Seeded $path from $source"
    exit 0
  fi
done
echo "No predecessor package list for Fedora $version; add $path before building" >&2
exit 1
