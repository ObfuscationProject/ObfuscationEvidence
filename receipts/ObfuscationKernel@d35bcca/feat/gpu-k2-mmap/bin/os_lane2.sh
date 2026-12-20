#!/bin/bash
# ObfuscationOS feat/gpu-k2-gate as the consumer of the feat/gpu-k2-mmap kernel SDK (module ABI 96, UAPI 0.18.0), one
# profile at a time (at most one QEMU from this script). Every profile: configure --kernel_sdk (a copy of the
# kernel lane's export), kernel-sdk-check, driver-modules, distro_image. With GUEST=1 also rootfs-simplefs,
# qemu-distro --fs=simplefs --require-native (acceptance), the seat0 display-input gate
# (scripts/test_display_input.py, which /dev/displayN's move to 240 affects), the same gate with -smp 4 (OK_SMP_KERNEL_CHECKS
# all zero), and with COMPOSITOR=1 the compositor gate (tools/build_compositor.py against the new SDK,
# compositor-fixture-image, scripts/test_compositor.py). Only a host crash (python3/gcc/QEMU segfault) earns a rerun;
# every attempt is recorded.  usage: os_lane2.sh RUN arch...
O=/media/data1/Project/System/ObfuscationProject/wt/os-gpu-k2-gate
K=/media/data1/Project/System/ObfuscationProject/wt/kernel-gpu-k2-mmap
W=/media/data1/tab-work/gpu-k2/restack96
C=/media/data1/tab-work/compositor
KTC=/media/data1/Project/System/ObfuscationProject/ObfuscationKernel/toolchains
KSUM=${KSUM:-$W/kbuild-r1/summary.txt}
STC=$HOME/.cache/systoolchain-0.1.0/tc
OUT=$W/os-$1; mkdir -p $OUT; shift
declare -A T=([i386]=i386-elf [x86_64]=x86_64-elf [aarch64]=aarch64-elf [arm32]=arm-none-eabi [rv64]=riscv64-elf [rv32]=riscv32-elf [loongarch64]=loongarch64-elf [mips]=mips-elf [mips64]=mips64-elf [ppc]=powerpc-eabi)
declare -A Q=([i386]=qemu-system-i386 [x86_64]=qemu-system-x86_64 [aarch64]=qemu-system-aarch64 [arm32]=qemu-system-arm [rv64]=qemu-system-riscv64 [rv32]=qemu-system-riscv32 [loongarch64]=qemu-system-loongarch64 [mips]=qemu-system-mips [mips64]=qemu-system-mips64 [ppc]=qemu-system-ppc)
cd $O; export PYTHONDONTWRITEBYTECODE=1 TMPDIR=$W/tmp
crashed() { grep -aq "failed(-1)\|dumped core\|Segmentation fault\|SIGSEGV\|SIGBUS\|internal compiler error\|signal 11" "$1"; }
build() { local log=$1; shift; local rc
  for try in 1 2 3; do echo "\$ $* (try $try) $(date -Is)" >> $log; timeout 3600 "$@" >> $log 2>&1; rc=$?; [ $rc -eq 0 ] && return 0
    crashed $log || return $rc; echo "RERUN after host crash (try $try rc=$rc)" >> $log; done; return $rc; }
guest() { # label command...   (the harness's last line is PASS/FAIL)
  local label=$1; shift; local log=$OUT/$label.log; local res rc
  for try in 1 2 3; do
    local mark=$(wc -l < $log 2>/dev/null || echo 0)
    echo "\$ $* (try $try) $(date -Is)" >> $log
    "$@" --out $OUT/$label-$try >> $log 2>&1; rc=$?
    res=$(grep -a "^PASS\|^FAIL" $log | tail -1)
    local hc=no; tail -n +$mark $log | grep -aq "failed(-1)\|dumped core\|Segmentation fault\|SIGSEGV\|SIGBUS" && hc=yes
    echo "$label try=$try rc=$rc host_crash=$hc $res $(date -Is)" >> $OUT/summary.txt
    [ $rc -eq 0 ] && return 0
    [ $hc = yes ] || return $rc
  done; return $rc; }
