#!/bin/bash
W=/media/data1/tab-work/gpu-k2/mmap; M=$W/bin
until grep -q "os_all done" $W/gate/runs/summary.txt; do sleep 30; done
KSDK=$W/sdk LANE=g1 $M/gate_lane.sh arm32 g1 --require-mmap
# x86_64 with four CPUs again: classify the first -smp 4 run's scm_rights failure.
cp -a $W/sdk/x86_64 $W/sdk-x86_64-keep 2>/dev/null
NOMUSL=1 KSDK=$W/sdk LANE=g2s $M/gate_lane.sh x86_64 g2-smp4 --require-mmap --smp 4
NOMUSL=1 KSDK=$W/sdk LANE=g3s $M/gate_lane.sh x86_64 g3-smp4 --require-mmap --smp 4
echo "os_after done $(date -Is)" >> $W/gate/runs/summary.txt
