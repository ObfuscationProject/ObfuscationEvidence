#!/bin/bash
# Round 5 at eb3e079 (decision 0009 names + the okgui frame-callback leak fix, so guest code changed): hosted
# tests (host2, host2-asan), cross builds (d2), images (i-d2) and the gate (g2) on all ten profiles; two gate
# runners = at most two QEMU. The gate's reference is the hosted build that passed (REF, set once known).
W=/media/data1/tab-work/lark-names
ALL="x86_64 arm32 ppc i386 aarch64 rv64 rv32 loongarch64 mips mips64"
$W/bin/host.sh host2 &
$W/bin/host.sh host2-asan --sanitize &
TAG=d2 $W/bin/cross.sh $ALL &
TAG=d2 $W/bin/images_after_cross.sh $ALL &
wait
echo "host, cross and images done $(date -Is)" >> $W/logs/round5.txt
