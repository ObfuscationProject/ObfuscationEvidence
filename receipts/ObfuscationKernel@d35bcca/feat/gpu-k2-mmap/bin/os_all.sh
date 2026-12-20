#!/bin/bash
# OS consumer lane at the final heads (kernel d35bcca, OS f100495): os_lane2 (x86_64 build with guests:
# qemu-distro --require-native and the seat0 gates; then arm32 and ppc builds), the module files gate on all ten
# profiles, the x86_64 -smp 4 module files gate eight times. Sequential: one OS worktree. Waits for each
# profile's kernel-sdk step in the kernel build lane.
W=/media/data1/tab-work/gpu-k2/restack96; M=$W/bin; KSUM=$W/kbuild-r1/summary.txt
K=/media/data1/Project/System/ObfuscationProject/wt/kernel-gpu-k2-mmap
export KSUM
mkdir -p $W/gate/runs
wait_sdk() { until grep -q "^$1-kernel-sdk rc=" $KSUM; do sleep 30; done; grep -q "^$1-kernel-sdk rc=0" $KSUM; }
copy_sdk() { rm -rf $W/sdk/$1; mkdir -p $W/sdk; cp -a $K/build/sdk/$1/debug $W/sdk/$1; }
GUEST=1 $M/os_lane2.sh o1 x86_64
KSDK=$W/sdk LANE=g1 $M/gate_lane.sh x86_64 g1 --require-mmap
for n in 1 2 3 4 5 6 7 8; do NOMUSL=1 KSDK=$W/sdk LANE=s$n $M/gate_lane.sh x86_64 s$n-smp4 --require-mmap --smp 4; done
$M/os_lane2.sh o2 arm32 ppc
for a in arm32 ppc i386 aarch64 rv64 rv32 loongarch64 mips mips64; do
  wait_sdk $a || { echo "$a: no kernel SDK" >> $W/gate/runs/summary.txt; continue; }
  [ -d $W/sdk/$a ] || copy_sdk $a
  KSDK=$W/sdk LANE=g1 $M/gate_lane.sh $a g1 --require-mmap
done
echo "os_all done $(date -Is)" >> $W/gate/runs/summary.txt
