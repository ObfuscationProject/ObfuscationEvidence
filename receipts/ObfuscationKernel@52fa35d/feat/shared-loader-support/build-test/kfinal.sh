#!/bin/bash
# kfinal.sh: from the committed kernel HEAD, per profile: configure, build okernel, export the SDK; on the fast
# lane (x86_64, arm32, ppc) also xmake test. Each step reruns once on failure (host crashes), noted.
export TMPDIR=/media/data1/tab-work/shared-musl-loader/tmp
S=/media/data1/tab-work/shared-musl-loader; F=$S/final; mkdir -p $F/logs
K=/media/data1/Project/System/ObfuscationProject/wt/kernel-shared-loader-support
TC=/home/tab/.cache/systoolchain-0.1.0/tc
declare -A T=([i386]=i386-elf [x86_64]=x86_64-elf [aarch64]=aarch64-elf [arm32]=arm-none-eabi [rv64]=riscv64-elf [rv32]=riscv32-elf [loongarch64]=loongarch64-elf [mips]=mips-elf [mips64]=mips64-elf [ppc]=powerpc-eabi)
cd $K
echo "start $(date -Is) kernel=$(git rev-parse --short HEAD) dirty=$(git status --porcelain --untracked-files=no | wc -l)" >> $F/kernel-summary.txt
for a in ${@:-x86_64 arm32 ppc i386 aarch64 rv64 rv32 loongarch64 mips mips64}; do
  L=$F/logs/kernel-$a.log; : > $L; rc=0
  steps=("xmake f -c -y -m debug -a $a --systoolchain_dir=$TC/${T[$a]}" "xmake -y -b okernel")
  case $a in x86_64|arm32|ppc) steps+=("xmake test");; esac
  steps+=("xmake -y -b kernel-sdk")
  for step in "${steps[@]}"; do
    echo "### $step" >> $L; $step >> $L 2>&1 && continue
    echo "### RERUN $step" >> $L; echo "$(date -Is) kernel $a rerun: $step" >> $S/logs/reruns.txt
    $step >> $L 2>&1 || { rc=1; echo "$a FAIL $step" >> $F/kernel-summary.txt; break; }
  done
  tests=$(sed 's/\x1b\[[0-9;]*m//g' $L | grep -o "[0-9]*% tests passed.*" | tail -1)
  [ $rc = 0 ] && echo "$a ok abi=$(grep -o '"abi_version": [0-9]*' build/sdk/$a/debug/manifest.json) $tests" >> $F/kernel-summary.txt
  echo "$a" > $F/logs/kernel-$a.done
done
echo "done $(date -Is)" >> $F/kernel-summary.txt
