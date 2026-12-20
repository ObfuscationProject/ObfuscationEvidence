#!/bin/bash
# OS consumer lane at the final heads: os_lane2 (x86_64 with guests, then arm32 and ppc builds) and the module
# files gate on every profile whose kernel SDK the build lane exported (x86_64 also with -smp 4). Sequential:
# one OS worktree. Waits for each profile's kernel-sdk step in the kernel build lane.
W=/media/data1/tab-work/gpu-k2/signals; M=$W/bin; KSUM=$W/kbuild-r1/summary.txt
K=/media/data1/Project/System/ObfuscationProject/wt/kernel-gpu-k2-signals
export KSUM
wait_sdk() { until grep -q "^$1-kernel-sdk rc=" $KSUM; do sleep 30; done; grep -q "^$1-kernel-sdk rc=0" $KSUM; }
copy_sdk() { rm -rf $W/sdk/$1; mkdir -p $W/sdk; cp -a $K/build/sdk/$1/debug $W/sdk/$1; }
GUEST=1 $M/os_lane2.sh o1 x86_64
KSDK=$W/sdk LANE=g1 $M/gate_lane.sh x86_64 g1 --require-mmap --require-signals
NOMUSL=1 KSDK=$W/sdk LANE=g1s $M/gate_lane.sh x86_64 g1-smp4 --require-mmap --require-signals --smp 4
$M/os_lane2.sh o2 arm32 ppc
for a in arm32 ppc i386 aarch64 rv64 rv32 loongarch64 mips mips64; do
  wait_sdk $a || { echo "$a: no kernel SDK" >> $W/gate/runs/summary.txt; continue; }
  # os_lane2 copied arm32/ppc already; the others are copied here (the build lane is past them).
  [ -d $W/sdk/$a ] || copy_sdk $a
  KSDK=$W/sdk LANE=g1 $M/gate_lane.sh $a g1 --require-mmap --require-signals
done
# In-place wait signals on the other SMP profiles (-smp 2).
for a in aarch64 rv64; do NOMUSL=1 KSDK=$W/sdk LANE=g1s $M/gate_lane.sh $a g1-smp2 --require-mmap --require-signals --smp 2; done
echo "os_all done $(date -Is)" >> $W/gate/runs/summary.txt
