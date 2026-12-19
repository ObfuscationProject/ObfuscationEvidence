#!/bin/bash
# Control for the compositor gate: kernel main ebf06e7 (K1, ABI 94) x86_64 SDK and OS feat/gpu-k1-sdk 3037b3c,
# the same compositor build inputs and harness as os_lane2.sh. Classifies the K2 compositor gate result.
W=/media/data1/tab-work/gpu-k2; C=/media/data1/tab-work/compositor; STC=$HOME/.cache/systoolchain-0.1.0/tc
KTC=/media/data1/Project/System/ObfuscationProject/ObfuscationKernel/toolchains
OUT=$W/control-$1; mkdir -p $OUT; export PYTHONDONTWRITEBYTECODE=1 TMPDIR=$W/tmp
log=$OUT/build.log
cd $W/control-kernel && xmake f -c -y -m debug -a x86_64 --systoolchain_dir=$STC/x86_64-elf >> $log 2>&1 && xmake -y -b kernel-sdk >> $log 2>&1 || { echo "kernel sdk failed" >> $OUT/summary.txt; exit 1; }
rm -rf $W/control-sdk; cp -a build/sdk/x86_64/debug $W/control-sdk
cd $W/control-os && rm -rf $W/control-cb && python3 -B tools/build_compositor.py build --arch x86_64 --mode debug --musl-build $C/ports/musl-x86_64-debug \
  --toolchain $KTC/x86_64-elf --kernel-sdk $W/control-sdk --scanner $C/host-r4/scanner --archives $C/archives --out $W/control-cb >> $log 2>&1 &&
M=$(sha256sum $W/control-cb/manifest.json | cut -d' ' -f1) &&
xmake f -c -y -m debug -a x86_64 --systoolchain_dir=$STC/x86_64-elf --kernel_sdk=$W/control-sdk --compositor_build=$W/control-cb --compositor_manifest_sha256=$M >> $log 2>&1 &&
xmake -y -b kernel-sdk-check >> $log 2>&1 && xmake -y -b compositor-fixture-image >> $log 2>&1 && xmake -y -b rootfs-simplefs >> $log 2>&1 || { echo "os build failed" >> $OUT/summary.txt; exit 1; }
timeout 2400 python3 -B scripts/test_compositor.py --arch x86_64 --qemu $STC/x86_64-elf/bin/qemu-system-x86_64 \
  --kernel build/x86_64/debug/fixtures/compositor/distro/kernel.bin --rootfs build/x86_64/debug/rootfs.simplefs.img --out $OUT/gate > $OUT/gate.log 2>&1
echo "control compositor rc=$? $(grep -a '^PASS\|^FAIL' $OUT/gate.log | tail -1) $(date -Is)" >> $OUT/summary.txt
