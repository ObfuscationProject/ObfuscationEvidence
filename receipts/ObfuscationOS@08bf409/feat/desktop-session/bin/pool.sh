#!/bin/bash
# usage: pool.sh TAG WORKERS arch...: the workflow gate on each profile as soon as its image is from this OS commit
. $(dirname $0)/env.sh; tag=$1; n=$2; shift 2; Qd=$W/queue/$tag; mkdir -p $Qd; rm -f $Qd/*
work() { while :; do left=0
  for a in "$@"; do [ -e $Qd/$a ] && continue; left=1
    c=$(cat $W/img/$a/desktop/commit 2>/dev/null); [ -n "$c" ] || continue
    git -C $OS diff --quiet $c HEAD -- . ':!scripts' ':!docs' ':!tests' ':!.github' || continue
    mkdir $Qd/$a 2>/dev/null || continue
    REF=$W/h1 TMO=${TMO:-6000} $W/bin/gate.sh test_desktop_workflow $tag $a; done
  [ $left = 0 ] && break; sleep 5; done; }
for i in $(seq $n); do work "$@" & done; wait; echo "pool $tag done $(date -Is)" >> $W/logs/summary.txt
