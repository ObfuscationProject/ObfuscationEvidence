#!/bin/bash
# Cross builds (d1), images (i-d1) and the gate (g1, two runners = at most two QEMU) for round 4, chained.
W=/media/data1/tab-work/plain-names
ALL="x86_64 arm32 ppc i386 aarch64 rv64 rv32 loongarch64 mips mips64"
TAG=d1 $W/bin/cross.sh $ALL &
TAG=d1 $W/bin/images_after_cross.sh $ALL &
TAG=d1 RUN=g1 $W/bin/gates.sh x86_64 ppc aarch64 rv32 mips &
TAG=d1 RUN=g1 $W/bin/gates.sh arm32 i386 rv64 loongarch64 mips64 &
wait
echo "round4 done $(date -Is)" >> $W/logs/round4.txt
