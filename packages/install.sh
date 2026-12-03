#!/bin/sh
set -eu

dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
os_release=${1:-/etc/os-release}
repo_dir=${2:-/etc/yum.repos.d}
# Source the base image's own os-release, not the runner's distro or a build arg.
. "$os_release"
if [ "${ID:-}" != fedora ] || ! printf '%s\n' "${VERSION_ID:-}" | grep -Eq '^[1-9][0-9]{1,2}$'; then
  echo "Expected a numeric Fedora VERSION_ID in $os_release" >&2
  exit 1
fi
manifest="$dir/$VERSION_ID.txt"
if [ ! -s "$manifest" ]; then
  echo "No package manifest for Fedora $VERSION_ID: $manifest" >&2
  exit 1
fi
set --
while IFS= read -r line || [ -n "$line" ]; do
  case "$line" in
    ''|'#'*) ;;
    '@repo '*)
      repo=${line#@repo }
      if ! printf '%s\n' "$repo" | grep -Eq '^[a-z0-9][a-z0-9_-]*$' || [ ! -f "$dir/repos/$repo.repo" ]; then
        echo "Unknown repo directive in $manifest: $line" >&2
        exit 1
      fi
      install -D -m 0644 "$dir/repos/$repo.repo" "$repo_dir/$repo.repo"
      ;;
    *)
      if ! printf '%s\n' "$line" | grep -Eq '^[A-Za-z0-9][A-Za-z0-9._+:-]*$'; then
        echo "Invalid package name in $manifest: $line" >&2
        exit 1
      fi
      set -- "$@" "$line"
      ;;
  esac
done < "$manifest"
if [ "$#" -eq 0 ]; then
  echo "No RPMs in $manifest" >&2
  exit 1
fi
exec rpm-ostree install "$@"
