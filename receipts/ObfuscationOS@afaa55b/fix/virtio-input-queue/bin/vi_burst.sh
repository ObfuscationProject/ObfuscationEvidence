#!/bin/bash
# Build the distribution image (kernel main SDKs) in a worktree and run the input burst gate per profile.
# Usage: TREE=DIR RUN=NAME vi_burst.sh ARCH...
W=/media/data1/tab-work/desktop-apps; K=/media/data1/Project/System/ObfuscationProject/wt/kernel-desktop-apps-main
STC=$HOME/.cache/systoolchain-0.1.0/tc
declare -A T=([i386]=i386-elf [x86_64]=x86_64-elf [aarch64]=aarch64-elf [arm32]=arm-none-eabi [rv64]=riscv64-elf [rv32]=riscv32-elf [loongarch64]=loongarch64-elf [mips]=mips-elf [mips64]=mips64-elf [ppc]=powerpc-eabi)
declare -A Q=([i386]=i386 [x86_64]=x86_64 [aarch64]=aarch64 [arm32]=arm [rv64]=riscv64 [rv32]=riscv32 [loongarch64]=loongarch64 [mips]=mips [mips64]=mips64 [ppc]=ppc)
export PYTHONDONTWRITEBYTECODE=1 TMPDIR=$W/tmp
OUT=$W/vi/$RUN; mkdir -p $OUT
cd $TREE
for a in "$@"; do
  log=$OUT/$a-build.log
  for btry in 1 2; do
    ( xmake f -c -y -m debug -a $a --systoolchain_dir=$STC/${T[$a]} --kernel_sdk=$K/build/sdk/$a/debug && xmake -y -b distro_image && xmake -y -b rootfs-simplefs ) >> $log 2>&1
    rc=$?; [ $rc -eq 0 ] && break; grep -aq "failed(-1)\|Segmentation\|internal compiler error" $log || break
  done
  echo "$a build=$rc tries=$btry $(date -Is)" >> $OUT/summary.txt; [ $rc -eq 0 ] || continue
  extra=(); [ $a = ppc ] && extra=(--native-profile)
  for try in 1 2; do
    res=$(timeout 900 python3 -B scripts/test_input_burst.py --arch $a --qemu $STC/${T[$a]}/bin/qemu-system-${Q[$a]} --kernel build/$a/debug/distro/kernel.bin --rootfs build/$a/debug/rootfs.simplefs.img --out $OUT/$a-$try "${extra[@]}" 2>&1 | tail -n 1)
    echo "$a try=$try $res" >> $OUT/summary.txt
    echo "$res" | grep -q "^PASS" && break
    [ -n "$NORETRY" ] && break
  done
done
echo "done $(date -Is)" >> $OUT/summary.txt
