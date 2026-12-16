#!/bin/bash
# suite.sh: CI hosted-suite shards (python3 -B scripts/hosted_suite.py --output DIR --shard I/8 --jobs 4 --ext4-fixture) of $W.
W=/media/data1/Project/System/ObfuscationProject/wt/kernel-halt-after-udp; S=/media/data1/tab-work/halt-after-udp; R=$S/suite.txt
echo "start $(date -Is) kernel=$(git -C $W rev-parse --short HEAD) shards=$*" >> $R
for i in "$@"; do
  rm -rf $S/suite/shard-$i
  (cd $W && python3 -B scripts/hosted_suite.py --output $S/suite/shard-$i --shard $i/8 --jobs 4 --ext4-fixture) > $S/suite-$i.out 2>&1; rc=$?
  echo "shard $i rc=$rc $(tail -1 $S/suite-$i.out)" >> $R
done
echo "done $(date -Is)" >> $R
