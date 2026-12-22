#!/bin/bash
# xmake test in the clean kernel snapshots of the current head
. $(dirname $0)/env.sh; rev=$(git -C $K rev-parse --short HEAD)
for a in "$@"; do cd $W/ksnap/$a && step k-$a-$rev-test xmake test -j10; done
