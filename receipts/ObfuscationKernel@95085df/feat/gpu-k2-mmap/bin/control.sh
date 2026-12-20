#!/bin/bash
# Control: the module files gate with -smp 4 against the base kernel SDK (79b992b, feat/gpu-k2), three runs,
# to classify the intermittent scm_rights failure seen at the final heads.
W=/media/data1/tab-work/gpu-k2/mmap
KSDK=$W/gate/sdk LANE=c1b $W/bin/gate_control.sh x86_64 c1b-smp4 --smp 4
NOMUSL=1 KSDK=$W/gate/sdk LANE=c2 $W/bin/gate_control.sh x86_64 c2-smp4 --smp 4
NOMUSL=1 KSDK=$W/gate/sdk LANE=c3 $W/bin/gate_control.sh x86_64 c3-smp4 --smp 4
NOMUSL=1 KSDK=$W/gate/sdk LANE=c4 $W/bin/gate_control.sh x86_64 c4-smp4 --smp 4
echo "control done $(date -Is)" >> $W/gate/control/summary.txt
