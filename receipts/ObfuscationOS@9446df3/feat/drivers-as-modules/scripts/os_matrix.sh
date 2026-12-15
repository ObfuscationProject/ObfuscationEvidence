#!/bin/bash
# Ten-profile OS lane against the exported kernel SDKs (one QEMU at a time): configure --kernel_sdk,
# kernel-sdk-check, driver-modules, qemu-distro --fs=simplefs --require-native (the task adds --native-profile
# on ppc). usage: os_matrix.sh TAG arch...
source /media/data1/tab-work/module-loader-abi87/scripts/env.sh
C=$W/os-matrix; OUT=$W/osmatrix-$1; shift; mkdir -p $OUT; cd $C
echo "start $(date -Is) os=archive-$(cat .archive-commit) kernel=$(git -C $K rev-parse --short HEAD) sdk=$W/sdk" >> $OUT/summary.txt
for a in "$@"; do
  sdk=$W/sdk/$a/debug
  step $OUT $a-configure xmake f -c -y -m debug -a $a --systoolchain_dir=$STC/${T[$a]} --kernel_sdk=$sdk || continue
  step $OUT $a-kernel-sdk-check xmake -y -b kernel-sdk-check || continue
  step $OUT $a-driver-modules xmake -y -b driver-modules || continue
  step $OUT $a-qemu-distro timeout 1800 xmake qemu-distro --fs=simplefs --require-native --timeout=240
  mkdir -p $OUT/modules; for m in build/$a/debug/modules/*.okmod; do [ -f "$m" ] && cp "$m" $OUT/modules/$a-$(basename $m); done
  cp build/$a/debug/qemu-distro/serial.log $OUT/$a-serial.log 2>/dev/null
  echo "$a acceptance_pass=$(grep -aq 'acceptance=pass' $OUT/$a-qemu-distro.log && echo 1 || echo 0) drivers=[$(grep -a '^OK_DRIVER_MODULE' $OUT/$a-qemu-distro.log | sed 's/OK_DRIVER_MODULE //' | sort -u | tr '\n' ';')]" >> $OUT/summary.txt
done
echo "done $(date -Is)" >> $OUT/summary.txt
