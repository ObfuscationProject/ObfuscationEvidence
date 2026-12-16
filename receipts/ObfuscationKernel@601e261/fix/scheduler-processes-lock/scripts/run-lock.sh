#!/bin/bash
# Recovery images (OS feat/packages-installer c750c4c, detached os-pkg) for the lock assertion guest check:
# lock-fix against fix/scheduler-processes-lock's SDK, lock-main against kernel main 92d4885's SDK.
S=/media/data1/tab-work/halt-after-udp
$S/osbuild.sh $S/os-pkg /media/data1/Project/System/ObfuscationProject/wt/kernel-scheduler-processes-lock/build/sdk lock-fix recovery ppc mips64
$S/osbuild.sh $S/os-pkg /media/data1/Project/System/ObfuscationProject/wt/kernel-main-sdk-pkg/build/sdk lock-main recovery ppc mips64
