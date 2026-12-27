#!/bin/bash
set -euo pipefail
cd "$(dirname "$(realpath "$0")")"
trap 'echo $? > logs/check.status' EXIT
./rk ./build.sh my-board_defconfig > logs/config.log 2>&1
./rk ./build.sh uboot > logs/uboot.log 2>&1
./rk bash -e <<'TEST'
fdtget u-boot/u-boot.dtb / model | grep -F my-board
for cfg in my-board my-board_recovery; do
 out="$PWD/buildroot/output/$cfg"
 make -C buildroot O="$out" "${cfg}_defconfig"
 make -C buildroot O="$out" dependencies
 grep -x BR2_JLEVEL=3 "$out/.config"
done
grep '^BR2_ROOTFS_OVERLAY=' buildroot/output/my-board/.config | grep 'board/rockchip/common/base .*board/rockchip/rk3566_rk3568/fs-overlay/ .*board/alientek/atk-dlrk3568/fs-overlay/ .*board/my-board/fs-overlay/'
grep '^BR2_TARGET_GENERIC_HOSTNAME="my-board"' buildroot/output/my-board/.config
export ARCH=arm64 CROSS_COMPILE="$RK_TOOLCHAIN"
make -C kernel -j3 my-board_defconfig
make -C kernel -j3 rockchip/rk3568-my-board-mipi{720x1280,800x1280,1080x1920}-hdmi.dtb scripts
cd kernel
for f in arch/arm64/boot/dts/rockchip/rk3568-my-board-*.dtb; do
 fdtget "$f" / model | grep -F 'my-board (ATK-DLRK3568B V1.0)'
done
ls -l scripts/resource_tool
python3 scripts/mkmultidtb.py my-board
python3 - <<'PY'
from pathlib import Path
data=Path('resource.img').read_bytes()
for res,adc in [('720x1280',12),('800x1280',702),('1080x1920',341)]:
 n='rk3568-my-board-mipi'+res+'-hdmi'
 assert (n+'#_saradc_ch2='+str(adc)+'.dtb').encode() in data
 assert Path('arch/arm64/boot/dts/rockchip/'+n+'.dtb').read_bytes() in data
print('PASS my-board')
PY
TEST
