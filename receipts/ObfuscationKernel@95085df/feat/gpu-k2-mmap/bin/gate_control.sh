#!/bin/bash
# usage: lane.sh ARCH [gate-run-label [extra gate args...]]
# Builds the musl probe, configures the OS worktree against the copied SDK, builds
# kernel-sdk-check, driver-modules, distro_image, module-files-fixture-image and rootfs-simplefs;
# with a label also runs scripts/test_module_files.py. Host crashes get up to 3 tries.
set -u
a=$1; label=${2:-}; shift; [ $# -gt 0 ] && shift
O=/media/data1/tab-work/gpu-k2/mmap/os-control
G=/media/data1/tab-work/gpu-k2/mmap/gate
STC=$HOME/.cache/systoolchain-0.1.0/tc
KTC=/media/data1/Project/System/ObfuscationProject/ObfuscationKernel/toolchains
declare -A T=([i386]=i386-elf [x86_64]=x86_64-elf [aarch64]=aarch64-elf [arm32]=arm-none-eabi [rv64]=riscv64-elf [rv32]=riscv32-elf [loongarch64]=loongarch64-elf [mips]=mips-elf [mips64]=mips64-elf [ppc]=powerpc-eabi)
declare -A Q=([i386]=qemu-system-i386 [x86_64]=qemu-system-x86_64 [aarch64]=qemu-system-aarch64 [arm32]=qemu-system-arm [rv64]=qemu-system-riscv64 [rv32]=qemu-system-riscv32 [loongarch64]=qemu-system-loongarch64 [mips]=qemu-system-mips [mips64]=qemu-system-mips64 [ppc]=qemu-system-ppc)
export PYTHONDONTWRITEBYTECODE=1 TMPDIR=$G/tmp
cd $O
mkdir -p $G/logs $G/runs; log=$G/control/$a-${LANE:-lane}.log; touch $log
crashed() { grep -aq "failed(-1)\|dumped core\|Segmentation fault\|SIGSEGV\|SIGBUS\|internal compiler error\|signal 11" "$1"; }
build() { local rc; for try in 1 2 3; do local mark=$(wc -l < $log); echo "\$ $* (try $try) $(date -Is)" >> $log; timeout 3600 "$@" >> $log 2>&1; rc=$?; [ $rc -eq 0 ] && return 0
  tail -n +$mark $log | crashed /dev/stdin || return $rc; echo "RERUN after host crash (try $try rc=$rc)" >> $log; done; return $rc; }
pc=(); [ $a = ppc ] && pc=(--ppc-clang=/usr/lib/llvm-18/bin/clang)
if [ "${NOMUSL:-0}" != 1 ]; then
  rm -rf $G/musl-probe-control/$a
  build xmake module-files-musl-probe --arch=$a --musl-build=/media/data1/tab-work/compositor/ports/musl-$a-debug --toolchain=$KTC/${T[$a]} "${pc[@]}" --out=$G/musl-probe-control/$a || { echo "$a musl-probe FAILED" | tee -a $log; exit 1; }
fi
M=$(sha256sum $G/musl-probe-control/$a/manifest.json | cut -d' ' -f1)
build xmake f -c -y -m debug -a $a --systoolchain_dir=$STC/${T[$a]} --kernel_sdk=${KSDK:-$G/sdk}/$a --module_files_musl_probe=$G/musl-probe-control/$a --module_files_musl_probe_manifest_sha256=$M &&
build xmake -y -b kernel-sdk-check && build xmake -y -b driver-modules && build xmake -y -b distro_image &&
build xmake -y -b module-files-fixture-image && build xmake -y -b rootfs-simplefs; rc=$?
echo "$a build=$rc $(date -Is)" | tee -a $log
[ $rc -eq 0 ] || exit $rc
[ -n "$label" ] || exit 0
np=(); [ $a = ppc ] && np=(--native-profile)
for try in 1 2 3; do
  out=$G/control/$a-$label-$try; rm -rf $out
  timeout 1800 python3 -B scripts/test_module_files.py --arch $a --qemu $STC/${T[$a]}/bin/${Q[$a]} \
    --kernel build/$a/debug/fixtures/module-files/distro/kernel.bin --rootfs build/$a/debug/rootfs.simplefs.img "${np[@]}" --out $out "$@" > $out.log 2>&1; grc=$?
  hc=no; grep -aq "Segmentation fault\|SIGSEGV\|SIGBUS\|dumped core" $out.log $out/serial.log 2>/dev/null && hc=yes
  echo "$a-$label try=$try rc=$grc host_crash=$hc $(tail -1 $out.log)" | tee -a $G/control/summary.txt
  [ $grc -eq 0 ] && exit 0; [ $hc = yes ] || exit $grc
done
