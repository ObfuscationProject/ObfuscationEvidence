#!/bin/bash
# Build-and-test lane on ten profiles, then the Linux ext4 round trip (one QEMU at a time).
B=/media/data1/tab-work/desktop-apps/kernel/bin; K=/media/data1/Project/System/ObfuscationProject/wt/kernel-ext4-names-sockets
$B/k_build.sh b1 x86_64 arm32 ppc i386 aarch64 rv64 rv32 loongarch64 mips mips64
cd $K; export PYTHONDONTWRITEBYTECODE=1 TMPDIR=/media/data1/tab-work/desktop-apps/tmp
OUT=/media/data1/tab-work/desktop-apps/kernel/roundtrip-r1
for try in 1 2; do rm -rf $OUT; timeout 7200 python3 -B scripts/test_ext4_linux_roundtrip.py --qemu $HOME/.cache/systoolchain-0.1.0/tc/x86_64-elf/bin/qemu-system-x86_64 --output $OUT > $OUT.log 2>&1; rc=$?; echo "roundtrip try=$try rc=$rc" >> /media/data1/tab-work/desktop-apps/kernel/roundtrip-summary.txt; [ $rc -eq 0 ] && break; done
