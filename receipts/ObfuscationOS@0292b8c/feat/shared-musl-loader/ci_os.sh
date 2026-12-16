#!/bin/bash
# OS CI distro (x86_64, arm32, ppc) and musl-userland (x86_64, arm32) jobs, as .github/workflows/ci.yml runs
# them, against the paired kernel worktree's SDKs. Each step reruns once on failure (host crashes), noted.
export TMPDIR=/media/data1/tab-work/shared-musl-loader/tmp
S=/media/data1/tab-work/shared-musl-loader; R=${R:-$S/r2/ci-os}; mkdir -p $R
O=${O:-/media/data1/Project/System/ObfuscationProject/wt/os-shared-musl-loader}
K=/media/data1/Project/System/ObfuscationProject/wt/kernel-shared-loader-support
STC=$HOME/.cache/systoolchain-0.1.0/tc
declare -A T=([x86_64]=x86_64-elf [arm32]=arm-none-eabi [ppc]=powerpc-eabi)
cd $O
echo "start $(date -Is) os=$(git rev-parse --short HEAD) dirty=$(git status --porcelain --untracked-files=no | wc -l) kernel=$(git -C $K rev-parse --short HEAD)" >> $R/summary.txt
run() { local job=$1; shift; local log=$R/$job.log; echo "### $*" >> $log
  "$@" >> $log 2>&1 && return 0
  echo "### RERUN after failure" >> $log; echo "$(date -Is) ci $job rerun: $*" >> $R/reruns.txt; "$@" >> $log 2>&1 && return 0
  echo "$job FAIL: $*" >> $R/summary.txt; return 1; }
for a in ${ARCHES:-x86_64 arm32 ppc}; do
  sdk=$R/sdk-$a; rm -rf $sdk; cp -r $K/build/sdk/$a/debug $sdk
  j=distro-$a; ok=1
  for step in "xmake f -c -y -m debug -a $a --systoolchain_dir=$STC/${T[$a]} --kernel_sdk=$sdk" \
              "xmake -y -b artifact-test" "xmake -y -b kernel-sdk-check" "xmake -y -b uapi-test" "xmake -y -b libc-test"; do
    run $j $step || { ok=0; break; }; done
  [ $ok = 1 ] && [ $a = x86_64 ] && { run $j xmake -y -b compat-test || ok=0; }
  [ $ok = 1 ] && for step in "xmake -y -b distro_image" "xmake -y -b linux-driver-compat" "xmake -y -b rootfs-simplefs" "xmake -y -b rootfs-ext4" \
              "xmake qemu-distro --fs=simplefs --require-native --timeout=90" "xmake tty-sessions-test --timeout=240"; do
    run $j $step || { ok=0; break; }; done
  [ $ok = 1 ] && [ $a = x86_64 ] && { run $j python3 scripts/test_persistent_ext4.py --arch x86_64 --qemu $STC/x86_64-elf/bin/qemu-system-x86_64 \
        --kernel build/x86_64/debug/distro/kernel.bin --rootfs build/x86_64/debug/rootfs.ext4.img --out $R/persistence-$a || ok=0; }
  [ $ok = 1 ] && echo "$j PASS" >> $R/summary.txt
  if [ $a != ppc ]; then
    j=musl-$a; ok=1; m=$R/ports/musl-$a-debug; b=$R/ports/busybox-$a-debug; rm -rf $m $b
    for step in "xmake f -c -y -m debug -a $a --systoolchain_dir=$STC/${T[$a]} --kernel_sdk=$sdk" \
                "xmake port-build --name=musl --arch=$a --mode=debug --archive=$HOME/port-archives/musl-1.2.5.tar.gz --out=$m --jobs=8" \
                "xmake port-build --name=busybox --arch=$a --mode=debug --archive=$HOME/port-archives/busybox-1.37.0.tar.bz2 --musl-build=$m --out=$b --jobs=8"; do
      run $j $step || { ok=0; break; }; done
    if [ $ok = 1 ]; then
      run $j xmake f -y -m debug -a $a --systoolchain_dir=$STC/${T[$a]} --kernel_sdk=$sdk --userland_build=$b \
          --userland_manifest_sha256=$(sha256sum $b/manifest.json | cut -d' ' -f1) || ok=0
      [ $ok = 1 ] && for step in "xmake -y -b kernel-sdk-check" "xmake -y -b distro_image" "xmake -y -b rootfs-ext4" \
                  "xmake qemu-distro --fs=ext4 --require-native --timeout=300" "xmake musl-shell-test --timeout=300"; do
        run $j $step || { ok=0; break; }; done
    fi
    [ $ok = 1 ] && echo "$j PASS $(grep -a '\[musl-shell\]' $R/$j.log | tail -1)" >> $R/summary.txt
  fi
done
echo "done $(date -Is)" >> $R/summary.txt
