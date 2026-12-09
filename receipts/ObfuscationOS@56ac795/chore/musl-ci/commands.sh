#!/bin/bash
# Mirror of the CI musl-userland job for one architecture.
set -euxo pipefail
ARCH=$1
OS=/media/data1/Project/System/ObfuscationProject/wt/os-musl-ci
SDK=/media/data1/Project/System/ObfuscationProject/wt/kernel-main-sdk-muslci/build/sdk/$ARCH/debug
CACHE=/tmp/claude-1000/-media-data1-Project-System-ObfuscationProject/7c34ce11-1318-4f57-84c6-e43b04f58e14/scratchpad/port-archives
cd $OS
musl=$(python3 -B tools/ports.py fetch --name musl --dir $CACHE)
busybox=$(python3 -B tools/ports.py fetch --name busybox --dir $CACHE)
xmake f -y -c -m debug -a $ARCH --kernel_sdk=$SDK
rm -rf build/ports/musl-$ARCH-debug build/ports/busybox-$ARCH-debug
time xmake port-build --name=musl --arch=$ARCH --mode=debug --archive=$musl --out=build/ports/musl-$ARCH-debug --jobs=4
time xmake port-build --name=busybox --arch=$ARCH --mode=debug --archive=$busybox \
  --musl-build=build/ports/musl-$ARCH-debug --out=build/ports/busybox-$ARCH-debug --jobs=4
xmake f -y -m debug -a $ARCH --kernel_sdk=$SDK --userland_build=build/ports/busybox-$ARCH-debug \
  --userland_manifest_sha256=$(sha256sum build/ports/busybox-$ARCH-debug/manifest.json | cut -d' ' -f1)
xmake -y -b kernel-sdk-check
xmake -y -b distro_image
xmake -y -b rootfs-ext4
time xmake qemu-distro --fs=ext4 --require-native --timeout=300
time xmake musl-shell-test --timeout=300
