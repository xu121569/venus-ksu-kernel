#!/bin/bash
set -euxo pipefail

SCRIPT_DIR=$(cd "$(dirname "$0")/.." && pwd)
export PATH=$HOME/clang/bin:$PATH
KDIR=$HOME/k/kernel
cd "$KDIR"

echo "=== disk before ==="; df -h / ; free -m
mkdir -p out
cp $HOME/k/config_now.txt out/.config
python3 "$SCRIPT_DIR/scripts/patch_config.py" out/.config

MAKEARGS="O=out ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- CC=clang CLANG_TRIPLE=aarch64-linux-gnu- LD=ld.lld AR=llvm-ar NM=llvm-nm OBJCOPY=llvm-objcopy OBJDUMP=llvm-objdump READELF=llvm-readelf STRIP=llvm-strip LLVM_IAS=1 DISABLE_WRAPPER=1"

make $MAKEARGS olddefconfig

set +e
make $MAKEARGS -j"$(nproc)" Image > "$HOME/build.log" 2>&1
RC=$?
set -e
if [ $RC -ne 0 ]; then
  echo "=== build failed rc=$RC ==="
  df -h / ; free -m
  grep -n -B4 -A8 "Error\|error:" "$HOME/build.log" | tail -n 150
  echo "=== tail ==="
  tail -n 60 "$HOME/build.log"
  exit $RC
fi
tail -n 30 "$HOME/build.log"
echo "=== disk after ==="; df -h /

cp out/arch/arm64/boot/Image "$HOME/Image"
ls -lh "$HOME/Image"
python3 "$HOME/k/repack.py" "$HOME/k/boot_stock.img" "$HOME/Image" "$HOME/boot_v4.img"
ls -lh "$HOME/boot_v4.img"
grep -E "^CONFIG_LOCALVERSION=|^CONFIG_KSU=|^CONFIG_LTO_NONE=|^CONFIG_KSU_MANUAL_SU=" out/.config | tee "$HOME/config-check.txt"
