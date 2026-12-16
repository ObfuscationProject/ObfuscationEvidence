#!/bin/bash
# After the OS CI lanes: rerun the x86_64 restack shared-musl lane (main OS worktree, kernel 1423d77 SDK), then the
# kernel fast-lane xmake test at a59ac48 in k2. One QEMU at a time.
export TMPDIR=/media/data1/tab-work/shared-musl-loader/tmp
S=/media/data1/tab-work/shared-musl-loader; TC=/home/tab/.cache/systoolchain-0.1.0/tc
until grep -q "^done" $S/r2/ci-os/summary.txt 2>/dev/null; do sleep 30; done
O=/media/data1/Project/System/ObfuscationProject/wt/os-shared-musl-loader TESTS=$S/r2/tests $S/bin/osrun.sh x86_64 r2b > $S/r2/logs/osrun-x86_64-r2b.txt 2>&1
echo "lane=A2 $(head -1 $S/r2/logs/osrun-x86_64-r2b.txt) $(grep -a '\[shared-musl\] x86_64: \(pass\|fail\) ' $S/r2/logs/osrun-x86_64-r2b.txt | tail -1)" >> $S/r2/os-summary.txt
declare -A T=([x86_64]=x86_64-elf [arm32]=arm-none-eabi [ppc]=powerpc-eabi)
cd $S/k2; mkdir -p $S/r3/kernel
echo "start $(date -Is) kernel=$(git rev-parse --short HEAD)" >> $S/r3/kernel/summary.txt
for a in x86_64 arm32 ppc; do L=$S/r3/kernel/$a.log
  for step in "xmake f -c -y -m debug -a $a --systoolchain_dir=$TC/${T[$a]}" "xmake -y -b okernel" "xmake test"; do
    echo "### $step" >> $L; $step >> $L 2>&1 && continue
    echo "### RERUN" >> $L; echo "$(date -Is) k2 $a rerun: $step" >> $S/r3/kernel/reruns.txt; $step >> $L 2>&1 || { echo "$a FAIL $step" >> $S/r3/kernel/summary.txt; continue 2; }
  done
  echo "$a ok $(sed 's/\x1b\[[0-9;]*m//g' $L | grep -o '[0-9]*% tests passed.*' | tail -1)" >> $S/r3/kernel/summary.txt
done
echo "done $(date -Is)" >> $S/r3/kernel/summary.txt
