#!/bin/bash
# Remaining evidence after the log rotation gate fix.
set -u
W=/media/data1/tab-work/services-complete
cd $W
ALL="x86_64 i386 aarch64 arm32 rv64 rv32 loongarch64 mips mips64 ppc"
echo "head $(git -C /media/data1/Project/System/ObfuscationProject/wt/os-services-complete rev-parse HEAD) $(date +%T)"
echo "== logrot-durable $(date +%T)"; rm -rf final/logrot-durable; GATE=test_log_rotation.py OUT=final/logrot-durable SDKARG=0 ARCHES="$ALL" ./run_gate.sh
ARCHES=x86_64 ./build_mm2.sh > logs/final-mm2.log 2>&1; grep -E "^(OK|FAIL)" logs/final-mm2.log
echo "== logrot-mm $(date +%T)"; rm -rf final/logrot-mm; GATE=test_log_rotation.py OUT=final/logrot-mm SDKARG=0 TAG=-mm ARCHES="x86_64 arm32 ppc" ./run_gate.sh --journal-root mounted-metadata
echo "== net $(date +%T)"; rm -rf final/net; OUT=final/net ./run_net.sh
echo "done $(date +%T)"
