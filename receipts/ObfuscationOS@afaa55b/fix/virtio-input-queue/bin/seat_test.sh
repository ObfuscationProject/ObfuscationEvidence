#!/bin/bash
# Throwaway: a kernel with a 512-record seat0 input queue; the input burst on the old and new virtio-input drivers.
W=/media/data1/tab-work/desktop-apps; STC=$HOME/.cache/systoolchain-0.1.0/tc; K=$W/kernel-seat-test
export PYTHONDONTWRITEBYTECODE=1 TMPDIR=$W/tmp
OUT=$W/vi/seat512; mkdir -p $OUT
[ -f $K/build/sdk/x86_64/debug/manifest.json ] || (cd $K && xmake f -c -y -m debug -a x86_64 --systoolchain_dir=$STC/x86_64-elf && xmake -y -b kernel-sdk) > $OUT/sdk.log 2>&1 || { echo "sdk failed" >> $OUT/summary.txt; exit 1; }
for tree in $W/os-vi-baseline:base /media/data1/Project/System/ObfuscationProject/wt/os-virtio-input-queue:fix; do
  dir=${tree%%:*}; name=${tree##*:}
  ok=0
  for btry in 1 2 3; do
    (cd $dir && xmake f -c -y -m debug -a x86_64 --systoolchain_dir=$STC/x86_64-elf --kernel_sdk=$K/build/sdk/x86_64/debug && xmake -y -b distro_image && xmake -y -b rootfs-simplefs) >> $OUT/$name-build.log 2>&1 && { ok=1; break; }
    echo "$name build try $btry failed (host python3 crash?)" >> $OUT/summary.txt
  done
  [ $ok = 1 ] || continue
  for busy in 0 20000; do
    res=$(cd $dir && timeout 900 python3 -B scripts/test_input_burst.py --arch x86_64 --qemu $STC/x86_64-elf/bin/qemu-system-x86_64 --kernel build/x86_64/debug/distro/kernel.bin --rootfs build/x86_64/debug/rootfs.simplefs.img --busy-us $busy --out $OUT/$name-$busy-$(date +%s) 2>&1 | tail -n 1)
    echo "$name busy_us=$busy $res" >> $OUT/summary.txt
  done
done
echo done >> $OUT/summary.txt
