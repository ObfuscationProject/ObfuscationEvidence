#!/bin/bash
# theirs.sh <cpus> <tag>: the stress runner on the storage-durable base build (read-only inputs).
source /media/data1/tab-work/smp-stress-eio/env.sh
B=/media/data1/tab-work/storage-durable/base; S=/media/data1/tab-work/storage-durable/smp
TC=/home/tab/.cache/systoolchain-0.1.0/tc
out=$LOG/theirs-$1-$2; rm -rf $out
cd $OS   # runner from my OS worktree (same sources as theirs)
PYTHONDONTWRITEBYTECODE=1 timeout 1800 python3 -B scripts/test_smp_stress.py --arch x86_64 --mode debug --smp $1 \
  --qemu $TC/x86_64-elf/bin/qemu-system-x86_64 --kernel $B/o/build/x86_64/debug/distro/kernel.bin \
  --kernel-sdk $B/k/build/sdk/x86_64/debug --rootfs-tree $B/o/build/x86_64/debug/rootfs --probe $S/probe-x86_64/bootstrap.elf \
  --musl-build $S/musl-x86_64 --out $out > $out.log 2>&1
echo "theirs smp=$1 $2 rc=$? $(tail -1 $out.log | cut -c1-200)"
