#!/bin/bash
# Extra x86_64 -smp 4 module files gate runs at the final heads (the in-place wait signal checks need a second CPU).
W=/media/data1/tab-work/gpu-k2/signals
for i in 1 2 3 4 5; do NOMUSL=1 KSDK=$W/sdk LANE=reps $W/bin/gate_lane.sh x86_64 rep$i-smp4 --require-mmap --require-signals --smp 4; done
echo "reps done $(date -Is)" >> $W/gate/runs/summary.txt
