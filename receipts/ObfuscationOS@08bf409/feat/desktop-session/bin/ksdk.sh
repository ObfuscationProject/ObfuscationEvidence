#!/bin/bash
# Kernel SDKs of the kernel worktree's HEAD, clean, copied to sdk/ARCH; KTEST=1 also runs xmake test.  usage: ksdk.sh arch...
. $(dirname $0)/env.sh; mkdir -p $W/sdk $W/ksnap; rev=$(git -C $K rev-parse --short HEAD)
for a in "$@"; do
  S=$W/ksnap/$a; rm -rf $S; mkdir -p $S; git -C $K archive HEAD | tar x -C $S; cd $S
  step k-$a-$rev-conf xmake f -c -y -m debug -a $a --systoolchain_dir=$STC/${T[$a]} || continue
  step k-$a-$rev-kernel xmake -y -j$J -b okernel || continue
  step k-$a-$rev-sdk xmake -y -j$J -b kernel-sdk && { rm -rf $W/sdk/$a; cp -a build/sdk/$a/debug $W/sdk/$a; echo $rev > $W/sdk/$a.rev; }
  [ -n "$KTEST" ] && step k-$a-$rev-test xmake test
done
echo "ksdk done $* $(date -Is)" >> $W/logs/summary.txt
