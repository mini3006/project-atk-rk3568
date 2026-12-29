#!/usr/bin/env bash
# Reuse the last verified pre-cache build only while its encrypted artifacts exist.
set -euo pipefail
case "$1" in
  packages) sha=c01e5e0194a3dc2e162859818fe188d1b2e81a4acedeeb61e1cfa46e58711dbd ;;
  recovery) sha=2999a4a8bd2efab6943649d952ed5bbc3d03ccd0711e32734d31cbac8cd79a2b ;;
  *) exit 1 ;;
esac
api="repos/$GITHUB_REPOSITORY/actions"
id=$(gh api "$api/runs/52311414487/artifacts?name=$1-52311414487" --jq '.artifacts[] | select(.expired==false) | .id')
[[ "$id" =~ ^[0-9]+$ ]] || exit 1
mkdir -p rk-cache
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
gh api "$api/artifacts/$id/zip" > "$tmp"
echo "$sha  $tmp" | sha256sum -c -
unzip -p "$tmp" component.gpg > rk-cache/seed
test -s rk-cache/seed
mv rk-cache/seed rk-cache/component.gpg
