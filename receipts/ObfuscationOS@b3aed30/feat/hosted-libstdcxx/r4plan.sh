#!/bin/bash
S=/media/data1/tab-work/shared-musl-loader
STACK=/media/data1/Project/System/ObfuscationProject/wt/os-hosted-libstdcxx
( until [ -e $S/logs/k3b-sdk.txt ] && [ $(grep -c "lane=E" $S/r3/os-summary.txt) -ge 5 ]; do sleep 30; done
  K2LOG=k3b-sdk.txt $S/bin/r4.sh F $STACK mips64 x86_64 aarch64 arm32 rv64 ) &
( until [ -e $S/logs/k3b-sdk.txt ] && grep -q "^done" $S/r3/kernel/summary.txt 2>/dev/null; do sleep 30; done
  git -C $S/os2 checkout -q --detach $(git -C $STACK rev-parse HEAD)
  K2LOG=k3b-sdk.txt $S/bin/r4.sh G $S/os2 rv32 loongarch64 mips ppc i386 ) &
wait
