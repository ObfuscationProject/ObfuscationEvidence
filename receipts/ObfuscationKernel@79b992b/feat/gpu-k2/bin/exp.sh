#!/bin/bash
# Experiment: kernel 130bc27 + diagnostics (exp-kernel) x86_64 SDK, OS 3fc702b (exp-os), seat0 gate -smp 4.
W=/media/data1/tab-work/gpu-k2; STC=$HOME/.cache/systoolchain-0.1.0/tc; OUT=$W/exp-$1; mkdir -p $OUT
export PYTHONDONTWRITEBYTECODE=1 TMPDIR=$W/tmp
cd $W/exp-kernel && xmake f -c -y -m debug -a x86_64 --systoolchain_dir=$STC/x86_64-elf > $OUT/k.log 2>&1 && xmake -y -b kernel-sdk >> $OUT/k.log 2>&1 || { echo ksdk-fail >> $OUT/summary.txt; exit 1; }
rm -rf $W/exp-sdk && cp -a build/sdk/x86_64/debug $W/exp-sdk
cd $W/exp-os && xmake f -c -y -m debug -a x86_64 --systoolchain_dir=$STC/x86_64-elf --kernel_sdk=$W/exp-sdk > $OUT/o.log 2>&1 && xmake -y -b kernel-sdk-check >> $OUT/o.log 2>&1 && xmake -y -b driver-modules >> $OUT/o.log 2>&1 && xmake -y -b distro_image >> $OUT/o.log 2>&1 && xmake -y -b rootfs-simplefs >> $OUT/o.log 2>&1 || { echo os-fail >> $OUT/summary.txt; exit 1; }
timeout 1800 python3 -B scripts/test_display_input.py --arch x86_64 --qemu $STC/x86_64-elf/bin/qemu-system-x86_64 --kernel build/x86_64/debug/distro/kernel.bin --rootfs build/x86_64/debug/rootfs.simplefs.img --smp ${SMP:-4} --out $OUT/gate > $OUT/gate.log 2>&1
echo "gate rc=$? $(grep -a '^PASS\|^FAIL' $OUT/gate.log | tail -1)" >> $OUT/summary.txt
grep -a "OK_MODULE_FILES\|OK_SMP_KERNEL_VIOLATION\|OK_SMP_MODULE_FILES" $OUT/gate/serial.log | sort | uniq -c | cut -c1-260 >> $OUT/summary.txt
