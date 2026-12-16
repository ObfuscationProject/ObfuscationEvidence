#!/bin/bash
# kci.sh <arch...>: the kernel CI build-and-test lane per profile (configure, okernel, xmake test, native-probe,
# kernel-sdk, then the native_cow_fork=n image), SysToolchain 0.1.0. Each step reruns once on failure (host crashes).
export TMPDIR=/media/data1/tab-work/shared-musl-loader/tmp
S=/media/data1/tab-work/shared-musl-loader; R=$S/r2; mkdir -p $R/logs
K=/media/data1/Project/System/ObfuscationProject/wt/kernel-shared-loader-support
STC=/home/tab/.cache/systoolchain-0.1.0/tc
declare -A T=([i386]=i386-elf [x86_64]=x86_64-elf [aarch64]=aarch64-elf [arm32]=arm-none-eabi [rv64]=riscv64-elf [rv32]=riscv32-elf [loongarch64]=loongarch64-elf [mips]=mips-elf [mips64]=mips64-elf [ppc]=powerpc-eabi)
cd $K
echo "start $(date -Is) kernel=$(git rev-parse --short HEAD) dirty=$(git status --porcelain --untracked-files=no | wc -l)" >> $R/kernel-summary.txt
for a in "$@"; do
  log=$R/logs/kernel-$a.log; : > $log; rc=0
  for step in "xmake f -c -y -m debug -a $a --systoolchain_dir=$STC/${T[$a]}" "xmake -y -b okernel" "xmake test" \
              "xmake native-probe --output=build/native-probe" "xmake -y -b kernel-sdk" \
              "xmake f -y -m debug -a $a --systoolchain_dir=$STC/${T[$a]} --native_cow_fork=n" "xmake -y -b okernel_image"; do
    echo "### $step" >> $log
    $step >> $log 2>&1 && continue
    echo "### RERUN $step" >> $log; echo "$(date -Is) kernel $a rerun: $step" >> $R/reruns.txt
    $step >> $log 2>&1 || { rc=1; echo "$a FAIL step='$step'" >> $R/kernel-summary.txt; break; }
  done
  tests=$(sed 's/\x1b\[[0-9;]*m//g' $log | grep -o "[0-9]*% tests passed.*" | tail -1)
  probe=$(sed 's/\x1b\[[0-9;]*m//g' $log | grep -aE "native-probe|PASS" | tail -1 | cut -c1-140)
  [ $rc = 0 ] && echo "$a ok abi=$(grep -o '"abi_version": [0-9]*' build/sdk/$a/debug/manifest.json) $tests | $probe" >> $R/kernel-summary.txt
  echo $rc > $R/logs/kernel-$a.done
done
echo "done $(date -Is)" >> $R/kernel-summary.txt
