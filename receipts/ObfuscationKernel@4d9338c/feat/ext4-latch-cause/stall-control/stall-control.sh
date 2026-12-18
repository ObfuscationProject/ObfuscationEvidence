#!/bin/bash
# Negative control with the latch diagnostic: OS fix/mkfs-e2fsprogs (ABI 86, 5 s virtio request deadline) as a
# production image on the feat/ext4-latch-cause kernel SDK, x86_64, one vCPU, 6 s stalls every 150th host flush.
K=/media/data1/Project/System/ObfuscationProject/wt/kernel-ext4-latch-cause
O=/media/data1/Project/System/ObfuscationProject/wt/os-abi86check-ext4-latch-cause
S=/media/data1/tab-work/ext4-latch-cause; LOG=$S/logs; export TMPDIR=$S/tmp
TC=/home/tab/.cache/systoolchain-0.1.0/tc
SHIM=/media/data1/tab-work/smp-stress-eio/shim/qemu-stall-x86_64
musl=/home/tab/.cache/smp-scaling/musl/musl-x86_64-debug
cd $O || exit 1
xmake f -c -y -m debug -a x86_64 --kernel_sdk=$K/build/sdk/x86_64/debug --systoolchain_dir=$TC/x86_64-elf > $LOG/cfg.log 2>&1 &&
(xmake -y -r -b distro_image && xmake -y -b rootfs-stage) > $LOG/build.log 2>&1 || { echo build-failed; exit 1; }
probe=$LOG/probe-smp_stress-x86_64-debug
[ -f "$probe/manifest.json" ] || python3 -B tools/build_musl_probe.py --arch x86_64 --musl-build $musl --toolchain $TC/x86_64-elf --source tests/musl/smp_stress.c \
  --linker-script tests/musl/bootstrap.ld --out $probe > $probe.log 2>&1 || { echo probe-failed; exit 1; }
out=$LOG/control-x86_64-1; rm -rf $out; log=$LOG/stall-control.txt; rm -f $log
STALL_EVERY=150 STALL_MS=6000 STALL_LOG=$log PYTHONDONTWRITEBYTECODE=1 timeout 1800 python3 -B scripts/test_smp_stress.py \
  --arch x86_64 --mode debug --smp 1 --qemu $SHIM --kernel build/x86_64/debug/distro/kernel.bin \
  --kernel-sdk $K/build/sdk/x86_64/debug --rootfs-tree build/x86_64/debug/rootfs --probe $probe/bootstrap.elf \
  --musl-build $musl --out $out > $out.log 2>&1
echo "control rc=$? stalls=$(wc -l < $log 2>/dev/null)"
tail -3 $out.log
grep -a "OK_EXT4_LATCH\|SMP_STRESS_FAIL\|SMP_STRESS_PASS" $out/serial.log | head
