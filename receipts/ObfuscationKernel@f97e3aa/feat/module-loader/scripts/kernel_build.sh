#!/bin/bash
# Kernel CI build-and-test job per profile (kernel.yml) in the kernel worktree, plus copies of the debug
# kernel.bin (for the guest lane) and of the exported SDK. usage: kernel_build.sh TAG arch...
source /media/data1/tab-work/module-loader-abi87/scripts/env.sh
OUT=$W/kbuild-$1; shift; mkdir -p $OUT/guest $W/sdk
cd $K
echo "start $(date -Is) kernel=$(git rev-parse --short HEAD) dirty=$(git status --porcelain | wc -l)" >> $OUT/summary.txt
for a in "$@"; do
  step $OUT $a-configure xmake f -c -y -m debug -a $a --systoolchain_dir=$STC/${T[$a]} || continue
  step $OUT $a-okernel xmake -y -b okernel || continue
  step $OUT $a-test xmake test
  cp build/linux/$a/debug/kernel.bin $OUT/guest/$a-kernel.bin && touch $OUT/guest/$a.ready
  cp build/linux/$a/debug/qemu-test-summary.txt $OUT/$a-qemu-test-summary.txt 2>/dev/null
  rm -rf build/native-probe; step $OUT $a-native-probe xmake native-probe --output=build/native-probe
  step $OUT $a-kernel-sdk xmake -y -b kernel-sdk && { rm -rf $W/sdk/$a; mkdir -p $W/sdk/$a; cp -a build/sdk/$a/debug $W/sdk/$a/debug; }
  step $OUT $a-cow-configure xmake f -y -m debug -a $a --systoolchain_dir=$STC/${T[$a]} --native_cow_fork=n && \
    step $OUT $a-cow-image xmake -y -b okernel_image
  echo "$a abi=$(grep -o '"abi_version": [0-9]*' $W/sdk/$a/debug/manifest.json 2>/dev/null) $(sed 's/\x1b\[[0-9;]*m//g' $OUT/$a-test.log | grep -o '[0-9]*% tests passed.*' | tail -1)" >> $OUT/summary.txt
done
echo "done $(date -Is)" >> $OUT/summary.txt
