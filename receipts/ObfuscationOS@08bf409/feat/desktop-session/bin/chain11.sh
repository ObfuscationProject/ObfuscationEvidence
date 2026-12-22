#!/bin/bash
cd /media/data1/tab-work/desktop-session/integration
while kill -0 $1 2>/dev/null; do sleep 5; done
taskset -c 0-9 bin/ktest.sh i386 x86_64 aarch64 arm32 rv64 rv32 loongarch64 mips mips64 ppc
bin/ci6.sh "" x86_64 ppc
bin/ci_x86.sh x86_64; bin/ci_x86.sh arm32
echo "chain11 done $(date -Is)" >> logs/summary.txt
