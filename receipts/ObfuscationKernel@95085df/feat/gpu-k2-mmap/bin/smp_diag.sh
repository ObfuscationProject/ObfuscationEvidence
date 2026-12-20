#!/bin/bash
W=/media/data1/tab-work/gpu-k2/mmap
KSDK=$W/sdk LANE=d1 $W/bin/gate_lane.sh x86_64 d1-smp4 --require-mmap --smp 4
for n in 2 3; do NOMUSL=1 KSDK=$W/sdk LANE=d$n $W/bin/gate_lane.sh x86_64 d$n-smp4 --require-mmap --smp 4; done
echo "smp_diag done $(date -Is)" >> $W/gate/runs/summary.txt