echo "start $(date -Is) os=$(git rev-parse --short HEAD) dirty=$(git status --porcelain | wc -l) kernel=$(git -C $K rev-parse --short HEAD) kdirty=$(git -C $K status --porcelain | wc -l)" >> $OUT/summary.txt
for a in "$@"; do
  until grep -q "^$a-kernel-sdk rc=" $KSUM; do sleep 30; done
  grep -q "^$a-kernel-sdk rc=0" $KSUM || { echo "$a kernel-sdk failed in the kernel lane; skipped" >> $OUT/summary.txt; continue; }
  # Copy the SDK: the kernel lane goes on rebuilding other profiles in the same tree.
  rm -rf $W/sdk/$a; mkdir -p $W/sdk; cp -a $K/build/sdk/$a/debug $W/sdk/$a
  echo "$a sdk manifest: $(python3 -B -c "import json,sys;m=json.load(open(sys.argv[1]));print({k:m.get(k) for k in ('arch','mode','abi_version','module_import_profile')})" $W/sdk/$a/manifest.json 2>&1) exports=$(wc -l < $W/sdk/$a/module/exports.txt) module_files=$(grep -c 'native_module_.*\(chrdev\|_file_\|_user\|anon\|sysfs\)' $W/sdk/$a/module/exports.txt) uapi_minor=$(grep -o 'OK_UAPI_VERSION_MINOR [0-9]*' $W/sdk/$a/include/ok/uapi/syscall.h) display=$(grep -o 'OK_DISPLAY_UAPI_VERSION [0-9]*\|OK_DISPLAY_NODE_MAJOR [0-9]*U' $W/sdk/$a/include/ok/uapi/display.h | tr '\n' ' ')" >> $OUT/summary.txt
  log=$OUT/$a-build.log
  build $log xmake f -c -y -m debug -a $a --systoolchain_dir=$STC/${T[$a]} --kernel_sdk=$W/sdk/$a &&
  build $log xmake -y -b kernel-sdk-check && build $log xmake -y -b driver-modules &&
  build $log xmake -y -b distro_image; rc=$?
  echo "$a build=$rc tries_logged=$(grep -c '(try ' $log) $(date -Is)" >> $OUT/summary.txt; [ $rc -eq 0 ] || continue
  [ "${GUEST:-0}" = 1 ] || continue
  build $log xmake -y -b rootfs-simplefs || { echo "$a rootfs-simplefs failed" >> $OUT/summary.txt; continue; }
  dlog=$OUT/$a-distro.log; for try in 1 2 3; do echo "\$ qemu-distro (try $try) $(date -Is)" >> $dlog
    timeout 1800 xmake qemu-distro --fs=simplefs --require-native --timeout=240 > $OUT/$a-distro-try$try.log 2>&1; drc=$?
    cat $OUT/$a-distro-try$try.log >> $dlog
    echo "$a-qemu-distro try=$try rc=$drc acceptance_pass=$(grep -aq 'acceptance=pass' $OUT/$a-distro-try$try.log && echo 1 || echo 0) modules=$(grep -ac 'OK_DRIVER_MODULE name=.*state=loaded' $OUT/$a-distro-try$try.log) $(date -Is)" >> $OUT/summary.txt
    [ $drc -eq 0 ] && break; crashed $OUT/$a-distro-try$try.log || break; done
  np=(); [ $a = ppc ] && np=(--native-profile)
  common=(--arch $a --qemu $STC/${T[$a]}/bin/${Q[$a]} --kernel build/$a/debug/distro/kernel.bin --rootfs build/$a/debug/rootfs.simplefs.img "${np[@]}")
  guest $a-seat timeout 1800 python3 -B scripts/test_display_input.py "${common[@]}"
  guest $a-seat-smp4 timeout 1800 python3 -B scripts/test_display_input.py "${common[@]}" --smp 4
  [ "${COMPOSITOR:-0}" = 1 ] || continue
  clog=$OUT/$a-compositor-build.log; rm -rf $W/cb/$a
  pc=(); [ $a = ppc ] && pc=(--ppc-clang /usr/lib/llvm-18/bin/clang)
  build $clog python3 -B tools/build_compositor.py build --arch $a --mode debug --musl-build $C/ports/musl-$a-debug \
      --toolchain $KTC/${T[$a]} "${pc[@]}" --kernel-sdk $W/sdk/$a --scanner $C/host-r4/scanner --archives $C/archives --out $W/cb/$a &&
  M=$(sha256sum $W/cb/$a/manifest.json | cut -d' ' -f1) &&
  build $clog xmake f -c -y -m debug -a $a --systoolchain_dir=$STC/${T[$a]} --kernel_sdk=$W/sdk/$a --compositor_build=$W/cb/$a --compositor_manifest_sha256=$M &&
  build $clog xmake -y -b kernel-sdk-check && build $clog xmake -y -b compositor-fixture-image && build $clog xmake -y -b rootfs-simplefs; crc=$?
  echo "$a compositor-image=$crc $(date -Is)" >> $OUT/summary.txt; [ $crc -eq 0 ] || continue
  guest $a-compositor timeout 2400 python3 -B scripts/test_compositor.py --arch $a --qemu $STC/${T[$a]}/bin/${Q[$a]} \
      --kernel build/$a/debug/fixtures/compositor/distro/kernel.bin --rootfs build/$a/debug/rootfs.simplefs.img "${np[@]}"
done
echo "done $(date -Is)" >> $OUT/summary.txt
