#!/usr/bin/env bash
set -euo pipefail
# Disposable GitHub-hosted runner only.
[[ ${RUNNER_ENVIRONMENT:-} == github-hosted && ${GITHUB_ACTIONS:-} == true ]]
sudo rm -rf /usr/share/dotnet /usr/local/lib/android /opt/ghc /usr/local/.ghcup /opt/hostedtoolcache/CodeQL /usr/share/swift /usr/local/share/boost
sudo apt-get update -qq
sudo apt-get install -y --no-install-recommends btrfs-progs zstd gnupg
docker build --build-arg BUILDER_UID="$(id -u)" -f scripts/cloud.Dockerfile -t atk-build scripts
df -h /
available=$(df -B1 --output=avail / | tail -1)
(( available > 34*1024*1024*1024 )) || { echo "::error::Insufficient runner space"; exit 1; }
truncate -s "$((available - 3*1024*1024*1024))" "$RUNNER_TEMP/work.btrfs"
mkfs.btrfs -q "$RUNNER_TEMP/work.btrfs"
sudo mkdir /work
sudo mount -o loop,compress-force=zstd:2,noatime "$RUNNER_TEMP/work.btrfs" /work
sudo chown "$(id -u):$(id -g)" /work
df -h /work
