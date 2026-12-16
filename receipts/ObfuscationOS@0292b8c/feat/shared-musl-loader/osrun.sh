#!/bin/bash
# osrun.sh <arch> <tag> [toolchain-dir]: configure the OS worktree against the paired kernel SDK and the
# shared musl tests build, build distro_image + rootfs-ext4, run qemu-distro and shared-musl-test.
# Each step reruns once on failure (host python/QEMU crashes), noted in logs/reruns.txt.
export TMPDIR=/media/data1/tab-work/shared-musl-loader/tmp
S=/media/data1/tab-work/shared-musl-loader
O=${O:-/media/data1/Project/System/ObfuscationProject/wt/os-shared-musl-loader}
K=${K:-/media/data1/Project/System/ObfuscationProject/wt/kernel-shared-loader-support}
STC=/home/tab/.cache/systoolchain-0.1.0/tc
declare -A T=([i386]=i386-elf [x86_64]=x86_64-elf [aarch64]=aarch64-elf [arm32]=arm-none-eabi [rv64]=riscv64-elf [rv32]=riscv32-elf [loongarch64]=loongarch64-elf [mips]=mips-elf [mips64]=mips64-elf [ppc]=powerpc-eabi)
a=$1; tag=$2; tc=${3:-$STC/${T[$a]}}
B=${TESTS:-$S/tests}/$a-debug; L=$S/logs/os-$a-$tag.log; R=$S/runs/$a-$tag
mkdir -p $S/runs; rm -rf $R; : > $L
cd $O
step() { echo "### $*" >> $L; "$@" >> $L 2>&1 && return 0
         echo "$(date -Is) $a $tag rerun: $*" >> $S/logs/reruns.txt; echo "### RERUN $*" >> $L; "$@" >> $L 2>&1; }
rc=0
step xmake f -c -y -m debug -a $a --systoolchain_dir=$tc --kernel_sdk=$K/build/sdk/$a/debug \
      --shared_musl_build=$B --shared_musl_manifest_sha256=$(sha256sum $B/manifest.json | cut -d' ' -f1) &&
step xmake -y -b distro_image && step xmake -y -b rootfs-ext4 &&
step xmake qemu-distro --fs=ext4 --require-native --timeout=300 || rc=1
if [ $rc = 0 ]; then
  echo "### shared-musl-test" >> $L; xmake shared-musl-test --out=$R --timeout=${TIMEOUT:-300} >> $L 2>&1; rc=$?
  # Rerun once when the guest never reached a check (host crash, boot-time host I/O stall), noted.
  if [ $rc != 0 ] && { ! grep -aq "\[shared-musl\] $a: fail" $L || grep -q '"checks": {}' $R/result.json 2>/dev/null; }; then
    grep -a "OK_STORAGE_HOUSEKEEPING failed\|OK_TEST_FAIL" $R/serial.log 2>/dev/null | head -2 >> $S/logs/reruns.txt
    echo "$(date -Is) $a $tag rerun: shared-musl-test" >> $S/logs/reruns.txt; rm -rf $R
    xmake shared-musl-test --out=$R --timeout=${TIMEOUT:-300} >> $L 2>&1; rc=$?; fi
fi
echo "osrun $a $tag rc=$rc"; grep -a "\[shared-musl\]\|error:" $L | tail -4; exit $rc
