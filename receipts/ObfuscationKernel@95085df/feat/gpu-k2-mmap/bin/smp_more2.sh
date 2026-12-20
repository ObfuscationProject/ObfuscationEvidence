#!/bin/bash
W=/media/data1/tab-work/gpu-k2/mmap
until grep -q "os_final done" $W/gate/runs/summary.txt; do sleep 15; done
KSDK=$W/sdk LANE=i1 $W/bin/gate_lane.sh x86_64 i1-smp4 --require-mmap --smp 4
for n in 2 3 4 5; do NOMUSL=1 KSDK=$W/sdk LANE=i$n $W/bin/gate_lane.sh x86_64 i$n-smp4 --require-mmap --smp 4; done
echo "smp_more2 done $(date -Is)" >> $W/gate/runs/summary.txt
