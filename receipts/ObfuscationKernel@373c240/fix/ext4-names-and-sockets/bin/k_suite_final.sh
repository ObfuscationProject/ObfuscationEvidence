#!/bin/bash
K=/media/data1/tab-work/desktop-apps/kernel-final
OUT=/media/data1/tab-work/desktop-apps/kernel/ksuite-s2; mkdir -p $OUT
cd $K; export PYTHONDONTWRITEBYTECODE=1 TMPDIR=/media/data1/tab-work/desktop-apps/tmp
echo "start $(date -Is) kernel=$(git rev-parse --short HEAD) dirty=$(git status --porcelain | wc -l)" >> $OUT/summary.txt
for i in "$@"; do
  rm -rf $OUT/shard-$i
  python3 -B scripts/hosted_suite.py --output $OUT/shard-$i --shard $i/8 --jobs 6 --timeout 7200 --ext4-fixture > $OUT/shard-$i.log 2>&1
  echo "shard $i rc=$? $(grep -a 'hosted suite shard' $OUT/shard-$i.log | tail -1)" >> $OUT/summary.txt
done
echo "done $(date -Is)" >> $OUT/summary.txt
