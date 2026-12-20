#!/bin/bash
# Kernel CI hosted-models matrix (scope=model, ASan+UBSan, host g++) plus module_memory, the ten-profile module
# loader model (cross compilers, no QEMU), the SDK export/import contract model and the QEMU runner unit tests,
# then the hosted-suite shards given (as CI runs them: --ext4-fixture, no toolchain root, so no QEMU).
# usage: k_models.sh RUN [shard...]   A runner is rerun only after a recorded host crash.
K=/media/data1/tab-work/gpu-k2/restack96/kernel-suite
W=/media/data1/tab-work/gpu-k2/restack96
STC=$HOME/.cache/systoolchain-0.1.0/tc
OUT=$W/kmodels-$1; mkdir -p $OUT; shift
cd $K; export PYTHONDONTWRITEBYTECODE=1 TMPDIR=$W/tmp
crashed() { grep -aq "failed(-1)\|dumped core\|Segmentation fault\|SIGSEGV\|internal compiler error\|signal 11" "$1"; }
step() { local label=$1; shift; local log=$OUT/$label.log; local rc
  for try in 1 2 3; do echo "\$ $* (try $try) $(date -Is)" >> $log; timeout 7200 "$@" >> $log 2>&1; rc=$?; [ $rc -eq 0 ] && break
    crashed $log || break; echo "RERUN after host crash (try $try rc=$rc)" >> $log; done
  echo "$label rc=$rc tries=$try $(tail -1 $log | cut -c1-160) $(date -Is)" >> $OUT/summary.txt; return $rc; }
echo "start $(date -Is) kernel=$(git rev-parse --short HEAD) dirty=$(git status --porcelain | wc -l)" >> $OUT/summary.txt
step check_runtime_split python3 -B scripts/check_runtime_split.py
step check_ext4_layout python3 -B scripts/check_ext4_layout.py
for s in kernel_mappings kernel_tasks module_memory module_files boot_memory e820_memory fdt_memory physical_map frame_allocator slab page_cache native_page_pool \
         native_mapping_pages mapping_view process_resources irq_wait_time run_queues cpu_topology smp_locks; do
  step model-$s python3 -B scripts/test_$s.py --sanitize
done
for pair in i386,x86_64 aarch64,arm32 rv64,rv32 loongarch64,mips mips64,ppc; do
  step model-native_vm-$pair python3 -B scripts/test_native_vm.py --sanitize --arch $pair
done
rm -rf $OUT/out-module_loader; step model-module_loader python3 -B scripts/test_module_loader.py --sanitize --toolchain-root $STC --output $OUT/out-module_loader
step model-module_exports python3 -B scripts/test_module_exports.py
step qemu-runner-units python3 -B tests/qemu/test_qemu_runner.py
for i in "$@"; do
  rm -rf $OUT/shard-$i
  python3 -B scripts/hosted_suite.py --output $OUT/shard-$i --shard $i/8 --jobs 4 --timeout 7200 --ext4-fixture > $OUT/shard-$i.log 2>&1
  echo "shard $i rc=$? $(grep -a 'hosted suite shard' $OUT/shard-$i.log | tail -1) $(date -Is)" >> $OUT/summary.txt
done
echo "done $(date -Is)" >> $OUT/summary.txt
