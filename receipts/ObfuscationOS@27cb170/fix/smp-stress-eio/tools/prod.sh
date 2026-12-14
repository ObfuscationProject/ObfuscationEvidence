#!/bin/bash
# prod.sh <arch> <cpus> <tag> [--build] [runner args]: the stress runner against an OS built WITHOUT
# --native_init_acceptance (production supervision, as an ordinary OS build). --build reconfigures/rebuilds the OS.
source /media/data1/tab-work/smp-stress-eio/env.sh
TC=/home/tab/.cache/systoolchain-0.1.0/tc
declare -A T=([x86_64]=x86_64-elf [aarch64]=aarch64-elf [rv64]=riscv64-elf)
declare -A Q=([x86_64]=x86_64 [aarch64]=aarch64 [rv64]=riscv64)
arch=$1; cpus=$2; tag=$3; shift 3
mode=${MODE:-debug}
cd $OS || exit 1
if [ "$1" = --build ]; then shift
  xmake f -c -y -m $mode -a $arch --kernel_sdk=$W/build/sdk/$arch/$mode --systoolchain_dir=$TC/${T[$arch]} > $LOG/pcfg-$arch-$mode.log 2>&1 || { echo cfg-failed; exit 1; }
  (xmake -y -r -b distro_image && xmake -y -b rootfs-stage) > $LOG/pbuild-$arch-$mode.log 2>&1 || { echo build-failed; tail -5 $LOG/pbuild-$arch-$mode.log; exit 1; }
fi
musl=/home/tab/.cache/smp-scaling/musl/musl-$arch-$mode
probe=$LOG/probe-smp_stress-$arch-$mode
if [ ! -f "$probe/manifest.json" ]; then
  python3 -B tools/build_musl_probe.py --arch $arch --musl-build $musl --toolchain $TC/${T[$arch]} --source tests/musl/smp_stress.c --linker-script tests/musl/bootstrap.ld --out $probe > $probe.log 2>&1 || { echo probe-failed; exit 1; }
fi
out=$LOG/prod-$arch-$cpus-$mode-$tag; rm -rf $out
PYTHONDONTWRITEBYTECODE=1 timeout 1800 python3 -B scripts/test_smp_stress.py --arch $arch --mode $mode --smp $cpus \
  --qemu ${QEMU_BIN:-$TC/${T[$arch]}/bin/qemu-system-${Q[$arch]}} --kernel build/$arch/$mode/distro/kernel.bin \
  --kernel-sdk $W/build/sdk/$arch/$mode --rootfs-tree build/$arch/$mode/rootfs --probe $probe/bootstrap.elf \
  --musl-build $musl --out $out "$@" > $out.log 2>&1
rc=$?
echo "prod $arch smp=$cpus $mode $tag rc=$rc $(tail -1 $out.log | cut -c1-200)"
grep -a "DBG_\|SMP_STRESS_FAIL\|OK_STORAGE" $out/serial.log 2>/dev/null | head -20
exit $rc
