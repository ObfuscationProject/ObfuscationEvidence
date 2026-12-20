#!/bin/bash
# Kernel CI hosted-suite shards (scripts/hosted_suite.py --shard I/8 --ext4-fixture, no toolchain root, so no QEMU),
# from the detached suite worktree, in parallel with k_models.sh's shards.
K=/media/data1/tab-work/gpu-k2/restack96/kernel-suite
W=/media/data1/tab-work/gpu-k2/restack96
OUT=$W/kshards-$1; mkdir -p $OUT; shift
cd $K; export PYTHONDONTWRITEBYTECODE=1 TMPDIR=$W/tmp
echo "start $(date -Is) kernel=$(git rev-parse --short HEAD) dirty=$(git status --porcelain | wc -l)" >> $OUT/summary.txt
for i in "$@"; do
  rm -rf $OUT/shard-$i
  python3 -B scripts/hosted_suite.py --output $OUT/shard-$i --shard $i/8 --jobs 4 --timeout 7200 --ext4-fixture > $OUT/shard-$i.log 2>&1
  echo "shard $i rc=$? $(grep -a 'hosted suite shard' $OUT/shard-$i.log | tail -1) $(date -Is)" >> $OUT/summary.txt
done
echo "done $(date -Is)" >> $OUT/summary.txt
