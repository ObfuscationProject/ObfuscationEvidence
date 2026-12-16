#!/bin/bash
# lane.sh: ten-profile CI build-and-test lane of $W (debug, one vCPU), one profile at a time (the OS lanes use the other QEMU):
# kbuild <arch> 1 test (configure, okernel_image, xmake test), xmake native-probe, kbuild sdk
# (kernel-sdk into $W/build/sdk/<arch>/debug), then the eager fork fallback image (--native_cow_fork=n).
# A step that fails with a host crash signature (SIGSEGV, ICE) is rerun once and noted in crashes-r2.txt.
export W=/media/data1/Project/System/ObfuscationProject/wt/kernel-scheduler-processes-lock
S=/media/data1/tab-work/halt-after-udp; export B=$S/kb2; R=$S/lane2.txt; K=$S/kbuild.sh
TC=/home/tab/.cache/systoolchain-0.1.0/tc
declare -A T=([i386]=i386-elf [x86_64]=x86_64-elf [aarch64]=aarch64-elf [arm32]=arm-none-eabi [rv64]=riscv64-elf [rv32]=riscv32-elf [loongarch64]=loongarch64-elf [mips]=mips-elf [mips64]=mips64-elf [ppc]=powerpc-eabi)
crashy() { grep -aqE "returncode=-11|Segmentation fault|internal compiler error|SIGSEGV|core dumped" "$@" 2>/dev/null; }
lane() {
  a=$1; d=$B/$a-1-debug-lane
  for try in 1 2; do
    KTAG=lane $K $a 1 test > $S/lane2-$a-test.out 2>&1; rc=$?
    [ $rc -ne 0 ] && [ $try = 1 ] && crashy $d/test.log $d/build.log $S/lane2-$a-test.out && { echo "$(date -Is) host-crash test $a -> rerun" >> $S/crashes-r2.txt; continue; }
    break
  done
  t="test rc=$rc $(grep -ao 'OK_TEST_PASS arch=[a-z0-9_]*\|OK_TEST_FAIL[^ ]*' $d/test.log 2>/dev/null | tail -1)"
  for try in 1 2; do
    rm -rf $d/native-probe; (cd $d && xmake native-probe -P $W --output=$d/native-probe > $d/probe.log 2>&1); prc=$?
    [ $prc -ne 0 ] && [ $try = 1 ] && crashy $d/probe.log && { echo "$(date -Is) host-crash probe $a -> rerun" >> $S/crashes-r2.txt; continue; }
    break
  done
  p="probe rc=$prc $(grep -aoE 'scope=hardware[^\r]*(PASS|pass)[^\r]{0,40}|no QEMU execution probe' $d/probe.log | tail -1 | cut -c1-90)"
  for try in 1 2; do KTAG=lane $K $a 1 sdk > $S/lane2-$a-sdk.out 2>&1; src=$?; [ $src -eq 0 ] && break; [ $try = 1 ] && echo "$(date -Is) sdk retry $a rc=$src" >> $S/crashes-r2.txt; done
  f=$B/$a-1-debug-eager; mkdir -p $f
  for try in 1 2; do
    (cd $f && xmake f -P $W -c -y -m debug -a $a --systoolchain_dir=$TC/${T[$a]} --native_cow_fork=n > config.log 2>&1 && xmake -P $W -y -b okernel_image > build.log 2>&1); frc=$?
    [ $frc -eq 0 ] && break; [ $try = 1 ] && echo "$(date -Is) eager retry $a rc=$frc" >> $S/crashes-r2.txt
  done
  echo "$a $t | $p | sdk rc=$src | eager rc=$frc" >> $R
}
: > $R; echo "start $(date -Is) kernel=$(git -C $W rev-parse --short HEAD)" >> $R
set -- ${ARCHES:-i386 x86_64 aarch64 arm32 rv64 rv32 loongarch64 mips mips64 ppc}
for a in "$@"; do lane $a; done
echo "done $(date -Is)" >> $R
