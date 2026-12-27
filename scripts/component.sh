#!/usr/bin/env bash
set -euo pipefail
cd /work
cp /src/scripts/create-board.py .
python3 create-board.py
sha256sum -c /src/board.sha256
cd sdk
export PATH="$(dirname "$(realpath prebuilts/gcc/linux-x86/aarch64/*/bin/aarch64-none-linux-gnu-gcc)"):$PATH"
./build.sh my-board_defconfig
case "$1" in
  recovery)
    ./build.sh kernel
    ./build.sh recovery
    cp -L output/firmware/recovery.img /work/recovery.img
    test -s /work/recovery.img
    echo recovery.img > /work/files.txt
    ;;
  packages)
    ./build.sh bmake:qt5base:host-cmake > /work/packages.log 2>&1 || {
      tail -100 /work/packages.log
      exit 1
    }
    test -x buildroot/output/my-board/host/bin/cmake
    test -d buildroot/output/my-board/target/usr/lib
    echo sdk/buildroot/output/my-board > /work/files.txt
    ;;
  *) exit 1 ;;
esac
