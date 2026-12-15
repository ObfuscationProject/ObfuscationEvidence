#!/bin/bash
# artifact-test's command (the whole tests/tools unittest discovery in one process, as xmake/targets.lua runs it)
# run directly so the full unittest output is kept; SIGHUP at its default. usage: os_artifact.sh TAG arch...
source /media/data1/tab-work/module-loader-abi87/scripts/env.sh
C=$W/os-art; OUT=$W/osart-$1; shift; mkdir -p $OUT; cd $C
echo "start $(date -Is) os=archive-$(cat .archive-commit)" >> $OUT/summary.txt
for a in "$@"; do
  for try in 1 2; do
    echo "\$ unittest discover -s tests/tools -p 'test_*.py' arch=$a (try $try, $(date -Is))" >> $OUT/$a.log
    OK_TEST_KERNEL_SDK=$W/sdk/$a/debug OK_TEST_KERNEL_ARCH=$a OK_TEST_KERNEL_MODE=debug $W/scripts/sighup_default.py \
      python3 -B -m unittest discover -s $C/tests/tools -p 'test_*.py' >> $OUT/$a.log 2>&1; rc=$?
    [ $rc -eq 0 ] && break; echo "$a try $try rc=$rc" >> $OUT/reruns.txt
  done
  echo "$a rc=$rc tries=$try $(grep -a '^Ran \|^OK\|^FAILED' $OUT/$a.log | tail -2 | tr '\n' ' ')" >> $OUT/summary.txt
done
echo "done $(date -Is)" >> $OUT/summary.txt
