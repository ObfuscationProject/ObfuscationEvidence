#!/bin/bash
# Round 2 QEMU chains, at most two QEMU at once:
#  A: OS fix lane, x86_64 already running -> the other nine profiles (oslane2.sh).
#  B: kernel lane2 (running) -> lock guests (plan-lock.txt, one QEMU) -> OS main-SDK lane.
S=/media/data1/tab-work/halt-after-udp; cd $S
chain=$1
if [ "$chain" = A ]; then
  while pgrep -f "oslane.sh .*os-shutdown-stop-nic" > /dev/null; do sleep 30; done
  ./oslane2.sh /media/data1/Project/System/ObfuscationProject/wt/os-shutdown-stop-nic /media/data1/Project/System/ObfuscationProject/wt/kernel-halt-after-udp/build/sdk fix fix ppc loongarch64 i386 aarch64 arm32 rv64 rv32 mips mips64
else
  until grep -q "^done" lane2.txt 2>/dev/null; do sleep 30; done
  until [ -f art/lock-main/mips64/SHA256SUMS ]; do sleep 30; done
  OK_CRASH_LOG=crashes-r2.txt OK_GUEST_WORKERS=1 OK_GUEST_TREE=os-pkg python3 -B guests.py plan-lock.txt > guests-lock.stdout 2>&1
  ./oslane2.sh $S/os-main /media/data1/Project/System/ObfuscationProject/wt/kernel-main-sdk-pkg/build/sdk main main x86_64 ppc loongarch64 i386 aarch64 arm32 rv64 rv32 mips mips64
fi
