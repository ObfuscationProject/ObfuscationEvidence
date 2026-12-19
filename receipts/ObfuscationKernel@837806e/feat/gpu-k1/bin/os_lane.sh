#!/bin/bash
# ObfuscationOS feat/gpu-k1-sdk (3037b3c, "sdk: require module ABI 94", detached throwaway checkout) as a consumer of the feat/gpu-k1 kernel SDK, one profile
# at a time (at most one QEMU from this script): configure --kernel_sdk, kernel-sdk-check, driver-modules,
# distro_image; with GUEST=1 also rootfs-simplefs and qemu-distro --fs=simplefs --require-native, which loads the
# OS driver modules through the changed loader. Waits for the kernel lane to export the profile's SDK. A failed
# guest run is retried up to twice; every attempt is recorded and only a passing one counts.
# usage: os_lane.sh RUN arch...
O=/media/data1/tab-work/gpu-k1/os-main
K=/media/data1/Project/System/ObfuscationProject/wt/kernel-gpu-k1
W=/media/data1/tab-work/gpu-k1
KSUM=${KSUM:-$W/kbuild-r1/summary.txt}
STC=$HOME/.cache/systoolchain-0.1.0/tc
OUT=$W/os-$1; mkdir -p $OUT; shift
declare -A T=([i386]=i386-elf [x86_64]=x86_64-elf [aarch64]=aarch64-elf [arm32]=arm-none-eabi [rv64]=riscv64-elf [rv32]=riscv32-elf [loongarch64]=loongarch64-elf [mips]=mips-elf [mips64]=mips64-elf [ppc]=powerpc-eabi)
cd $O; export PYTHONDONTWRITEBYTECODE=1 TMPDIR=$W/tmp
crashed() { grep -aq "failed(-1)\|dumped core\|Segmentation fault\|SIGSEGV\|internal compiler error\|signal 11" "$1"; }
build() { local log=$1; shift; local rc
  for try in 1 2 3; do echo "\$ $* (try $try) $(date -Is)" >> $log; timeout 3600 "$@" >> $log 2>&1; rc=$?; [ $rc -eq 0 ] && return 0
    crashed $log || return $rc; echo "RERUN after host crash (try $try rc=$rc)" >> $log; done; return $rc; }
echo "start $(date -Is) os=$(git rev-parse --short HEAD) dirty=$(git status --porcelain | wc -l) kernel=$(git -C $K rev-parse --short HEAD) kdirty=$(git -C $K status --porcelain | wc -l)" >> $OUT/summary.txt
for a in "$@"; do
  until grep -q "^$a-kernel-sdk rc=" $KSUM; do sleep 30; done
  grep -q "^$a-kernel-sdk rc=0" $KSUM || { echo "$a kernel-sdk failed in the kernel lane; skipped" >> $OUT/summary.txt; continue; }
  # Copy the SDK: the kernel lane goes on rebuilding other profiles in the same tree.
  rm -rf $W/sdk/$a; mkdir -p $W/sdk; cp -a $K/build/sdk/$a/debug $W/sdk/$a
  echo "$a sdk manifest: $(python3 -B -c "import json,sys;m=json.load(open(sys.argv[1]));print({k:m.get(k) for k in ('arch','mode','abi_version','module_profile','module_import_profile')})" $W/sdk/$a/manifest.json 2>&1) exports=$(wc -l < $W/sdk/$a/module/exports.txt) module_services=$(grep -c native_module_ $W/sdk/$a/module/exports.txt) mappings=$(grep -c 'native_module_vmap\|native_module_ioremap' $W/sdk/$a/module/exports.txt) tasks=$(grep -c 'native_module_task_\|native_module_rcu_\|native_module_queue_work' $W/sdk/$a/module/exports.txt)" >> $OUT/summary.txt
  log=$OUT/$a-build.log
  build $log xmake f -c -y -m debug -a $a --systoolchain_dir=$STC/${T[$a]} --kernel_sdk=$W/sdk/$a &&
  build $log xmake -y -b kernel-sdk-check && build $log xmake -y -b driver-modules &&
  build $log xmake -y -b distro_image; rc=$?
  echo "$a build=$rc tries_logged=$(grep -c '(try ' $log) $(date -Is)" >> $OUT/summary.txt; [ $rc -eq 0 ] || continue
  [ "${GUEST:-0}" = 1 ] || continue
  build $log xmake -y -b rootfs-simplefs || { echo "$a rootfs-simplefs failed" >> $OUT/summary.txt; continue; }
  dlog=$OUT/$a-distro.log; for try in 1 2 3 4 5; do echo "\$ qemu-distro (try $try) $(date -Is)" >> $dlog
    timeout 1800 xmake qemu-distro --fs=simplefs --require-native --timeout=240 > $OUT/$a-distro-try$try.log 2>&1; drc=$?
    cat $OUT/$a-distro-try$try.log >> $dlog
    echo "$a-qemu-distro try=$try rc=$drc acceptance_pass=$(grep -aq 'acceptance=pass' $OUT/$a-distro-try$try.log && echo 1 || echo 0) modules=$(grep -ac 'OK_DRIVER_MODULE name=.*state=loaded' $OUT/$a-distro-try$try.log) code_sync=$(grep -ao 'OK_DRIVER_MODULE code_sync=[a-z]*' $OUT/$a-distro-try$try.log | tail -1) $(date -Is)" >> $OUT/summary.txt
    grep -ah "OK_MODULE_SERVICES\|OK_MODULE_MAPPINGS\|OK_MODULE_TASKS\|OK_TEST_PASS\|OK_TEST_FAIL\|OK_NATIVE startup" $OUT/$a-distro-try$try.log | sed "s/^/$a try$try /" >> $OUT/markers.txt
    [ $drc -eq 0 ] && break
    # Only a host crash (a python3, gcc or QEMU segfault) earns another try, after a pause.
    crashed $OUT/$a-distro-try$try.log || break; echo "$a-qemu-distro try=$try host crash, rerun" >> $OUT/summary.txt; sleep 60; done
done
echo "done $(date -Is)" >> $OUT/summary.txt
