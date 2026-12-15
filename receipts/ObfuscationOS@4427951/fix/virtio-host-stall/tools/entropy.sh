#!/bin/bash
# entropy.sh <tag> <os-worktree> [stall_every stall_ms]: x86_64 static-musl entropy boot (virtio-rng-pci),
# optionally with the rng-random read stall shim preloaded into QEMU.
export TMPDIR=/media/data1/tab-work/virtio-host-stall/tmp PYTHONDONTWRITEBYTECODE=1
H=/media/data1/tab-work/virtio-host-stall
TC=/home/tab/.cache/systoolchain-0.1.0/tc/x86_64-elf
SDK=/media/data1/Project/System/ObfuscationProject/wt/kernel-smp-stress-eio/build/sdk/x86_64/debug
tag=$1; os=$2; every=${3:-0}; ms=${4:-0}
out=$H/logs/entropy-$tag; rm -rf $out $out.stall.txt
runner=$(ls $H/../../Project/System/ObfuscationProject/wt/os-virtio-host-stall/build/x86_64/debug/*/static-entropy-runner.elf 2>/dev/null | head -1)
runner=${RUNNER:-$runner}
cd $os
env ${every:+STALL_EVERY=$every} STALL_MS=$ms STALL_LOG=$out.stall.txt LD_PRELOAD=$([ "$every" != 0 ] && echo $H/tools/rngstall.so) \
  timeout 900 python3 -B scripts/test_static_entropy.py --arch x86_64 --mode debug --qemu $TC/bin/qemu-system-x86_64 \
  --kernel build/x86_64/debug/distro/kernel.bin --kernel-sdk $SDK --rootfs-tree build/x86_64/debug/rootfs \
  --probe $H/logs/probe-entropy-x86_64-debug/bootstrap.elf --runner $runner \
  --musl-build /home/tab/.cache/smp-scaling/musl/musl-x86_64-debug --out $out --rng virtio --timeout ${TIMEOUT:-300} > $out.log 2>&1
rc=$?; echo "entropy $tag rc=$rc $(tail -1 $out.log | cut -c1-300)"
grep -a "OK_ENTROPY\|RNG\|ENTROPY_FAIL\|getrandom" $out/serial.log 2>/dev/null | head -8
[ -f $out.stall.txt ] && grep -c stalled $out.stall.txt
exit $rc
