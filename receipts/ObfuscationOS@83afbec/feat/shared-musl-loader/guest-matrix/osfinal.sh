#!/bin/bash
# osfinal.sh <lane> <worktree> <arch...>: final OS lanes against final/tests and the final kernel SDKs.
# Starts once the shared builds are done and the kernel fast lane (its QEMU tests) has finished.
S=/media/data1/tab-work/shared-musl-loader; F=$S/final; lane=$1; wt=$2; shift 2
until grep -q "^done" $F/build-summary.txt 2>/dev/null && [ -e $F/logs/kernel-ppc.done ]; do sleep 15; done
for a in "$@"; do
  until [ -e $F/logs/kernel-$a.done ]; do sleep 15; done
  if ! grep -q "^$a ok" $F/kernel-summary.txt || ! grep -q "^$a ok" $F/build-summary.txt; then echo "$a skipped: inputs failed" >> $F/os-summary.txt; continue; fi
  O=$wt TESTS=$F/tests $S/bin/osrun.sh $a final > $F/logs/osrun-$a.txt 2>&1
  echo "lane=$lane $(head -1 $F/logs/osrun-$a.txt) $(grep -a '\[shared-musl\]' $F/logs/osrun-$a.txt | head -1)" >> $F/os-summary.txt
done
