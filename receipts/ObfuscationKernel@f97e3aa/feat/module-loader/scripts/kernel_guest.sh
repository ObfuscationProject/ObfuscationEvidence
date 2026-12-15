#!/bin/bash
# Boot each debug kernel.bin copied by kernel_build.sh with scripts/qemu_test.py (one QEMU at a time) and keep
# the full guest output; then --smp 4 on rv64, aarch64 and x86_64. usage: kernel_guest.sh BUILDTAG
source /media/data1/tab-work/module-loader-abi87/scripts/env.sh
G=$W/kbuild-$1/guest; OUT=$W/kguest-$1; mkdir -p $OUT
cd $W/src/ObfuscationKernel   # the archive of the same commit: qemu_test.py only
echo "start $(date -Is) kernel=$(cat .archive-commit)" >> $OUT/summary.txt
boot() { # arch smp
  local a=$1 n=$2 log=$OUT/$1-smp$2.log rc try
  for try in 1 2; do
    echo "\$ qemu_test.py --arch $a --smp $n (try $try, $(date -Is))" >> $log
    python3 scripts/qemu_test.py --arch $a --kernel $G/$a-kernel.bin --qemu $STC/${T[$a]}/bin/${Q[$a]} $([ $n -gt 1 ] && echo --smp $n) >> $log 2>&1; rc=$?
    [ $rc -eq 0 ] && break; echo "$a smp$n try $try rc=$rc" >> $OUT/reruns.txt
  done
  cp $G/qemu-test-summary.txt $OUT/$a-smp$n-qemu-summary.txt 2>/dev/null
  echo "$a smp$n rc=$rc kernel_sha256=$(sha256sum $G/$a-kernel.bin | cut -c1-64) | $(grep -a '^OK_MODULE_LOADER \|^OK_SMP scope\|^OK_SMP_CODE_SYNC' $log | tail -3 | tr '\n' ' ')" >> $OUT/summary.txt
}
for a in $ALL; do
  while [ ! -f $G/$a.ready ]; do grep -q '^done' $W/kbuild-$1/summary.txt && break; sleep 30; done
  [ -f $G/$a.ready ] || { echo "$a no kernel.bin from the build lane" >> $OUT/summary.txt; continue; }
  boot $a 1
done
for a in rv64 aarch64 x86_64; do boot $a 4; done
echo "done $(date -Is)" >> $OUT/summary.txt
