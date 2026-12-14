#!/bin/bash
# control.sh: negative control. OS main f0ac25f (5 s request deadline) as a production image on the clean kernel SDK,
# x86_64, one vCPU, under the same injected 6 s host flush stalls. Then the ten-profile kernel test.
source /media/data1/tab-work/smp-stress-eio/env.sh
S=/media/data1/tab-work/smp-stress-eio; TC=/home/tab/.cache/systoolchain-0.1.0/tc
until grep -q "^done" $S/matrix.txt; do sleep 30; done
cd $S/os-main
# The matrix ended on rv64: re-export the x86_64 SDK it overwrote? No: SDKs are per arch under $W/build/sdk/<arch>.
xmake f -c -y -m debug -a x86_64 --kernel_sdk=$W/build/sdk/x86_64/debug --systoolchain_dir=$TC/x86_64-elf > $LOG/control-cfg.log 2>&1 &&
(xmake -y -r -b distro_image && xmake -y -b rootfs-stage) > $LOG/control-build.log 2>&1 || { echo "control build-failed" >> $S/matrix.txt; }
out=$LOG/control-x86_64-1; rm -rf $out; log=$LOG/stall-control.txt; rm -f $log
LD_PRELOAD= STALL_EVERY=150 STALL_MS=6000 STALL_LOG=$log PYTHONDONTWRITEBYTECODE=1 timeout 1800 python3 -B scripts/test_smp_stress.py \
  --arch x86_64 --mode debug --smp 1 --qemu $S/shim/qemu-stall-x86_64 --kernel build/x86_64/debug/distro/kernel.bin \
  --kernel-sdk $W/build/sdk/x86_64/debug --rootfs-tree build/x86_64/debug/rootfs --probe $LOG/probe-smp_stress-x86_64-debug/bootstrap.elf \
  --musl-build /home/tab/.cache/smp-scaling/musl/musl-x86_64-debug --out $out > $out.log 2>&1
echo "control x86_64 smp=1 os=f0ac25f rc=$? stalls=$(wc -l < $log) $(tail -1 $out.log | cut -c1-200)" >> $S/matrix.txt
exec $S/ktest.sh
