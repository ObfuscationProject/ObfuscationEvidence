#!/bin/bash
# Cross builds of the desktop apps for the given profiles (sequential), round 4 (plain names by default).
# Inputs (read only) from the previous rounds' scratch; outputs under plain-names/$TAG.
W=/media/data1/tab-work/plain-names; IN=/media/data1/tab-work/desktop-apps
OS=/media/data1/Project/System/ObfuscationProject/wt/os-desktop-apps
KTC=/media/data1/Project/System/ObfuscationProject/ObfuscationKernel/toolchains
TAG=${TAG:-d1}; mkdir -p $W/$TAG $W/logs/$TAG
declare -A T=([i386]=i386-elf [x86_64]=x86_64-elf [aarch64]=aarch64-elf [arm32]=arm-none-eabi [rv64]=riscv64-elf [rv32]=riscv32-elf [loongarch64]=loongarch64-elf [mips]=mips-elf [mips64]=mips64-elf [ppc]=powerpc-eabi)
FONTS_SHA=$(sha256sum $IN/fonts-r/manifest.json | cut -d' ' -f1)
SOFTFP_SHA=$(sha256sum $IN/softfp-mips64-debug/manifest.json | cut -d' ' -f1)
export PYTHONDONTWRITEBYTECODE=1 TMPDIR=$W/tmp
for a in "$@"; do
  extra=()
  [ $a = ppc ] && extra+=(--ppc-clang /usr/lib/llvm-18/bin/clang)
  [ $a = mips64 ] && extra+=(--softfp-build $IN/softfp-mips64-debug --softfp-manifest-sha256 $SOFTFP_SHA)
  rc=1
  for try in 1 2 3; do
    rm -rf $W/$TAG/$a
    start=$(date +%s)
    python3 -B $OS/tools/build_desktop.py build --arch $a --mode debug --musl-build $IN/ports/musl-$a-debug \
      --toolchain $KTC/${T[$a]} "${extra[@]}" --scanner $IN/scanner --archives $IN/archives --fonts $IN/fonts-r \
      --fonts-manifest-sha256 $FONTS_SHA --out $W/$TAG/$a > $W/logs/$TAG/$a-$try.log 2>&1
    rc=$?
    echo "$a try=$try rc=$rc seconds=$(( $(date +%s) - start ))" >> $W/logs/$TAG/summary.txt
    [ $rc -eq 0 ] && break
  done
done
echo "done $(date -Is)" >> $W/logs/$TAG/summary.txt
