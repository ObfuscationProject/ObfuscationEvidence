#!/bin/sh
# usage: build-all-ccache.sh ROUND ARCH:TRIPLE...
# Builds, verifies and packages each target (four at a time), retrying a
# crashed attempt up to three more times; each attempt has its own log
# logs/build-ARCH.ROUND.attemptN.log.
S=/media/data1/tab-work/qemu-virgl
R=$1; shift
printf '%s\n' "$@" | xargs -P4 -I{} sh -c '
  a=$(echo {} | cut -d: -f1); t=$(echo {} | cut -d: -f2)
  for k in 1 2 3 4; do
    log='$S'/logs/build-$a.'$R'.attempt$k.log
    '$S'/scripts/build-one-ccache.sh $a $t 6 > $log 2>&1; rc=$?
    echo "$a '$R' attempt$k exit=$rc"
    [ $rc -eq 0 ] && break
  done'
