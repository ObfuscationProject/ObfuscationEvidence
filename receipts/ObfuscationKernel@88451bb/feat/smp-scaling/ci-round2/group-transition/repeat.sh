#!/bin/bash
# repeat.sh <bin dir> <count> <model> <out> -- runs each profile's binary <count> times for the named model in three
# host modes: one CPU (taskset 22), two CPUs (22-23), and four CPUs (20-23) shared with four busy-loop hogs.
B=$1; N=$2; M=$3; O=$4; mkdir -p $O; : > $O/summary.txt
hog() { for c in 20 21 22 23; do taskset -c $c bash -c 'while :; do :; done' & done; }
for mode in ${MODES:-cpu1 cpu2 loaded}; do
  case $mode in cpu1) set="22";; cpu2) set="22,23";; loaded) set="20-23"; hog;; esac
  for a in ${ARCHES:-i386 x86_64 aarch64 arm32 rv64 rv32 loongarch64 mips mips64 ppc}; do
    pass=0; fail=0
    for i in $(seq $N); do
      if out=$(timeout 300 taskset -c $set $B/group-transition-$a $M 2>&1); then pass=$((pass+1)); else fail=$((fail+1)); echo "$mode $a run $i: $(echo "$out" | grep -E 'housekeeping_turn|tests/host' | tr '\n' ' ')" >> $O/failures.txt; fi
      [ $i = 1 ] && echo "$out" | grep housekeeping_turn | sed "s/^/$mode $a first: /" >> $O/samples.txt
    done
    echo "$mode $a pass=$pass fail=$fail" | tee -a $O/summary.txt
  done
  [ $mode = loaded ] && { kill $(jobs -p) 2>/dev/null; wait 2>/dev/null; }
done
echo REPEAT-DONE >> $O/summary.txt
