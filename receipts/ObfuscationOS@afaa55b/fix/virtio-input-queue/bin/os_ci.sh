#!/bin/bash
# OS GitHub CI (.github/workflows/ci.yml) reproduced locally against the kernel worktree's SDKs; one QEMU at a time.
# usage: os_ci.sh TAG [distro|musl] arch...
O=${O_TREE:?}
K=${K_TREE:?}
STC=$HOME/.cache/systoolchain-0.1.0/tc
OUT=/media/data1/tab-work/desktop-apps/osci-$1; mkdir -p $OUT; lane=$2; shift 2
declare -A T=([x86_64]=x86_64-elf [arm32]=arm-none-eabi [ppc]=powerpc-eabi)
cd $O
export PYTHONDONTWRITEBYTECODE=1 TMPDIR=/media/data1/tab-work/desktop-apps/tmp
step() { local label=$1; shift; local log=$OUT/$label.log; local rc
  for try in 1 2 3; do echo "\$ $* (try $try)" >> $log; "$@" >> $log 2>&1; rc=$?; [ $rc -eq 0 ] && break
    echo "--- failed try $try rc=$rc at $(date -Is); host crash captures so far: $(dmesg 2>/dev/null | grep -c CaptureCrash)" >> $log
    case $label in *artifact-test) echo "--- diagnosis: the unittest discovery alone (failures only)" >> $log
      python3 -B -m unittest discover -s tests/tools -p 'test_*.py' 2>&1 | grep -a -A25 "^FAIL:\|^ERROR:\|^Ran \|^FAILED\|Traceback" | head -150 >> $log;; esac
  done
  echo "$label rc=$rc tries=$try" >> $OUT/summary.txt; return $rc; }
echo "start $(date -Is) os=$(git rev-parse --short HEAD) dirty=$(git status --porcelain | wc -l) kernel=$(git -C $K rev-parse --short HEAD) lane=$lane $*" >> $OUT/summary.txt
for a in "$@"; do
  sdk=$K/build/sdk/$a/debug; cfg="xmake f -y -m debug -a $a --systoolchain_dir=$STC/${T[$a]} --kernel_sdk=$sdk"
  if [ $lane = distro ]; then
    step $a-configure $cfg -c || continue
    # artifact-test: the same discovery run directly with visible output (artifact_discovery.sh)
    step $a-kernel-sdk-check xmake -y -b kernel-sdk-check
    step $a-uapi-test xmake -y -b uapi-test
    step $a-libc-test xmake -y -b libc-test
    [ $a = x86_64 ] && step $a-compat-test xmake -y -b compat-test
    step $a-distro_image xmake -y -b distro_image
    step $a-linux-driver-compat xmake -y -b linux-driver-compat
    step $a-rootfs-simplefs xmake -y -b rootfs-simplefs
    step $a-rootfs-ext4 xmake -y -b rootfs-ext4
    step $a-qemu-distro xmake qemu-distro --fs=simplefs --require-native --timeout=90
    step $a-tty-sessions xmake tty-sessions-test --timeout=240
    if [ $a = x86_64 ]; then rm -rf build/x86_64/debug/persistence
      step $a-persistent-ext4 python3 scripts/test_persistent_ext4.py --arch x86_64 --qemu /usr/bin/qemu-system-x86_64 \
        --kernel build/x86_64/debug/distro/kernel.bin --rootfs build/x86_64/debug/rootfs.ext4.img --out build/x86_64/debug/persistence; fi
  else
    musl=$(python3 -B tools/ports.py fetch --name musl --dir $HOME/port-archives); bb=$(python3 -B tools/ports.py fetch --name busybox --dir $HOME/port-archives)
    step $a-configure $cfg -c || continue
    rm -rf build/ports/musl-$a-debug build/ports/busybox-$a-debug
    step $a-port-musl xmake port-build --name=musl --arch=$a --mode=debug --archive=$musl --out=build/ports/musl-$a-debug --jobs=8
    step $a-port-busybox xmake port-build --name=busybox --arch=$a --mode=debug --archive=$bb --musl-build=build/ports/musl-$a-debug --out=build/ports/busybox-$a-debug --jobs=8
    b=build/ports/busybox-$a-debug
    step $a-configure-userland $cfg --userland_build=$b --userland_manifest_sha256=$(sha256sum $b/manifest.json | cut -d' ' -f1)
    step $a-kernel-sdk-check xmake -y -b kernel-sdk-check
    step $a-distro_image xmake -y -b distro_image
    step $a-rootfs-ext4 xmake -y -b rootfs-ext4
    step $a-qemu-distro-ext4 xmake qemu-distro --fs=ext4 --require-native --timeout=300
    step $a-musl-shell xmake musl-shell-test --timeout=300 ||
      step $a-musl-shell-900 xmake musl-shell-test --timeout=900
    cp build/$a/debug/musl-shell/result.json $OUT/$a-musl-shell-result.json 2>/dev/null
  fi
done
echo "done $(date -Is)" >> $OUT/summary.txt
