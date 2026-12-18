#!/bin/bash
# After kernel B's build-and-test: C's build-and-test takes its QEMU slot;
# B's hosted models run alongside (no QEMU).
W=/media/data1/tab-work/services-complete
until grep -q "^ppc eager-fork" $W/logs/kB-bat.log; do sleep 20; done
cd $W
K=/media/data1/Project/System/ObfuscationProject/wt/kernel-platform-power OUT=$W/kC ./kbat.sh > logs/kC-bat.log 2>&1 &
K=/media/data1/Project/System/ObfuscationProject/wt/kernel-durable-persistent-sync ./hosted_models.sh > logs/kB-hosted.log 2>&1
wait
