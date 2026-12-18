#!/bin/bash
# ObfuscationOS fix/virtio-input-queue against the fix/seat-input-queue kernel SDK, one profile at a time
# (at most one QEMU from this script): configure --kernel_sdk, kernel-sdk-check, driver-modules, distro_image,
# rootfs-simplefs; qemu-distro --fs=simplefs --require-native (regression lane); the seat0 display-input gate
# (scripts/test_display_input.py); the 100-key burst (scripts/test_input_burst.py) with client spin 20 ms (default)
# and 0 (and with BIG=1, 512-record reads with a 100 ms spin, which drain the burst in reads over 64 records). Waits for the kernel lane to export the profile's SDK. A failed guest run is retried up to twice; every
# attempt and its signature are recorded, and only the attempt that passed counts.
# usage: os_lane.sh RUN arch...
O=/media/data1/Project/System/ObfuscationProject/wt/os-virtio-input-queue-r2
K=/media/data1/Project/System/ObfuscationProject/wt/kernel-seat-input-queue
W=/media/data1/tab-work/seat-input-queue
KSUM=${KSUM:-$W/kbuild-b1/summary.txt}
STC=$HOME/.cache/systoolchain-0.1.0/tc
OUT=$W/os-$1; mkdir -p $OUT; shift
declare -A T=([i386]=i386-elf [x86_64]=x86_64-elf [aarch64]=aarch64-elf [arm32]=arm-none-eabi [rv64]=riscv64-elf [rv32]=riscv32-elf [loongarch64]=loongarch64-elf [mips]=mips-elf [mips64]=mips64-elf [ppc]=powerpc-eabi)
declare -A Q=([i386]=qemu-system-i386 [x86_64]=qemu-system-x86_64 [aarch64]=qemu-system-aarch64 [arm32]=qemu-system-arm [rv64]=qemu-system-riscv64 [rv32]=qemu-system-riscv32 [loongarch64]=qemu-system-loongarch64 [mips]=qemu-system-mips [mips64]=qemu-system-mips64 [ppc]=qemu-system-ppc)
cd $O; export PYTHONDONTWRITEBYTECODE=1 TMPDIR=$W/tmp
crashed() { grep -aq "failed(-1)\|dumped core\|Segmentation fault\|SIGSEGV\|internal compiler error\|signal 11" "$1"; }
build() { local log=$1; shift; local rc
  for try in 1 2 3; do echo "\$ $* (try $try) $(date -Is)" >> $log; timeout 3600 "$@" >> $log 2>&1; rc=$?; [ $rc -eq 0 ] && return 0
    crashed $log || return $rc; echo "RERUN after host crash (try $try rc=$rc)" >> $log; done; return $rc; }
guest() { # label command...   (the command's last line is PASS/FAIL)
  local label=$1; shift; local log=$OUT/$label.log; local res rc
  for try in 1 2 3; do
    echo "\$ $* (try $try) $(date -Is)" >> $log
    "$@" --out $OUT/$label-$try >> $log 2>&1; rc=$?
    res=$(grep -a "^PASS\|^FAIL" $log | tail -1)
    echo "$label try=$try rc=$rc qemu_crash=$(crashed $log && echo yes || echo no) $res $(date -Is)" >> $OUT/summary.txt
    [ $rc -eq 0 ] && return 0
  done; return $rc; }
echo "start $(date -Is) os=$(git rev-parse --short HEAD) dirty=$(git status --porcelain | wc -l) kernel=$(git -C $K rev-parse --short HEAD) kdirty=$(git -C $K status --porcelain | wc -l)" >> $OUT/summary.txt
for a in "$@"; do
  until grep -q "^$a-kernel-sdk rc=" $KSUM; do sleep 30; done
  grep -q "^$a-kernel-sdk rc=0" $KSUM || { echo "$a kernel-sdk failed in the kernel lane; skipped" >> $OUT/summary.txt; continue; }
  echo "$a sdk manifest: $(python3 -B -c "import json,sys;m=json.load(open(sys.argv[1]));print({k:m.get(k) for k in ('arch','mode','abi_version','triple')})" $K/build/sdk/$a/debug/manifest.json 2>&1) $(grep -o "input_queue_capacity = [0-9]*" $K/build/sdk/$a/debug/include/ok/display/seat.hpp)" >> $OUT/summary.txt
  log=$OUT/$a-build.log
  build $log xmake f -c -y -m debug -a $a --systoolchain_dir=$STC/${T[$a]} --kernel_sdk=$K/build/sdk/$a/debug &&
  build $log xmake -y -b kernel-sdk-check && build $log xmake -y -b driver-modules &&
  build $log xmake -y -b distro_image && build $log xmake -y -b rootfs-simplefs; rc=$?
  echo "$a build=$rc tries_logged=$(grep -c '(try ' $log) $(date -Is)" >> $OUT/summary.txt; [ $rc -eq 0 ] || continue
  dlog=$OUT/$a-distro.log; for try in 1 2 3; do echo "\$ qemu-distro (try $try) $(date -Is)" >> $dlog
    timeout 1800 xmake qemu-distro --fs=simplefs --require-native --timeout=240 >> $dlog 2>&1; drc=$?
    echo "$a-qemu-distro try=$try rc=$drc acceptance_pass=$(grep -aq 'acceptance=pass' $dlog && echo 1 || echo 0) $(date -Is)" >> $OUT/summary.txt
    [ $drc -eq 0 ] && break; done
  np=(); [ $a = ppc ] && np=(--native-profile)
  bt=(); [ $a = ppc ] && bt=(--timeout 600)
  common=(--arch $a --qemu $STC/${T[$a]}/bin/${Q[$a]} --kernel build/$a/debug/distro/kernel.bin --rootfs build/$a/debug/rootfs.simplefs.img "${np[@]}")
  guest $a-seat timeout 1800 python3 -B scripts/test_display_input.py "${common[@]}"
  guest $a-burst20 timeout 1800 python3 -B scripts/test_input_burst.py "${common[@]}" "${bt[@]}"
  guest $a-burst0 timeout 1800 python3 -B scripts/test_input_burst.py "${common[@]}" --busy-us 0 "${bt[@]}"
  [ -n "$BIG" ] && guest $a-burst512 timeout 1800 python3 -B scripts/test_input_burst.py "${common[@]}" --busy-us 100000 --read-events 512 "${bt[@]}"
done
echo "done $(date -Is)" >> $OUT/summary.txt
