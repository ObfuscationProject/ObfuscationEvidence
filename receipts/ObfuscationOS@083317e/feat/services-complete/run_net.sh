#!/bin/bash
# Supervised netd gate over built fixtures, at most two QEMU at once.
set -u
OS=/media/data1/Project/System/ObfuscationProject/wt/os-services-complete
W=/media/data1/tab-work/services-complete
TC=/home/tab/.cache/systoolchain-0.1.0/tc
declare -A T=([i386]=i386-elf [x86_64]=x86_64-elf [aarch64]=aarch64-elf [arm32]=arm-none-eabi [rv64]=riscv64-elf [rv32]=riscv32-elf [loongarch64]=loongarch64-elf [mips]=mips-elf [mips64]=mips64-elf [ppc]=powerpc-eabi)
declare -A Q=([i386]=i386 [x86_64]=x86_64 [aarch64]=aarch64 [arm32]=arm [rv64]=riscv64 [rv32]=riscv32 [loongarch64]=loongarch64 [mips]=mips [mips64]=mips64 [ppc]=ppc)
mkdir -p $W/$OUT
one() {
  a=$1; N=$W/netfix/$a
  [ -f $N/kernel.bin ] || { echo "$a missing-fixture"; return; }
  for try in 1 2; do
    rm -rf $W/$OUT/$a
    (cd $OS/scripts && timeout 1200 python3 -B test_net_services.py --arch $a --qemu $TC/${T[$a]}/bin/qemu-system-${Q[$a]} \
      --kernel $N/kernel.bin --package $N/package --rootfs $N/rootfs.simplefs.img --require-dhcp --supervised --output $W/$OUT/$a) > $W/$OUT/$a.out 2>&1
    rc=$?
    echo "$a try=$try rc=$rc $(grep 'verdict=' $W/$OUT/$a.out | tail -1)"
    [ $rc = 0 ] && break
  done
}
running=0
for a in ${ARCHES:-x86_64 i386 aarch64 arm32 rv64 rv32 loongarch64 mips mips64 ppc}; do
  one $a &
  running=$((running+1)); if [ $running -ge 2 ]; then wait -n; running=$((running-1)); fi
done
wait
