#!/bin/bash
# Reruns to classify the x86_64 seat0 gate's -smp 4 failure at the final heads.
W=/media/data1/tab-work/gpu-k2/mmap; M=$W/bin
until grep -q "os_after done" $W/gate/runs/summary.txt; do sleep 30; done
GUEST=1 $M/os_lane2.sh o3 x86_64
echo "os_after2 done $(date -Is)" >> $W/gate/runs/summary.txt
