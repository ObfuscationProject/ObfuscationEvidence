#!/bin/bash
# The compositor (tools/build_compositor.py at this branch) against the explicit kernel SDKs.
W=/media/data1/tab-work/desktop-apps; OS=/media/data1/Project/System/ObfuscationProject/wt/os-desktop-apps
K=/media/data1/Project/System/ObfuscationProject/wt/kernel-desktop-apps-sdk
KTC=/media/data1/Project/System/ObfuscationProject/ObfuscationKernel/toolchains
declare -A T=([i386]=i386-elf [x86_64]=x86_64-elf [aarch64]=aarch64-elf [arm32]=arm-none-eabi [rv64]=riscv64-elf [rv32]=riscv32-elf [loongarch64]=loongarch64-elf [mips]=mips-elf [mips64]=mips64-elf [ppc]=powerpc-eabi)
SOFTFP_SHA=$(sha256sum $W/softfp-mips64-debug/manifest.json | cut -d' ' -f1)
export PYTHONDONTWRITEBYTECODE=1 TMPDIR=$W/tmp
TAG=${TAG:-c1}; mkdir -p $W/logs/$TAG $W/$TAG
for a in "$@"; do
  extra=()
  [ $a = ppc ] && extra+=(--ppc-clang /usr/lib/llvm-18/bin/clang)
  [ $a = mips64 ] && extra+=(--softfp-build $W/softfp-mips64-debug --softfp-manifest-sha256 $SOFTFP_SHA)
  for try in 1 2; do
    rm -rf $W/$TAG/$a
    python3 -B $OS/tools/build_compositor.py build --arch $a --mode debug --musl-build $W/ports/musl-$a-debug \
      --toolchain $KTC/${T[$a]} "${extra[@]}" --kernel-sdk $K/build/sdk/$a/debug --scanner $W/scanner \
      --archives $W/archives --out $W/$TAG/$a > $W/logs/$TAG/$a-$try.log 2>&1
    rc=$?; echo "$a try=$try rc=$rc $(date -Is)" >> $W/logs/$TAG/summary.txt
    [ $rc -eq 0 ] && break
  done
done
echo "done $(date -Is)" >> $W/logs/$TAG/summary.txt
