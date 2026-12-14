#!/bin/bash
# matrix.sh <arch...>: per arch, strict gate (acceptance image) 2x at 1 and 4 vCPUs, then the production image
# under injected 6 s host flush stalls at 1 and 4 vCPUs. At most two QEMU at a time. Results in matrix.txt.
source /media/data1/tab-work/smp-stress-eio/env.sh
S=/media/data1/tab-work/smp-stress-eio; G=~/.cache/smp-scaling/scale/gate.sh; R=$S/matrix.txt
gate() { # arch cpus tag [skip]: run, retry once on a host crash (python/QEMU SIGSEGV), record
  local out
  for try in 1 2; do
    out=$(SKIP_SDK=${4:-1} SKIP_OS=${4:-1} $G $1 $2 $3 2>&1); rc=$?
    echo "$out" > $LOG/$3.gate
    if [ $rc -ne 0 ] && grep -q "Segmentation fault\|returncode=-11\|QEMU exited before" $LOG/$3.gate $LOG/smp_stress-$1-$2-debug-on-plain-$3.log 2>/dev/null && [ $try = 1 ]; then
      echo "$(date -Is) host-crash $1 smp=$2 $3 -> rerun" >> $S/crashes.txt; continue; fi
    break
  done
  echo "gate $1 smp=$2 $3 rc=$rc $(echo "$out" | sed -n 2p | cut -c1-220)" >> $R
}
stall() { # arch cpus tag [--build]
  local log=$LOG/stall-$1-$2-$3.txt; rm -f $log
  QEMU_BIN=$S/shim/qemu-stall-$1 STALL_EVERY=150 STALL_MS=6000 STALL_LOG=$log $S/prod.sh $1 $2 $3 $4 > $LOG/$3.prod 2>&1; rc=$?
  echo "stall $1 smp=$2 $3 rc=$rc stalls=$(cat $log 2>/dev/null | wc -l) $(head -1 $LOG/$3.prod | cut -c1-200)" >> $R
}
for arch in "$@"; do
  gate $arch 1 m-$arch-1a 0            # exports the SDK and builds the acceptance OS
  gate $arch 4 m-$arch-4a & gate $arch 1 m-$arch-1b & wait
  gate $arch 4 m-$arch-4b
  stall $arch 1 s-$arch-1 --build      # rebuilds the OS as a production image
  stall $arch 4 s-$arch-4
done
echo "done $*" >> $R
