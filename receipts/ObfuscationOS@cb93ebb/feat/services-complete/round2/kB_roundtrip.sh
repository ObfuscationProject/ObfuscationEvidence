#!/bin/bash
W=/media/data1/tab-work/services-complete
until grep -q "^ppc eager-fork" $W/logs/kC-bat.log; do sleep 15; done
cd /media/data1/Project/System/ObfuscationProject/wt/kernel-durable-persistent-sync
rm -rf $W/kB/roundtrip
timeout 7200 python3 -B scripts/test_ext4_linux_roundtrip.py --qemu /home/tab/.cache/systoolchain-0.1.0/tc/x86_64-elf/bin/qemu-system-x86_64 --output $W/kB/roundtrip
echo rc=$?
