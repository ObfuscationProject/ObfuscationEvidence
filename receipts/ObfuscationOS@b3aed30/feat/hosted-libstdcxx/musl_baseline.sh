#!/bin/bash
# musl_baseline.sh <arch> <timeout>: the musl-userland job on OS main 08d39dd and kernel main 92d4885 (baseline).
export TMPDIR=/media/data1/tab-work/shared-musl-loader/tmp
S=/media/data1/tab-work/shared-musl-loader; R=$S/r2/musl-baseline; mkdir -p $R; O=$S/os3
STC=$HOME/.cache/systoolchain-0.1.0/tc; declare -A T=([x86_64]=x86_64-elf [arm32]=arm-none-eabi)
a=$1; to=$2; sdk=$S/k4/build/sdk/$a/debug; m=$R/ports/musl-$a-debug; b=$R/ports/busybox-$a-debug; rm -rf $m $b; log=$R/musl-$a.log
n=0; keep() { d=$O/build/$a/debug/musl-shell; [ -f $d/result.json ] && case "$step" in *musl-shell-test*) mkdir -p $R/attempts; rm -rf $R/attempts/$a-$1; cp -r $d $R/attempts/$a-$1; rm -f $R/attempts/$a-$1/*.img $R/attempts/$a-$1/*.bin;; esac; }
cd $O; echo "start $(date -Is) os=$(git rev-parse --short HEAD) arch=$a timeout=$to" >> $R/summary.txt
ok=1
for step in "xmake f -c -y -m debug -a $a --systoolchain_dir=$STC/${T[$a]} --kernel_sdk=$sdk" \
            "xmake port-build --name=musl --arch=$a --mode=debug --archive=$HOME/port-archives/musl-1.2.5.tar.gz --out=$m --jobs=8" \
            "xmake port-build --name=busybox --arch=$a --mode=debug --archive=$HOME/port-archives/busybox-1.37.0.tar.bz2 --musl-build=$m --out=$b --jobs=8"; do
  echo "### $step" >> $log; $step >> $log 2>&1 || { echo "### RERUN" >> $log; $step >> $log 2>&1 || { ok=0; break; }; }; done
if [ $ok = 1 ]; then
  for step in "xmake f -y -m debug -a $a --systoolchain_dir=$STC/${T[$a]} --kernel_sdk=$sdk --userland_build=$b --userland_manifest_sha256=$(sha256sum $b/manifest.json | cut -d' ' -f1)" \
              "xmake -y -b kernel-sdk-check" "xmake -y -b distro_image" "xmake -y -b rootfs-ext4" \
              "xmake qemu-distro --fs=ext4 --require-native --timeout=300" "xmake musl-shell-test --timeout=$to"; do
    echo "### $step" >> $log; n=$((n + 1))
    if $step >> $log 2>&1; then keep $n; continue; fi
    keep $n; echo "### RERUN" >> $log; n=$((n + 1)); $step >> $log 2>&1 || { keep $n; ok=0; break; }; keep $n; done
fi
echo "musl-$a ok=$ok $(grep -a '\[musl-shell\]' $log | tail -1)" >> $R/summary.txt
