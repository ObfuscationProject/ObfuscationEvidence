#!/bin/bash
# Export the debug Kernel SDK of kernel feat/linux-desktop-abi (detached worktree) for the given profiles, one at a time.
K=/media/data1/Project/System/ObfuscationProject/wt/kernel-desktop-apps-main
STC=$HOME/.cache/systoolchain-0.1.0/tc
OUT=/media/data1/tab-work/desktop-apps/logs/kernel-sdk-main; mkdir -p $OUT
declare -A T=([i386]=i386-elf [x86_64]=x86_64-elf [aarch64]=aarch64-elf [arm32]=arm-none-eabi [rv64]=riscv64-elf [rv32]=riscv32-elf [loongarch64]=loongarch64-elf [mips]=mips-elf [mips64]=mips64-elf [ppc]=powerpc-eabi)
cd $K; export PYTHONDONTWRITEBYTECODE=1 TMPDIR=/media/data1/tab-work/desktop-apps/tmp
echo "start $(date -Is) kernel=$(git rev-parse --short HEAD) dirty=$(git status --porcelain | wc -l)" >> $OUT/summary.txt
step() { local label=$1; shift; local log=$OUT/$label.log; local rc
  for try in 1 2; do echo "\$ $* (try $try)" >> $log; "$@" >> $log 2>&1; rc=$?; [ $rc -eq 0 ] && break; done
  echo "$label rc=$rc tries=$try" >> $OUT/summary.txt; return $rc; }
for a in "$@"; do
  step $a-configure xmake f -c -y -m debug -a $a --systoolchain_dir=$STC/${T[$a]} || continue
  step $a-kernel-sdk xmake -y -b kernel-sdk
done
echo "done $(date -Is)" >> $OUT/summary.txt
