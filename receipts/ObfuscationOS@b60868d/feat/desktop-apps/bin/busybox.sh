#!/bin/bash
# BusyBox 1.37.0 (ports/busybox) for the given profiles, one at a time.
W=/media/data1/tab-work/desktop-apps; OS=/media/data1/Project/System/ObfuscationProject/wt/os-desktop-apps
KTC=/media/data1/Project/System/ObfuscationProject/ObfuscationKernel/toolchains
declare -A T=([i386]=i386-elf [x86_64]=x86_64-elf [aarch64]=aarch64-elf [arm32]=arm-none-eabi [rv64]=riscv64-elf [rv32]=riscv32-elf [loongarch64]=loongarch64-elf [mips]=mips-elf [mips64]=mips64-elf [ppc]=powerpc-eabi)
SOFTFP_SHA=$(sha256sum $W/softfp-mips64-debug/manifest.json | cut -d' ' -f1)
export PYTHONDONTWRITEBYTECODE=1 TMPDIR=$W/tmp
mkdir -p $W/logs/busybox
for a in "$@"; do
  extra=()
  [ $a = ppc ] && extra+=(--ppc-clang /usr/lib/llvm-18/bin/clang)
  [ $a = mips64 ] && extra+=(--softfp-build $W/softfp-mips64-debug --softfp-manifest-sha256 $SOFTFP_SHA)
  for try in 1 2; do
    rm -rf $W/ports/busybox-$a-debug
    python3 -B $OS/tools/ports.py build --name busybox --arch $a --mode debug --archive $W/archives/busybox-1.37.0.tar.bz2 \
      --toolchain $KTC/${T[$a]} --musl-build $W/ports/musl-$a-debug "${extra[@]}" --jobs 4 \
      --out $W/ports/busybox-$a-debug > $W/logs/busybox/$a-$try.log 2>&1
    rc=$?; echo "$a try=$try rc=$rc $(date -Is)" >> $W/logs/busybox/summary.txt
    [ $rc -eq 0 ] && break
  done
done
echo "done $(date -Is)" >> $W/logs/busybox/summary.txt
