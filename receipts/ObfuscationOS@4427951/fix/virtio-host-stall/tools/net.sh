#!/bin/bash
# net.sh <arch>: SDK-only Virtio NIC probe on QEMU 10.2 (SysToolchain 0.1.0).
export TMPDIR=/media/data1/tab-work/virtio-host-stall/tmp
SDKROOT=${SDKROOT:-/media/data1/Project/System/ObfuscationProject/wt/kernel-smp-stress-eio/build/sdk}
TC=/home/tab/.cache/systoolchain-0.1.0/tc
declare -A T=([x86_64]=x86_64-elf [aarch64]=aarch64-elf [rv64]=riscv64-elf [arm32]=arm-none-eabi [ppc]=powerpc-eabi)
declare -A Q=([x86_64]=x86_64 [aarch64]=aarch64 [rv64]=riscv64 [arm32]=arm [ppc]=ppc)
arch=$1; out=/media/data1/tab-work/virtio-host-stall/logs/net-$arch${TAG:+-$TAG}
rm -rf $out
cd /media/data1/Project/System/ObfuscationProject/wt/os-virtio-host-stall
timeout 1200 python3 -B scripts/test_virtio_net.py --arch $arch --kernel-sdk $SDKROOT/$arch/debug --toolchain $TC/${T[$arch]} \
  --mode debug --output $out --qemu ${QEMU_BIN:-$TC/${T[$arch]}/bin/qemu-system-${Q[$arch]}} > $out.log 2>&1
rc=$?; echo "net $arch rc=$rc $(tail -1 $out.log | cut -c1-300)"; exit $rc
