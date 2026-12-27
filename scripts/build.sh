#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "${BOARD_HOME:?Set BOARD_HOME to your my-board project}"
test -x ./rk
test -x ./build-my-board
sha256sum --check "$root/board.sha256"
grep -Fx 'RK_TARGET_BOARD="my-board"' sdk/output/.config
grep -Fx 'RK_ROOTFS_SYSTEM="buildroot"' sdk/output/.config
./rk bash -eu <<'CHECK'
fdtget u-boot/u-boot.dtb / model | grep -F my-board
for size in 720x1280 1080x1920 800x1280; do
  dtb=kernel-6.1/arch/arm64/boot/dts/rockchip/rk3568-my-board-mipi$size-hdmi.dtb
  fdtget "$dtb" / model | grep -F 'my-board (ATK-DLRK3568B V1.0)'
done
CHECK
case "${1:-}" in
  local-check|runner-check) echo 'Board check passed'; exit 0 ;;
  local-image|runner-image) ;;
  *) exit 2 ;;
esac
report=$(mktemp)
trap 'rm -f "$report"' EXIT
./build-my-board | tee "$report"
release=$(sed -n 's/^Release: //p' "$report" | tail -1)
[[ $release == "$PWD"/releases/* ]]
cd "$release"
sha256sum -c SHA256SUMS
cmp parameter.txt "$BOARD_HOME/sdk/device/rockchip/.chips/rk3566_rk3568/parameter-my-board.txt"
if [[ $1 == runner-image ]]; then
  mkdir -p "$root/dist"
  cp update.img parameter.txt SHA256SUMS "$root/dist/"
fi
