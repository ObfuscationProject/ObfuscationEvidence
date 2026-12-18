#!/bin/bash
W=/media/data1/tab-work/desktop-apps
until [ $(grep -c "^ppc busy" $W/vi/ppc2/summary.txt 2>/dev/null) -ge 2 ]; do sleep 30; done
cd /media/data1/Project/System/ObfuscationProject/wt/kernel-ext4-names-sockets; export PYTHONDONTWRITEBYTECODE=1 TMPDIR=$W/tmp
for try in 1 2; do OUT=$W/kernel/roundtrip-r3-$try; rm -rf $OUT
  timeout 7200 python3 -B scripts/test_ext4_linux_roundtrip.py --qemu $HOME/.cache/systoolchain-0.1.0/tc/x86_64-elf/bin/qemu-system-x86_64 --output $OUT > $OUT.log 2>&1; rc=$?
  echo "roundtrip-r3 kernel=$(git rev-parse --short HEAD) try=$try rc=$rc $(tail -n 1 $OUT.log)" >> $W/kernel/roundtrip-summary.txt; [ $rc -eq 0 ] && break; done
