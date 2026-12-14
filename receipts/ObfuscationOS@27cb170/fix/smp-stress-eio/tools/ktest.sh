#!/bin/bash
# ktest.sh: ten-profile kernel `xmake test` (debug, one vCPU) of $W, two lanes at a time, after the matrix.
source /media/data1/tab-work/smp-stress-eio/env.sh
S=/media/data1/tab-work/smp-stress-eio; R=$S/ktest.txt
until grep -q "^done" $S/matrix.txt; do sleep 30; done
lane() {
  for try in 1 2; do
    out=$(KTAG=ktest ~/.cache/smp-scaling/scale/kbuild.sh $1 1 test 2>&1); rc=$?
    log=$B/$1-1-debug-ktest/test.log
    if [ $rc -ne 0 ] && [ $try = 1 ] && grep -aq "returncode=-11\|Segmentation fault\|internal compiler error" $log $B/$1-1-debug-ktest/build.log 2>/dev/null; then
      echo "$(date -Is) host-crash ktest $1 -> rerun" >> $S/crashes.txt; continue; fi
    break
  done
  echo "ktest $1 rc=$rc $(grep -ao 'OK_TEST_PASS arch=[a-z0-9_]*\|OK_TEST_FAIL[^ ]*' $log 2>/dev/null | tail -1)" >> $R
}
: > $R
set -- i386 x86_64 aarch64 arm32 rv64 rv32 loongarch64 mips mips64 ppc
while [ $# -gt 0 ]; do lane $1 & [ $# -gt 1 ] && lane $2 & wait; shift 2; done
echo done >> $R
