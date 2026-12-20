#!/bin/bash
W=/media/data1/tab-work/gpu-k2/mmap
KSDK=$W/sdk LANE=g4 $W/bin/gate_lane.sh x86_64 g4-smp4 --require-mmap --smp 4
for n in 5 6; do NOMUSL=1 KSDK=$W/sdk LANE=g$n $W/bin/gate_lane.sh x86_64 g$n-smp4 --require-mmap --smp 4; done
echo "smp_more done $(date -Is)" >> $W/gate/runs/summary.txt
