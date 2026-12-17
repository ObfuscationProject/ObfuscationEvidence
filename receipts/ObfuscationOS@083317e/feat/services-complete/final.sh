#!/bin/bash
# Final evidence for feat/services-complete at the worktree's head.
set -u
W=/media/data1/tab-work/services-complete
cd $W
KP=/media/data1/Project/System/ObfuscationProject/wt/kernel-main-sdk-services-pcpower
ALL="x86_64 i386 aarch64 arm32 rv64 rv32 loongarch64 mips mips64 ppc"
echo "head $(git -C /media/data1/Project/System/ObfuscationProject/wt/os-services-complete rev-parse HEAD) $(date +%T)"
./build_images.sh > logs/final-images.log 2>&1; grep -E "^(OK|FAIL)" logs/final-images.log
K=$KP ARCHES=x86_64 TAG=-pcpower ./build_images.sh > logs/final-images-pc.log 2>&1; grep -E "^(OK|FAIL)" logs/final-images-pc.log
./build_mm.sh > logs/final-mm.log 2>&1; grep -E "^(OK|FAIL)" logs/final-mm.log
echo "== power $(date +%T)"; GATE=test_power_actions.py OUT=final/power ARCHES="$ALL" ./run_gate.sh
for r in 1 2 3; do echo "== power-pc $r $(date +%T)"; GATE=test_power_actions.py OUT=final/power-pc$r K=$KP TAG=-pcpower ARCHES=x86_64 ./run_gate.sh; done
echo "== seat $(date +%T)"; GATE=test_seat_broker.py OUT=final/seat SDKARG=0 ARCHES="$ALL" ./run_gate.sh
echo "== session $(date +%T)"; GATE=test_session_devices.py OUT=final/session SDKARG=0 ARCHES="$ALL" ./run_gate.sh
echo "== session-smp2 $(date +%T)"; GATE=test_session_devices.py OUT=final/session-smp2 SDKARG=0 ARCHES="x86_64 aarch64 rv64" ./run_gate.sh --smp 2
echo "== logrot-durable $(date +%T)"; GATE=test_log_rotation.py OUT=final/logrot-durable SDKARG=0 ARCHES="$ALL" ./run_gate.sh
echo "== logrot-mm $(date +%T)"; GATE=test_log_rotation.py OUT=final/logrot-mm SDKARG=0 TAG=-mm ARCHES="x86_64 arm32 ppc" ./run_gate.sh --journal-root mounted-metadata
echo "== net $(date +%T)"; OUT=final/net ./run_net.sh
echo "done $(date +%T)"
