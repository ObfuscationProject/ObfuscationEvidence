#!/bin/bash
# The CI's other guest steps of x86_64: driver compatibility, renderer fixture, persistence, the musl userland. usage: ci_x86.sh [arch]
. $(dirname $0)/env.sh; J=9; a=${1:-x86_64}; S=$W/src/$a; rsync -rlpt --checksum --delete --exclude /build --exclude /.xmake --exclude /.git $OS/ $S/; cd $S
q=$STC/${T[$a]}/bin/qemu-system-${Q[$a]}; c=(xmake f -c -y -m debug -a $a --systoolchain_dir=$STC/${T[$a]} --kernel_sdk=$W/sdk/$a)
if [ $a = x86_64 ]; then
 step cx-conf-$a "${c[@]}"
 step cx-compat-$a bash -c "xmake -y -b compat-test && xmake -y -j$J -b distro_image && xmake -y -j$J -b linux-driver-compat && xmake -y -b rootfs-simplefs && xmake -y -b rootfs-ext4"
 step cx-sgui-$a bash -c "xmake -y -j$J -b system-gui-fixture-image && xmake qemu-distro --fs=simplefs --timeout=300 --kernel=build/x86_64/debug/fixtures/system-gui/distro/kernel.bin"
 rm -rf $W/persist; step cx-persist-$a python3 scripts/test_persistent_ext4.py --arch $a --qemu $q --kernel build/$a/debug/distro/kernel.bin --rootfs build/$a/debug/rootfs.ext4.img --out $W/persist
fi
step cx-uconf-$a "${c[@]}" --userland_build=$W/bb/$a --userland_manifest_sha256=$(sha $W/bb/$a)
step cx-ubuild-$a bash -c "xmake -y -j$J -b distro_image && xmake -y -j$J -b rootfs-ext4"
step cx-unative-$a xmake qemu-distro --fs=ext4 --require-native --timeout=600
step cx-musl-$a xmake musl-shell-test --timeout=600
