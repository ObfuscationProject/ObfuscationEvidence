#!/bin/bash
# Kernel build-and-test (the CI job) per profile in one kernel worktree:
#   K=<worktree> OUT=<dir> ARCHES="..." kbat.sh
set -u
TC=/home/tab/.cache/systoolchain-0.1.0/tc
declare -A T=([i386]=i386-elf [x86_64]=x86_64-elf [aarch64]=aarch64-elf [arm32]=arm-none-eabi [rv64]=riscv64-elf [rv32]=riscv32-elf [loongarch64]=loongarch64-elf [mips]=mips-elf [mips64]=mips64-elf [ppc]=powerpc-eabi)
declare -A Q=([i386]=i386 [x86_64]=x86_64 [aarch64]=aarch64 [arm32]=arm [rv64]=riscv64 [rv32]=riscv32 [loongarch64]=loongarch64 [mips]=mips [mips64]=mips64 [ppc]=ppc)
mkdir -p $OUT
cd $K
for a in ${ARCHES:-i386 x86_64 aarch64 arm32 rv64 rv32 loongarch64 mips mips64 ppc}; do
  log=$OUT/$a.log; : > $log
  step() { # name, command...
    local name=$1; shift
    for try in 1 2; do
      echo "--- $name try $try $(date +%T)" >> $log
      if "$@" >> $log 2>&1; then echo "$a $name pass${try/1/}" ; return 0; fi
    done
    echo "$a $name FAIL"; return 1
  }
  cfg=(-y -m debug -a $a --systoolchain_dir=$TC/${T[$a]} --qemu_binary=$TC/${T[$a]}/bin/qemu-system-${Q[$a]} ${EXTRA:-})
  step configure xmake f -c "${cfg[@]}" || continue
  step okernel xmake -y -b okernel || continue
  step test xmake test
  step native-probe xmake native-probe --output=$OUT/probe-$a
  step kernel-sdk xmake -y -b kernel-sdk
  step eager-fork bash -c "xmake f ${cfg[*]} --native_cow_fork=n && xmake -y -b okernel_image"
  # Leave the default configuration and SDK behind.
  xmake f -c "${cfg[@]}" >> $log 2>&1
done
