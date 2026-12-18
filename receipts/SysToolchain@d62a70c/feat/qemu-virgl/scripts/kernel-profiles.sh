#!/bin/sh
# usage: kernel-profiles.sh ROUND ARCH...  -- runs on the host, one profile (one QEMU) at a time.
S=/media/data1/tab-work/qemu-virgl
R=$1; shift
export XMAKE_GLOBALDIR=$S/consumer/xmake-global-$R
export SYSTOOLCHAIN_BINARY_MIRROR=$S/release
export SYSTOOLCHAIN_SOURCE_ARCHIVE=$S/consumer/systoolchain-src.tar.gz
export SYSTOOLCHAIN_SOURCE_SHA256=$(sha256sum $SYSTOOLCHAIN_SOURCE_ARCHIVE | cut -d' ' -f1)
cd $S/consumer/ObfuscationKernel
for a in "$@"; do
  log=$S/logs/kernel-$a.$R.log
  { xmake f -c -y -m debug -a $a && xmake -y -b okernel && xmake test; } > $log 2>&1
  echo "$a $R exit=$?"
done
