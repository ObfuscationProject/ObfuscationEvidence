#!/bin/bash
W=/media/data1/tab-work/desktop-apps; STC=$HOME/.cache/systoolchain-0.1.0/tc; K=/media/data1/Project/System/ObfuscationProject/wt/kernel-desktop-apps-main
T=/media/data1/Project/System/ObfuscationProject/wt/os-virtio-input-queue
export PYTHONDONTWRITEBYTECODE=1 TMPDIR=$W/tmp; OUT=$W/vi/ppc2; mkdir -p $OUT; cd $T
for btry in 1 2; do (xmake f -c -y -m debug -a ppc --systoolchain_dir=$STC/powerpc-eabi --kernel_sdk=$K/build/sdk/ppc/debug && xmake -y -b distro_image && xmake -y -b rootfs-simplefs) >> $OUT/build.log 2>&1 && break; done
for busy in 0 20000; do
  res=$(timeout 900 python3 -B scripts/test_input_burst.py --arch ppc --native-profile --qemu $STC/powerpc-eabi/bin/qemu-system-ppc --kernel build/ppc/debug/distro/kernel.bin --rootfs build/ppc/debug/rootfs.simplefs.img --busy-us $busy --timeout 600 --out $OUT/ppc-$busy-$(date +%s) 2>&1 | tail -n 1)
  echo "ppc busy_us=$busy $res" >> $OUT/summary.txt
done
