#!/bin/bash
# Run one guest gate script over profiles, at most two QEMU at once.
#   GATE=test_power_actions.py OUT=power-r1 ARCHES="..." run_gate.sh [extra args]
set -u
OS=/media/data1/Project/System/ObfuscationProject/wt/os-services-complete
K=${K:-/media/data1/Project/System/ObfuscationProject/wt/kernel-main-sdk-services}
W=/media/data1/tab-work/services-complete
TC=/home/tab/.cache/systoolchain-0.1.0/tc
declare -A T=([i386]=i386-elf [x86_64]=x86_64-elf [aarch64]=aarch64-elf [arm32]=arm-none-eabi [rv64]=riscv64-elf [rv32]=riscv32-elf [loongarch64]=loongarch64-elf [mips]=mips-elf [mips64]=mips64-elf [ppc]=powerpc-eabi)
declare -A Q=([i386]=i386 [x86_64]=x86_64 [aarch64]=aarch64 [arm32]=arm [rv64]=riscv64 [rv32]=riscv32 [loongarch64]=loongarch64 [mips]=mips [mips64]=mips64 [ppc]=ppc)
ARCHES=${ARCHES:-"i386 aarch64 arm32 rv64 rv32 loongarch64 mips mips64 ppc"}
TAG=${TAG:-}
SDKARG=${SDKARG:-1}
mkdir -p $W/$OUT
one() {
  a=$1; shift
  I=$W/images/$a$TAG
  extra=()
  [ "$SDKARG" = 1 ] && extra+=(--sdk $K/build/sdk/$a/debug)
  for try in 1 2; do
    rm -rf $W/$OUT/$a
    (cd $OS/scripts && timeout 900 python3 -B $GATE --arch $a --qemu $TC/${T[$a]}/bin/qemu-system-${Q[$a]} \
      --kernel $I/kernel.bin --rootfs $I/rootfs.ext4.img "${extra[@]}" --out $W/$OUT/$a "$@") > $W/$OUT/$a.out 2>&1
    rc=$?
    echo "$a try=$try rc=$rc $(tail -1 $W/$OUT/$a.out | cut -c1-300)"
    # Retry once only on a host fault (segfault, timeout) or FAIL.
    [ $rc = 0 ] || [ $rc = 2 ] && break
  done
}
running=0
for a in $ARCHES; do
  one $a "$@" &
  running=$((running+1))
  if [ $running -ge ${PAR:-2} ]; then wait -n; running=$((running-1)); fi
done
wait
