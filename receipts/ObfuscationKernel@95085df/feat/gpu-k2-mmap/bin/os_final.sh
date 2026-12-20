#!/bin/bash
# The module files gate at the final OS head (8a890cb): x86_64 one CPU and three times with -smp 4, then arm32 and
# ppc (their OS consumer builds included: configure, kernel-sdk-check, driver-modules, distro_image, fixture image).
W=/media/data1/tab-work/gpu-k2/mmap; M=$W/bin
KSDK=$W/sdk LANE=h1 $M/gate_lane.sh x86_64 h1 --require-mmap
for n in 1 2 3; do NOMUSL=1 KSDK=$W/sdk LANE=h$n $M/gate_lane.sh x86_64 h$n-smp4 --require-mmap --smp 4; done
KSDK=$W/sdk LANE=h1 $M/gate_lane.sh arm32 h1 --require-mmap
KSDK=$W/sdk LANE=h1 $M/gate_lane.sh ppc h1 --require-mmap
echo "os_final done $(date -Is)" >> $W/gate/runs/summary.txt
