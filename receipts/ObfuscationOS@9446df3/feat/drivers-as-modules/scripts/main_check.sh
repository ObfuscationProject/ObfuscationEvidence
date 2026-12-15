#!/bin/bash
# Control run on unmodified main: kernel 608d891 arm32 SDK, then OS b6b03c1 musl-userland on arm32.
source /media/data1/tab-work/module-loader-abi87/scripts/env.sh
OUT=$W/maincheck-$1; mkdir -p $OUT; a=arm32
cd $W/main-check/k
step $OUT k-configure xmake f -c -y -m debug -a $a --systoolchain_dir=$STC/${T[$a]} || exit 1
step $OUT k-sdk xmake -y -b kernel-sdk || exit 1
rm -rf $W/main-check/sdk; mkdir -p $W/main-check/sdk/$a; cp -a build/sdk/$a/debug $W/main-check/sdk/$a/debug
C=$W/main-check/o; cd $C; sdk=$W/main-check/sdk/$a/debug; cfg="xmake f -y -m debug -a $a --systoolchain_dir=$STC/${T[$a]} --kernel_sdk=$sdk"
musl=$(python3 -B tools/ports.py fetch --name musl --dir $HOME/port-archives); bb=$(python3 -B tools/ports.py fetch --name busybox --dir $HOME/port-archives)
P=$W/main-check/ports; rm -rf $P; mkdir -p $P
step $OUT o-configure $cfg -c || exit 1
step $OUT o-port-musl xmake port-build --name=musl --arch=$a --mode=debug --archive=$musl --out=$P/musl-$a-debug --jobs=8 || exit 1
step $OUT o-port-busybox xmake port-build --name=busybox --arch=$a --mode=debug --archive=$bb --musl-build=$P/musl-$a-debug --out=$P/busybox-$a-debug --jobs=8 || exit 1
b=$P/busybox-$a-debug
step $OUT o-configure-userland $cfg --userland_build=$b --userland_manifest_sha256=$(sha256sum $b/manifest.json | cut -d' ' -f1)
step $OUT o-distro_image xmake -y -b distro_image
step $OUT o-rootfs-ext4 xmake -y -b rootfs-ext4
step $OUT o-musl-shell $W/scripts/sighup_default.py timeout 1800 xmake musl-shell-test --timeout=300
cp build/$a/debug/musl-shell/result.json $OUT/musl-shell-result.json; cp build/$a/debug/musl-shell/serial.log $OUT/musl-shell-serial.log
echo "done $(date -Is)" >> $OUT/summary.txt
