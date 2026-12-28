#!/usr/bin/env bash
set -euo pipefail
cd /work
cp /src/scripts/create-board.py .
python3 create-board.py
sha256sum -c /src/board.sha256
cd sdk
export PATH="$(dirname "$(realpath prebuilts/gcc/linux-x86/aarch64/*/bin/aarch64-none-linux-gnu-gcc)"):$PATH"
./build.sh my-board_defconfig
grep -Fx 'RK_TARGET_BOARD="my-board"' output/.config
grep -Fx 'RK_ROOTFS_SYSTEM="buildroot"' output/.config
test -s /work/recovery.img
test -x buildroot/output/my-board/host/bin/cmake
# Keep the vendor's all-image order and supply the independently built recovery.
python3 - <<'PY'
from pathlib import Path
p = Path('device/rockchip/common/build-hooks/99-all.sh').resolve()
s = p.read_text()
old = '"$RK_SCRIPTS_DIR/mk-recovery.sh"'
if s.count(old) != 1:
    raise SystemExit('Unexpected vendor recovery hook')
p.write_text(s.replace(old, 'cp /work/recovery.img "$RK_FIRMWARE_DIR/recovery.img"'))
PY
./build.sh all
./build.sh updateimg
fw=output/firmware
cmp /work/recovery.img "$fw/recovery.img"
for file in MiniLoaderAll.bin uboot.img boot.img rootfs.img update.img parameter.txt; do
    test -s "$fw/$file"
done
test "$(head -c 4 "$fw/update.img")" = RKFW
cmp "$fw/parameter.txt" device/rockchip/.chips/rk3566_rk3568/parameter-my-board.txt
for size in 720x1280 1080x1920 800x1280; do
    fdtget "kernel-6.1/arch/arm64/boot/dts/rockchip/rk3568-my-board-mipi$size-hdmi.dtb" / model | grep -F 'my-board (ATK-DLRK3568B V1.0)'
done
# Use the same e2fsprogs as the filesystem producer (including orphan_file).
fs_tools=buildroot/output/my-board/host/sbin
"$fs_tools/e2fsck" -fn "$fw/rootfs.img"
"$fs_tools/debugfs" -R 'cat /etc/hostname' "$fw/rootfs.img" | grep -Fx my-board
"$fs_tools/debugfs" -R 'cat /etc/my-board-release' "$fw/rootfs.img" | grep -Fx BOARD=my-board
mkdir ../dist
cp -L "$fw/parameter.txt" ../dist/
image=$(realpath -e "$fw/update.img")
test -f "$image"
zstd -T2 -5 "$image" -o ../dist/update.img.zst
cd ../dist
zstd -t update.img.zst
sha256sum update.img.zst parameter.txt > SHA256SUMS
sha256sum "$image" | sed 's|  .*/|  |' > update.img.sha256
