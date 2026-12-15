#!/bin/bash
# Kernel CI source-checks, hosted-models and hosted-suite (kernel.yml), the module-loader model, the SDK
# contract tests and the hosted durable-ext4 lanes, from git archives of the merged heads
# ($W/src/ObfuscationKernel with its ObfuscationOS sibling as the SDK consumer). usage: kernel_hosted.sh TAG [lanes]
source /media/data1/tab-work/module-loader-abi87/scripts/env.sh
OUT=$W/khosted-$1; shift; mkdir -p $OUT
cd ${SRC:-$W/src}/ObfuscationKernel
echo "start $(date -Is) kernel=$(cat .archive-commit) os=$(cat ../ObfuscationOS/.archive-commit) lanes=$*" >> $OUT/summary.txt
for lane in "$@"; do case $lane in
 source)
  step $OUT source-ext4-layout python3 scripts/check_ext4_layout.py
  step $OUT source-runtime-split python3 scripts/check_runtime_split.py ;;
 models)
  for s in boot_memory e820_memory fdt_memory physical_map frame_allocator slab page_cache native_page_pool native_mapping_pages mapping_view process_resources irq_wait_time run_queues cpu_topology smp_locks; do
    step $OUT model-$s python3 -B scripts/test_$s.py --sanitize
  done
  for pair in i386,x86_64 aarch64,arm32 rv64,rv32 loongarch64,mips mips64,ppc; do
    step $OUT model-native_vm-${pair/,/-} python3 -B scripts/test_native_vm.py --sanitize --arch $pair
  done ;;
 shards)
  for i in 1 2 3 4 5 6 7 8; do
    rm -rf $OUT/hosted-suite-$i
    python3 -B scripts/hosted_suite.py --output $OUT/hosted-suite-$i --shard $i/8 --jobs 4 --ext4-fixture > $OUT/shard-$i.log 2>&1
    echo "shard $i rc=$? $(grep -a 'hosted suite shard' $OUT/shard-$i.log | tail -1)" >> $OUT/summary.txt
  done ;;
 loader)
  rm -rf $OUT/module-loader-model
  step $OUT module-loader-model python3 -B scripts/test_module_loader.py --output $OUT/module-loader-model --toolchain-root $STC --sanitize
  step $OUT module-exports python3 -B scripts/test_module_exports.py
  step $OUT qemu-runner python3 -B -m unittest discover -s tests/qemu -p 'test_qemu_runner.py' -v ;;
 contracts)
  for t in tests/host/*_sdk_contract_tests.py tests/host/sdk_boot_archive_receipt_tests.py tests/host/test_native_signal_export.py tests/host/module_exports_tests.py; do
    step $OUT contract-$(basename $t .py) python3 -B $t -v
  done ;;
 durable)
  rm -rf $OUT/durable
  step $OUT ext4-durable python3 -B scripts/test_ext4_durable.py --sanitize --output $OUT/durable ;;
esac; done
echo "done $(date -Is)" >> $OUT/summary.txt
