#!/bin/bash
# osfinal.sh <lane> <worktree> <gate> <arch...>: shared-musl OS lanes against $F/tests and the kernel SDKs.
# gate: "kernel-done" waits for the whole kernel lane (QEMU budget), "shared" only for the shared builds.
S=/media/data1/tab-work/shared-musl-loader; F=${F:-$S/final}; tag=${TAG:-final}; lane=$1; wt=$2; gate=$3; shift 3
until grep -q "^done" $F/build-summary.txt 2>/dev/null; do sleep 15; done
[ $gate = kernel-done ] && until grep -q "^done" $F/kernel-summary.txt 2>/dev/null; do sleep 15; done
for a in "$@"; do
  until [ -e $F/logs/kernel-$a.done ]; do sleep 15; done
  if ! grep -q "^$a ok" $F/kernel-summary.txt || ! grep -q "^$a ok" $F/build-summary.txt; then echo "$a skipped: inputs failed" >> $F/os-summary.txt; continue; fi
  O=$wt TESTS=$F/tests $S/bin/osrun.sh $a $tag > $F/logs/osrun-$a.txt 2>&1
  echo "lane=$lane $(head -1 $F/logs/osrun-$a.txt) $(grep -a '\[shared-musl\]' $F/logs/osrun-$a.txt | head -1)" >> $F/os-summary.txt
done
