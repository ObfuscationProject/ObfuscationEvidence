#!/bin/bash
# Development run: x86_64 kernel SDK from the worktree, the OS fixture image and the module files gate.
W=/media/data1/tab-work/gpu-k2/signals; K=/media/data1/Project/System/ObfuscationProject/wt/kernel-gpu-k2-signals
export PYTHONDONTWRITEBYTECODE=1 TMPDIR=$W/tmp
cd $K && xmake -y -b kernel-sdk > $W/dev/x86-sdk.log 2>&1 || { echo "sdk failed"; exit 1; }
rm -rf $W/sdk/x86_64; mkdir -p $W/sdk; cp -a $K/build/sdk/x86_64/debug $W/sdk/x86_64
KSDK=$W/sdk LANE=${LANE:-dev} $W/bin/gate_lane.sh x86_64 ${LABEL:-dev1} --require-mmap --require-signals "$@"
