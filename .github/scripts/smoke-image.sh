#!/usr/bin/env bash
set -euo pipefail
image=$1
expected=$2
container=$(docker create "$image" /bin/true)
tmpdir=$(mktemp -d)
trap 'docker rm "$container" >/dev/null; rm -rf "$tmpdir"' EXIT
docker cp -L "$container:/etc/os-release" "$tmpdir/os-release"
actual=$(sed -nE 's/^VERSION_ID="?([0-9]+)"?$/\1/p' "$tmpdir/os-release")
if [[ $actual != "$expected" ]]; then
  echo "Built image reports Fedora ${actual:-unknown}, expected $expected" >&2
  exit 1
fi
docker cp -L "$container:/usr/bin/backup-task" "$tmpdir/backup-task"
test -x "$tmpdir/backup-task"
