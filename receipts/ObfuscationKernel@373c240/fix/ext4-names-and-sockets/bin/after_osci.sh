#!/bin/bash
# After the OS virtio-input distro lane: the Linux ext4 round trip (one QEMU), then the input burst on arm32 and ppc.
W=/media/data1/tab-work/desktop-apps
until grep -q "^done" $W/osci-vi1/summary.txt 2>/dev/null; do sleep 30; done
K=/media/data1/Project/System/ObfuscationProject/wt/kernel-ext4-names-sockets
cd $K; export PYTHONDONTWRITEBYTECODE=1 TMPDIR=$W/tmp
for try in 1 2; do OUT=$W/kernel/roundtrip-r2-$try; rm -rf $OUT
  timeout 7200 python3 -B scripts/test_ext4_linux_roundtrip.py --qemu $HOME/.cache/systoolchain-0.1.0/tc/x86_64-elf/bin/qemu-system-x86_64 --output $OUT > $OUT.log 2>&1; rc=$?
  echo "roundtrip-r2 try=$try rc=$rc $(tail -n 1 $OUT.log)" >> $W/kernel/roundtrip-summary.txt; [ $rc -eq 0 ] && break; done
TREE=/media/data1/Project/System/ObfuscationProject/wt/os-virtio-input-queue RUN=fix-lane NORETRY=1 $W/bin/vi_burst.sh arm32 ppc x86_64
