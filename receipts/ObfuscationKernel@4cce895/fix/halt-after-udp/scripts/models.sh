#!/bin/bash
# models.sh: CI hosted-models lane (python3 -B scripts/test_<suite>.py --sanitize [args]) of $W, sequential.
# A run that dies with a host crash signature is rerun once and noted in crashes.txt.
W=/media/data1/Project/System/ObfuscationProject/wt/kernel-halt-after-udp; S=/media/data1/tab-work/halt-after-udp
R=$S/models.txt; mkdir -p $S/models; : > $R; echo "start $(date -Is) kernel=$(git -C $W rev-parse --short HEAD)" >> $R
run() {
  name=$1; shift; log=$S/models/$name.log
  for try in 1 2; do
    (cd $W && python3 -B scripts/test_${1}.py --sanitize "${@:2}") > $log 2>&1; rc=$?
    [ $rc -ne 0 ] && [ $try = 1 ] && grep -aqE "Segmentation fault|internal compiler error|SIGSEGV|returncode=-11|core dumped" $log && { echo "$(date -Is) host-crash $name -> rerun" >> $S/crashes.txt; continue; }
    break
  done
  echo "$name rc=$rc $(tail -1 $log | cut -c1-150)" >> $R
}
for s in boot_memory e820_memory fdt_memory physical_map frame_allocator slab page_cache native_page_pool native_mapping_pages mapping_view process_resources irq_wait_time run_queues cpu_topology smp_locks; do run $s $s; done
run native_vm-i386,x86_64 native_vm --arch i386,x86_64
run native_vm-aarch64,arm32 native_vm --arch aarch64,arm32
run native_vm-rv64,rv32 native_vm --arch rv64,rv32
run native_vm-loongarch64,mips native_vm --arch loongarch64,mips
run native_vm-mips64,ppc native_vm --arch mips64,ppc
echo "done $(date -Is)" >> $R
