#!/usr/bin/env bash
# Print a JSON array containing the newest stable Kinoite major and its two predecessors.
set -euo pipefail
if [[ $# == 1 ]]; then
  cat -- "$1"
else
  curl -fsSL --retry 2 --max-time 25 https://fedoraproject.org/releases.json
fi | jq -ce '
  [ .[]
    | select(.subvariant == "Kinoite" and .arch == "x86_64")
    | .version | tostring | select(test("^[1-9][0-9]{1,2}$")) | tonumber
  ] | max as $latest
  | if $latest == null then error("No stable Kinoite release in Fedora metadata")
    else [range($latest - 2; $latest + 1)] end'
