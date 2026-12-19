#!/bin/bash
# Development loop: configure, okernel, xmake test for each profile given; markers to quick-$RUN/summary.txt.
K=/media/data1/Project/System/ObfuscationProject/wt/kernel-gpu-k2
W=/media/data1/tab-work/gpu-k2
STC=$HOME/.cache/systoolchain-0.1.0/tc
OUT=$W/quick-$1; mkdir -p $OUT; shift
declare -A T=([i386]=i386-elf [x86_64]=x86_64-elf [aarch64]=aarch64-elf [arm32]=arm-none-eabi [rv64]=riscv64-elf [rv32]=riscv32-elf [loongarch64]=loongarch64-elf [mips]=mips-elf [mips64]=mips64-elf [ppc]=powerpc-eabi)
cd $K; export PYTHONDONTWRITEBYTECODE=1 TMPDIR=$W/tmp
for a in "$@"; do
  for try in 1 2 3; do
    xmake f -c -y -m debug -a $a --systoolchain_dir=$STC/${T[$a]} > $OUT/$a-configure.log 2>&1 && \
    timeout 3000 xmake -y -b okernel > $OUT/$a-okernel.log 2>&1; brc=$?
    if [ $brc -ne 0 ] && grep -aq "internal compiler error\|Segmentation fault\|signal 11" $OUT/$a-okernel.log; then echo "$a build host-crash try $try" >> $OUT/summary.txt; continue; fi
    break
  done
  if [ $brc -ne 0 ]; then echo "$a build FAIL" >> $OUT/summary.txt; grep -a "error" $OUT/$a-okernel.log | head -5 >> $OUT/summary.txt; continue; fi
  for try in 1 2 3; do
    timeout 1200 xmake test > $OUT/$a-test.log 2>&1; trc=$?
    if [ $trc -ne 0 ] && grep -aq "SIGSEGV\|SIGBUS\|Segmentation fault\|signal 11\|dumped core" $OUT/$a-test.log; then echo "$a test host-crash try $try" >> $OUT/summary.txt; continue; fi
    break
  done
  echo "$a test rc=$trc" >> $OUT/summary.txt
  grep -a "OK_MODULE_FILES\|OK_MODULE_MAPPINGS\|OK_MODULE_TASKS\|OK_MODULE_SERVICES\|OK_TEST_FAIL\|KERNEL_FAULT\|debug kernel " $OUT/$a-test.log | head -8 >> $OUT/summary.txt
done
echo done >> $OUT/summary.txt
