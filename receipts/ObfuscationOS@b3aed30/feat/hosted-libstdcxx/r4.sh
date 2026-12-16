#!/bin/bash
# r3.sh <lane> <os-worktree> <arch...>: stacked (hosted libstdc++) shared-musl lanes against cxxt and the kernel
# 816e694 SDKs in k2. Results in r4/os-summary.txt.
S=/media/data1/tab-work/shared-musl-loader; R=$S/r4; mkdir -p $R/logs; lane=$1; wt=$2; shift 2
for a in "$@"; do
  until grep -q "ksdk $a debug" $S/logs/${K2LOG:-k2-sdk.txt} 2>/dev/null; do sleep 15; done
  grep -q "ksdk $a debug rc=0" $S/logs/${K2LOG:-k2-sdk.txt} || { echo "$a skipped: kernel SDK failed" >> $R/os-summary.txt; continue; }
  O=$wt K=$S/k3 TESTS=$S/cxxt $S/bin/osrun.sh $a r4 > $R/logs/osrun-$a.txt 2>&1
  echo "lane=$lane $(head -1 $R/logs/osrun-$a.txt) $(grep -a '\[shared-musl\] [a-z0-9_]*: \(pass\|fail\) ' $R/logs/osrun-$a.txt | tail -1)" >> $R/os-summary.txt
done
