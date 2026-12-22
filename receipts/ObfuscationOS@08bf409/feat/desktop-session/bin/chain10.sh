#!/bin/bash
cd /media/data1/tab-work/desktop-session/integration
while kill -0 $1 2>/dev/null; do sleep 5; done
taskset -c 0-9 bin/ktest.sh i386 x86_64 aarch64 arm32 rv64 rv32 loongarch64 mips mips64 ppc
taskset -c 0-9 bin/suite.sh z > logs/suite-z.out 2>&1
taskset -c 0-9 bin/hosted.sh
taskset -c 0-9 bin/docrun.sh > logs/docrun.log 2>&1
bin/ci6.sh "" x86_64 ppc aarch64 arm32 i386 rv64 rv32 loongarch64 mips mips64
