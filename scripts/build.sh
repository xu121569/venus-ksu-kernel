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
grep -E "^CONFIG_(LOCALVERSION|LOCALVERSION_AUTO|LTO|LTO_CLANG|THINLTO|CFI_CLANG|MODVERSIONS|KSU|KSU_MANUAL_SU|KPM|DEBUG_INFO)=" out/.config || true

python3 "$SCRIPT_DIR/scripts/config_gate.py" out/.config $HOME/k/config_now.txt

echo "=== kernelrelease check ==="
KREL=$(make $MAKEARGS -s kernelrelease 2>/dev/null | tail -1 | tr -d '\r')
echo "KERNELRELEASE=[$KREL]"
if [ "$KREL" != "5.4.274-qgki-gcc3ec22f5061" ]; then
  echo "ERROR: KERNELRELEASE mismatch"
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
  tail -n 40 "$HOME/build.log"
  exit $RC
fi
tail -n 20 "$HOME/build.log"
df -h /

cp out/arch/arm64/boot/Image "$HOME/Image"
ls -lh "$HOME/Image"
python3 - "$HOME/Image" <<'EOF'
import sys
d=open(sys.argv[1],'rb').read()
assert d[:2]==b'MZ', d[:4]
print('has vermagic string:', b'5.4.274-qgki-gcc3ec22f5061' in d)
print('has KSU string:', b'KernelSU' in d or b'kernelsu' in d)
assert b'5.4.274-qgki-gcc3ec22f5061' in d, 'version string missing'
assert b'KernelSU' in d or b'kernelsu' in d, 'KSU missing'
EOF

# 使用官方 avbtool 正确生成 AVB vbmeta + footer（Algorithm NONE 与原厂一致）
python3 - "$HOME/k/boot_stock.img" "$HOME/Image" "$HOME/boot_v6_raw.img" <<'EOF'
import sys, struct
stock, kimg, out = sys.argv[1:4]
d = open(stock, 'rb').read()
k = open(kimg, 'rb').read()
al = lambda x, p=4096: (x + p - 1) // p * p
hdr_sz = 4096
ks = struct.unpack('<I', d[8:12])[0]
rs = struct.unpack('<I', d[12:16])[0]
roff = hdr_sz + al(ks)
ramdisk = d[roff:roff+rs]
hdr = bytearray(d[:hdr_sz])
struct.pack_into('<I', hdr, 8, len(k))
raw = bytes(hdr) + k + b'\0'*(al(len(k))-len(k)) + ramdisk + b'\0'*(al(rs)-rs)
open(out, 'wb').write(raw)
print('raw boot size', len(raw))
EOF

python3 "$SCRIPT_DIR/scripts/avbtool.py" add_hash_footer \
  --image "$HOME/boot_v6_raw.img" \
  --partition_name boot \
  --partition_size 201326592 \
  --prop "com.android.build.boot.os_version:13" \
  --prop "com.android.build.boot.security_patch:2025-02-01" \
  --prop "com.android.build.boot.fingerprint:Xiaomi/venus/venus:13/RKQ1.211001.001/OS2.0.2.0.UKBCNXM:user/release-keys"

mv "$HOME/boot_v6_raw.img" "$HOME/boot_v6.img"
python3 "$SCRIPT_DIR/scripts/avbtool.py" info_image --image "$HOME/boot_v6.img" | tee "$HOME/avb-info.txt"
ls -lh "$HOME/boot_v6.img"
{ grep -E "^CONFIG_LOCALVERSION=|^CONFIG_KSU=|^CONFIG_KSU_MANUAL_SU=|^CONFIG_KPM=|^CONFIG_DEBUG_INFO=|^CONFIG_LTO_CLANG=|^CONFIG_CFI_CLANG=|^CONFIG_MODVERSIONS=" out/.config || true; } | tee "$HOME/config-check.txt"
