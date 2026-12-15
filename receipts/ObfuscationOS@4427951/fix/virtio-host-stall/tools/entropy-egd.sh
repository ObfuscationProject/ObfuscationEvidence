#!/bin/bash
# entropy-egd.sh <tag> <os-worktree> <every> <delay_s>: x86_64 static-musl entropy boot whose virtio-rng
# backend is rng-egd on a local EGD server answering every <every>-th request <delay_s> late.
export TMPDIR=/media/data1/tab-work/virtio-host-stall/tmp PYTHONDONTWRITEBYTECODE=1
H=/media/data1/tab-work/virtio-host-stall
TC=/home/tab/.cache/systoolchain-0.1.0/tc/x86_64-elf
SDK=/media/data1/Project/System/ObfuscationProject/wt/kernel-smp-stress-eio/build/sdk/x86_64/debug
RUNNER=/media/data1/Project/System/ObfuscationProject/wt/os-virtio-host-stall/build/x86_64/debug/apps/static-entropy-runner.elf
tag=$1; os=$2; every=$3; delay=$4
out=$H/logs/entropy-$tag; rm -rf $out $out.egd.txt
export EGD_SOCKET=$H/tmp/egd-$tag.sock QEMU_REAL=$TC/bin/qemu-system-x86_64
python3 -B $H/tools/egd_server.py $EGD_SOCKET $every $delay $out.egd.txt & server=$!
for i in $(seq 50); do [ -S $EGD_SOCKET ] && break; sleep 0.1; done
cd $os
timeout 900 python3 -B scripts/test_static_entropy.py --arch x86_64 --mode debug --qemu $H/tools/qemu-egd \
  --kernel build/x86_64/debug/distro/kernel.bin --kernel-sdk $SDK --rootfs-tree build/x86_64/debug/rootfs \
  --probe $H/logs/probe-entropy-x86_64-debug/bootstrap.elf --runner $RUNNER \
  --musl-build /home/tab/.cache/smp-scaling/musl/musl-x86_64-debug --out $out --rng virtio --timeout ${TIMEOUT:-300} > $out.log 2>&1
rc=$?; kill $server 2>/dev/null; wait $server 2>/dev/null
echo "entropy-egd $tag rc=$rc $(tail -1 $out.log | cut -c1-300)"
grep -a "OK_ENTROPY\|OK_STATIC_ENTROPY \|ENTROPY_FAIL\|OK_IRQ_COMPLETIONS" $out/serial.log 2>/dev/null | tail -4
echo "stalled requests: $(grep -c stalled $out.egd.txt) of $(grep -c request= $out.egd.txt)"
exit $rc
