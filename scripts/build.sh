#!/bin/bash
set -euxo pipefail

SCRIPT_DIR=$(cd "$(dirname "$0")/.." && pwd)
export PATH=$HOME/clang/bin:$PATH
KDIR=$HOME/k/kernel
cd "$KDIR"

echo "=== env ==="; df -h / ; free -m
mkdir -p out
cp $HOME/k/config_now.txt out/.config
python3 "$SCRIPT_DIR/scripts/patch_config.py" out/.config

KCFLAGS_EXTRA="-Wno-error=implicit-int -Wno-error=implicit-function-declaration -Wno-error=incompatible-pointer-types -Wno-error=int-conversion -Wno-error=return-type -Wno-error=macro-redefined -Wno-error=constant-conversion"

MAKEARGS="O=out ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- CC=clang CLANG_TRIPLE=aarch64-linux-gnu- LD=ld.lld AR=llvm-ar NM=llvm-nm OBJCOPY=llvm-objcopy OBJDUMP=llvm-objdump READELF=llvm-readelf STRIP=llvm-strip HOSTCC=gcc LLVM_IAS=1 DISABLE_WRAPPER=1 KCFLAGS=$KCFLAGS_EXTRA"

make $MAKEARGS olddefconfig
echo "=== key config after olddefconfig ==="
grep -E "^CONFIG_(LOCALVERSION|LOCALVERSION_AUTO|LTO|LTO_CLANG|THINLTO|LTO_NONE|CFI_CLANG|CFI_CLANG_SHADOW|SHADOW_CALL_STACK|MODVERSIONS|KSU|KSU_MANUAL_SU|DEBUG_INFO)=" out/.config || true

python3 "$SCRIPT_DIR/scripts/config_gate.py" out/.config $HOME/k/config_now.txt

echo "=== kernelrelease check ==="
KREL=$(make $MAKEARGS -s kernelrelease 2>/dev/null | tail -1 | tr -d '\r')
echo "KERNELRELEASE=[$KREL]"
if [ "$KREL" != "5.4.274-qgki-gcc3ec22f5061" ]; then
  echo "ERROR: KERNELRELEASE mismatch, vermagic would differ from stock modules!"
  exit 1
fi

set +e
make $MAKEARGS -j"$(nproc)" Image > "$HOME/build.log" 2>&1
RC=$?
set -e
if [ $RC -ne 0 ]; then
  echo "=== build failed rc=$RC ==="
  df -h / ; free -m
  grep -n -B4 -A8 "Error\|error:" "$HOME/build.log" | tail -n 200
  echo "=== tail ==="
  tail -n 40 "$HOME/build.log"
  exit $RC
fi
tail -n 30 "$HOME/build.log"
echo "=== disk after ==="; df -h /

cp out/arch/arm64/boot/Image "$HOME/Image"
ls -lh "$HOME/Image"
python3 - "$HOME/Image" <<'EOF'
import sys
d=open(sys.argv[1],'rb').read()
assert d[:2]==b'MZ', d[:4]
print('has vermagic string:', b'5.4.274-qgki-gcc3ec22f5061' in d)
print('has KSU string:', b'KernelSU' in d or b'kernelsu' in d)
assert b'5.4.274-qgki-gcc3ec22f5061' in d, 'version string missing'
EOF
python3 "$HOME/k/repack.py" "$HOME/k/boot_stock.img" "$HOME/Image" "$HOME/boot_v5.img"
ls -lh "$HOME/boot_v5.img"
{ grep -E "^CONFIG_LOCALVERSION=|^CONFIG_KSU=|^CONFIG_KSU_MANUAL_SU=|^CONFIG_LTO_CLANG=|^CONFIG_CFI_CLANG=|^CONFIG_MODVERSIONS=" out/.config || true; } | tee "$HOME/config-check.txt"