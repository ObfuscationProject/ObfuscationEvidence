#!/bin/bash
# kbuild.sh <arch> [smp] [build|test|sdk] -- kernel build (MODE, default debug) of $W in $B/<arch>-<smp>-<mode>[-KTAG];
# optional xmake test or SDK export (into $W/build/sdk/<arch>/<mode>). Env: W (required), B, MODE, KTAG, KEXTRA.
: ${W:?set W to the kernel worktree}; B=${B:-/media/data1/tab-work/halt-after-udp/kb}
TC=/home/tab/.cache/systoolchain-0.1.0/tc
arch=$1; smp=${2:-1}; action=${3:-build}; mode=${MODE:-debug}
declare -A T=([i386]=i386-elf [x86_64]=x86_64-elf [aarch64]=aarch64-elf [arm32]=arm-none-eabi [rv64]=riscv64-elf [rv32]=riscv32-elf [loongarch64]=loongarch64-elf [mips]=mips-elf [mips64]=mips64-elf [ppc]=powerpc-eabi)
declare -A Q=([i386]=i386 [x86_64]=x86_64 [aarch64]=aarch64 [arm32]=arm [rv64]=riscv64 [rv32]=riscv32 [loongarch64]=loongarch64 [mips]=mips [mips64]=mips64 [ppc]=ppc)
d=$B/$arch-$smp-$mode${KTAG:+-$KTAG}; mkdir -p $d; cd $d
xmake f -P $W -c -y -m $mode -a $arch --systoolchain_dir=$TC/${T[$arch]} --qemu_binary=$TC/${T[$arch]}/bin/qemu-system-${Q[$arch]} --qemu_smp=$smp $KEXTRA > config.log 2>&1 || { cat config.log; exit 1; }
xmake -P $W -y -b okernel_image > build.log 2>&1; rc=$?
grep -q "You are working in the project directory(.*ObfuscationKernel)$" build.log && { echo "WRONG PROJECT DIR"; exit 1; }
if [ $rc -ne 0 ]; then grep -E "error" build.log | head -30; exit $rc; fi
if [ "$action" = test ]; then xmake test -P $W > test.log 2>&1; rc=$?; grep -aE "OK_SMP|OK_TEST_PASS|OK_TEST_FAIL|OK_QEMU_SMP|FAIL|error" test.log | head -20; exit $rc; fi
if [ "$action" = sdk ]; then xmake -P $W -y -b kernel-sdk > sdk.log 2>&1 || { tail -5 sdk.log; exit 1; }; echo "sdk-ok $W/build/sdk/$arch/$mode"; exit 0; fi
echo build-ok
