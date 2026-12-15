#!/bin/bash
# OS GitHub CI (ci.yml) distro and musl-userland lanes against the exported kernel SDKs, one QEMU at a time.
# artifact-test runs here too, with SIGHUP at its default. usage: os_ci.sh TAG distro|musl arch...
source /media/data1/tab-work/module-loader-abi87/scripts/env.sh
C=${C:-$W/os-ci}; OUT=$W/osci-$1; lane=$2; shift 2; mkdir -p $OUT $W/ports; cd $C
SIG=$W/scripts/sighup_default.py
echo "start $(date -Is) os=archive-$(cat .archive-commit) kernel=$(git -C $K rev-parse --short HEAD) lane=$lane $*" >> $OUT/summary.txt
for a in "$@"; do
  sdk=$W/sdk/$a/debug; cfg="xmake f -y -m debug -a $a --systoolchain_dir=$STC/${T[$a]} --kernel_sdk=$sdk"
  if [ $lane = distro ]; then
    step $OUT $a-configure $cfg -c || continue
    step $OUT $a-artifact-test $SIG xmake -y -b artifact-test
    step $OUT $a-kernel-sdk-check xmake -y -b kernel-sdk-check
    step $OUT $a-uapi-test xmake -y -b uapi-test
    step $OUT $a-libc-test xmake -y -b libc-test
    [ $a = x86_64 ] && step $OUT $a-compat-test xmake -y -b compat-test
    step $OUT $a-distro_image xmake -y -b distro_image
    step $OUT $a-linux-driver-compat xmake -y -b linux-driver-compat
    step $OUT $a-rootfs-simplefs xmake -y -b rootfs-simplefs
    step $OUT $a-rootfs-ext4 xmake -y -b rootfs-ext4
    step $OUT $a-qemu-distro timeout 1800 xmake qemu-distro --fs=simplefs --require-native --timeout=90
    step $OUT $a-tty-sessions $SIG timeout 1800 xmake tty-sessions-test --timeout=240
    if [ $a = x86_64 ]; then rm -rf build/x86_64/debug/persistence
      step $OUT $a-persistent-ext4 python3 scripts/test_persistent_ext4.py --arch x86_64 --qemu /usr/bin/qemu-system-x86_64 \
        --kernel build/x86_64/debug/distro/kernel.bin --rootfs build/x86_64/debug/rootfs.ext4.img --out build/x86_64/debug/persistence; fi
  else
    musl=$(python3 -B tools/ports.py fetch --name musl --dir $HOME/port-archives); bb=$(python3 -B tools/ports.py fetch --name busybox --dir $HOME/port-archives)
    echo "$a musl_archive=$musl busybox_archive=$bb" >> $OUT/summary.txt
    step $OUT $a-configure $cfg -c || continue
    P=$W/ports; rm -rf $P/musl-$a-debug $P/busybox-$a-debug
    step $OUT $a-port-musl xmake port-build --name=musl --arch=$a --mode=debug --archive=$musl --out=$P/musl-$a-debug --jobs=8 || continue
    step $OUT $a-port-busybox xmake port-build --name=busybox --arch=$a --mode=debug --archive=$bb --musl-build=$P/musl-$a-debug --out=$P/busybox-$a-debug --jobs=8 || continue
    b=$P/busybox-$a-debug
    step $OUT $a-configure-userland $cfg --userland_build=$b --userland_manifest_sha256=$(sha256sum $b/manifest.json | cut -d' ' -f1)
    step $OUT $a-kernel-sdk-check xmake -y -b kernel-sdk-check
    step $OUT $a-distro_image xmake -y -b distro_image
    step $OUT $a-rootfs-ext4 xmake -y -b rootfs-ext4
    step $OUT $a-qemu-distro-ext4 timeout 1800 xmake qemu-distro --fs=ext4 --require-native --timeout=300
    step $OUT $a-musl-shell $SIG timeout 1800 xmake musl-shell-test --timeout=300
    cp build/$a/debug/musl-shell/result.json $OUT/$a-musl-shell-result.json 2>/dev/null
  fi
done
echo "done $(date -Is)" >> $OUT/summary.txt
