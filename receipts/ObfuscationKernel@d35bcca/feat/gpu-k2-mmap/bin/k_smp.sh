#!/bin/bash
# SMP debug lane: the debug kernel's xmake test with --qemu_smp=N on the profiles that start secondary CPUs
# (x86_64, aarch64, rv64), one QEMU at a time; requires OK_SMP_MODULE_SERVICES (module RCU grace period across
# every online CPU, kernel window shootdown) besides the existing SMP checks. A run is retried only after a
# recorded host crash. usage: k_smp.sh RUN CPUS arch...
K=${KTREE:-/media/data1/Project/System/ObfuscationProject/wt/kernel-gpu-k2-mmap}
W=/media/data1/tab-work/gpu-k2/restack96
STC=$HOME/.cache/systoolchain-0.1.0/tc
OUT=$W/ksmp-$1; mkdir -p $OUT; CPUS=$2; shift 2
declare -A T=([x86_64]=x86_64-elf [aarch64]=aarch64-elf [rv64]=riscv64-elf)
cd $K; export PYTHONDONTWRITEBYTECODE=1 TMPDIR=$W/tmp
crashed() { grep -aq "failed(-1)\|dumped core\|Segmentation fault\|SIGSEGV\|SIGBUS\|internal compiler error\|signal 11" "$1"; }
step() { local label=$1; shift; local log=$OUT/$label.log; local rc
  for try in 1 2 3; do echo "\$ $* (try $try) $(date -Is)" >> $log; timeout 3600 "$@" >> $log 2>&1; rc=$?; [ $rc -eq 0 ] && break
    crashed $log || break; echo "RERUN after host crash (try $try rc=$rc)" >> $log; done
  echo "$label rc=$rc tries=$try $(date -Is)" >> $OUT/summary.txt; return $rc; }
echo "start $(date -Is) kernel=$(git rev-parse --short HEAD) dirty=$(git status --porcelain | wc -l) cpus=$CPUS" >> $OUT/summary.txt
for a in "$@"; do
  step $a-configure xmake f -c -y -m debug -a $a --systoolchain_dir=$STC/${T[$a]} --qemu_smp=$CPUS || continue
  step $a-okernel xmake -y -b okernel || continue
  step $a-test xmake test
  grep -ah "OK_SMP_MODULE_SERVICES\|OK_SMP_MODULE_FILES\|OK_SMP_CODE_SYNC\|OK_QEMU_SMP_TEST\|OK_MODULE_TASKS\|OK_MODULE_MAPPINGS\|OK_MODULE_FILES" $OUT/$a-test.log | sed "s/^/$a /" >> $OUT/markers.txt
done
step reconfigure-default xmake f -c -y -m debug -a x86_64 --systoolchain_dir=$STC/x86_64-elf
echo "done $(date -Is)" >> $OUT/summary.txt
