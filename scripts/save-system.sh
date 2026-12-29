#!/usr/bin/env bash
# Keep the boot image, matching modules in rootfs, DTBs and the ext4 tools together.
set -euo pipefail
export -n SDK_KEY
out="$PWD/rk-cache/component.gpg"
mkdir -p rk-cache
cd /work
host=sdk/buildroot/output/my-board/host
dt=sdk/kernel-6.1/arch/arm64/boot/dts/rockchip
mkdir system
cp -L sdk/output/firmware/{boot,rootfs}.img system/
# Dereference the tool libraries so no links escape the cached payload.
tar -chSf - system "$dt"/rk3568-my-board-mipi*-hdmi.dtb \
  "$host"/sbin/{debugfs,e2fsck} "$host"/lib/lib{ext2fs,e2p,ss,com_err,blkid,uuid}.so.* |
  zstd -T2 -2 | gpg --batch --no-symkey-cache --pinentry-mode loopback \
    --passphrase-fd 3 --symmetric --cipher-algo AES256 --compress-algo none -o "$out" 3<<<"$SDK_KEY"
du -h "$out"
