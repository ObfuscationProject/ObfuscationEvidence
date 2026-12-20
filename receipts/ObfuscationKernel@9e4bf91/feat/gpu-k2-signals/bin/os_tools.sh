#!/bin/bash
# The OS tool suite CI runs as `xmake -b artifact-test`, on a clean archive of the OS head, against the x86_64 SDK copy.
W=/media/data1/tab-work/gpu-k2/signals; O=/media/data1/Project/System/ObfuscationProject/wt/os-gpu-k2-signals
OUT=$W/os-tools-$1; rm -rf $OUT; mkdir -p $OUT/src
git -C $O archive HEAD | tar -x -C $OUT/src
cd $OUT/src; export PYTHONDONTWRITEBYTECODE=1 TMPDIR=$W/tmp
for try in 1 2 3; do
  OK_TEST_KERNEL_SDK=$W/sdk/x86_64 OK_TEST_KERNEL_ARCH=x86_64 OK_TEST_KERNEL_MODE=debug \
    python3 -B -m unittest discover -s tests/tools -p 'test_*.py' > $OUT/try$try.log 2>&1; rc=$?
  echo "os=$(git -C $O rev-parse --short HEAD) try=$try rc=$rc $(tail -1 $OUT/try$try.log) $(date -Is)" >> $OUT/summary.txt
  [ $rc -lt 128 ] && break
done
