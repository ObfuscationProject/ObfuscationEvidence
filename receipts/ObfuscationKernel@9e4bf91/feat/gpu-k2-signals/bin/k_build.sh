#!/bin/bash
# Kernel build-and-test lane (kernel CI's build job), one profile at a time (one QEMU at most):
# configure, okernel, xmake test, native-probe, kernel-sdk, then the eager-copy (native_cow_fork=n) image.
# usage: k_build.sh RUN arch...   A step is rerun only after a recorded host crash (QEMU/gcc/python segfault, ICE).
K=${KTREE:-/media/data1/Project/System/ObfuscationProject/wt/kernel-gpu-k2-signals}
W=/media/data1/tab-work/gpu-k2/signals
STC=$HOME/.cache/systoolchain-0.1.0/tc
OUT=$W/kbuild-$1; mkdir -p $OUT; shift
declare -A T=([i386]=i386-elf [x86_64]=x86_64-elf [aarch64]=aarch64-elf [arm32]=arm-none-eabi [rv64]=riscv64-elf [rv32]=riscv32-elf [loongarch64]=loongarch64-elf [mips]=mips-elf [mips64]=mips64-elf [ppc]=powerpc-eabi)
cd $K; export PYTHONDONTWRITEBYTECODE=1 TMPDIR=$W/tmp
crashed() { grep -aq "failed(-1)\|dumped core\|Segmentation fault\|SIGSEGV\|internal compiler error\|signal 11" "$1"; }
step() { local label=$1; shift; local log=$OUT/$label.log; local rc
  for try in 1 2 3; do echo "\$ $* (try $try) $(date -Is)" >> $log; timeout 3600 "$@" >> $log 2>&1; rc=$?; [ $rc -eq 0 ] && break
    crashed $log || break; echo "RERUN after host crash (try $try rc=$rc)" >> $log; done
  echo "$label rc=$rc tries=$try $(date -Is)" >> $OUT/summary.txt; return $rc; }
echo "start $(date -Is) kernel=$(git rev-parse --short HEAD) dirty=$(git status --porcelain | wc -l)" >> $OUT/summary.txt
for a in "$@"; do
  step $a-configure xmake f -c -y -m debug -a $a --systoolchain_dir=$STC/${T[$a]} || continue
  step $a-okernel xmake -y -b okernel || continue
  step $a-test xmake test
  grep -ah "OK_MODULE_CALL_SIGNALS\|OK_MODULE_LOADER\|OK_MODULE_SERVICES\|OK_MODULE_MAPPINGS\|OK_MODULE_TASKS\|OK_MODULE_FILES" $OUT/$a-test.log | tail -5 | sed "s/^/$a /" >> $OUT/markers.txt
  rm -rf build/native-probe; step $a-native-probe xmake native-probe --output=build/native-probe
  grep -ah "OK_NATIVE_DEVICE_PAGES\|OK_NATIVE_TEST_PASS\|_NATIVE_PASS" $OUT/$a-native-probe.log | tail -2 | sed "s/^/$a /" >> $OUT/markers.txt
  step $a-kernel-sdk xmake -y -b kernel-sdk
  step $a-cow-configure xmake f -y -m debug -a $a --systoolchain_dir=$STC/${T[$a]} --native_cow_fork=n && step $a-cow-image xmake -y -b okernel_image
  step $a-reconfigure xmake f -y -m debug -a $a --systoolchain_dir=$STC/${T[$a]} --native_cow_fork=y
done
echo "done $(date -Is)" >> $OUT/summary.txt
