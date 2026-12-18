#!/bin/bash
# Round-2 OS gates after kernel A's OS guests finish.
W=/media/data1/tab-work/services-complete
KA=/media/data1/Project/System/ObfuscationProject/wt/kernel-module-load-credentials
KB=/media/data1/Project/System/ObfuscationProject/wt/kernel-durable-persistent-sync
KC=/media/data1/Project/System/ObfuscationProject/wt/kernel-platform-power
cd $W
until grep -qE "^ppc (pass|FAIL)" logs/kA-os.log; do sleep 20; done
echo "== A rv32 retry $(date +%T)"; K=$KA OUT=$W/kA-os ARCHES=rv32 ./os_native.sh
echo "== C images $(date +%T)"; K=$KC TAG=-kC ./build_images.sh > logs/kC-images.log 2>&1; grep -E "^(OK|FAIL)" logs/kC-images.log
until grep -q "^rc=" logs/kB-roundtrip.log; do sleep 20; done
echo "== C power gate $(date +%T)"; rm -rf r2/power; GATE=test_power_actions.py OUT=r2/power K=$KC TAG=-kC ARCHES="x86_64 i386 aarch64 arm32 rv64 rv32 loongarch64 mips mips64 ppc" ./run_gate.sh
echo "== B images $(date +%T)"; K=$KB TAG=-kB ./build_images.sh > logs/kB-images.log 2>&1; grep -E "^(OK|FAIL)" logs/kB-images.log
echo "== B logd gate $(date +%T)"; rm -rf r2/logrot; GATE=test_log_rotation.py OUT=r2/logrot SDKARG=0 TAG=-kB ARCHES="x86_64 i386 aarch64 arm32 rv64 rv32 loongarch64 mips mips64 ppc" ./run_gate.sh
echo "done $(date +%T)"
