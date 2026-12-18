#!/bin/bash
# Burst gate on already-built x86_64 images of the baseline and fixed trees, several client pacings.
W=/media/data1/tab-work/desktop-apps; STC=$HOME/.cache/systoolchain-0.1.0/tc
export PYTHONDONTWRITEBYTECODE=1 TMPDIR=$W/tmp
OUT=$W/vi/sweep; mkdir -p $OUT
for busy in ${BUSY:-0 2000 5000}; do
  for tree in os-vi-baseline:base /media/data1/Project/System/ObfuscationProject/wt/os-virtio-input-queue:fix; do
    dir=${tree%%:*}; name=${tree##*:}; [ -d $dir ] || dir=$W/$dir
    res=$(cd $dir && timeout 900 python3 -B scripts/test_input_burst.py --arch x86_64 --qemu $STC/x86_64-elf/bin/qemu-system-x86_64 --kernel build/x86_64/debug/distro/kernel.bin --rootfs build/x86_64/debug/rootfs.simplefs.img --busy-us $busy --out $OUT/$name-$busy-$(date +%s) 2>&1 | tail -n 1)
    echo "$name busy_us=$busy $res" >> $OUT/summary.txt
  done
done
