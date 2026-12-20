#!/bin/bash
# Native execution probes (tests/native/<arch>_execution_test.cpp) for the given profiles, two at a time.
# usage: probes.sh RUN arch...    (mips64 runs scripts/test_native_mips.py --arch mips64)
K=${KTREE:-/media/data1/Project/System/ObfuscationProject/wt/kernel-gpu-k2-signals}
W=/media/data1/tab-work/gpu-k2/signals; STC=$HOME/.cache/systoolchain-0.1.0/tc
OUT=$W/probes-$1; mkdir -p $OUT; shift
declare -A T=([i386]=i386-elf [x86_64]=x86_64-elf [aarch64]=aarch64-elf [arm32]=arm-none-eabi [rv64]=riscv64-elf [rv32]=riscv32-elf [loongarch64]=loongarch64-elf [mips]=mips-elf [mips64]=mips64-elf [ppc]=powerpc-eabi)
declare -A Q=([i386]=qemu-system-i386 [x86_64]=qemu-system-x86_64 [aarch64]=qemu-system-aarch64 [arm32]=qemu-system-arm [rv64]=qemu-system-riscv64 [rv32]=qemu-system-riscv32 [loongarch64]=qemu-system-loongarch64 [mips]=qemu-system-mips [mips64]=qemu-system-mips64 [ppc]=qemu-system-ppc)
cd $K; export PYTHONDONTWRITEBYTECODE=1 TMPDIR=$W/tmp
crashed() { grep -aq "dumped core\|Segmentation fault\|SIGSEGV\|SIGBUS\|internal compiler error\|signal 11" "$1"; }
one() { local a=$1 s=scripts/test_native_$1.py extra=(); [ $a = mips64 ] && { s=scripts/test_native_mips.py; extra=(--arch mips64); }
  local log=$OUT/$a.log rc
  for try in 1 2 3; do echo "\$ $s (try $try) $(date -Is)" >> $log
    timeout 1200 python3 -B $s "${extra[@]}" --toolchain $STC/${T[$a]} --qemu $STC/${T[$a]}/bin/${Q[$a]} --output $OUT/obj-$a >> $log 2>&1; rc=$?
    [ $rc -eq 0 ] && break; crashed $log || break; echo "RERUN after host crash" >> $log; done
  echo "$a rc=$rc tries=$try device=$(grep -ac OK_NATIVE_DEVICE_PAGES $log) $(date -Is)" >> $OUT/summary.txt; }
echo "start $(date -Is) kernel=$(git rev-parse --short HEAD) dirty=$(git status --porcelain | wc -l)" >> $OUT/summary.txt
set -- "$@"; while [ $# -gt 0 ]; do one $1 & [ $# -gt 1 ] && { one $2 & shift; }; wait; shift; done
echo "done $(date -Is)" >> $OUT/summary.txt
