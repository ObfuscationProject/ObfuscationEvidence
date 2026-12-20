#!/bin/bash
# SDK contract tests on clean git archives of both heads (no build products, no other checkouts).
W=/media/data1/tab-work/gpu-k2/signals
K=/media/data1/Project/System/ObfuscationProject/wt/kernel-gpu-k2-signals
O=/media/data1/Project/System/ObfuscationProject/wt/os-gpu-k2-signals
OUT=$W/sdk-contracts-$1; rm -rf $OUT; mkdir -p $OUT/src/ObfuscationKernel $OUT/src/ObfuscationOS $OUT/logs
export PYTHONDONTWRITEBYTECODE=1 TMPDIR=$W/tmp
git -C $K archive HEAD | tar -x -C $OUT/src/ObfuscationKernel
git -C $O archive HEAD | tar -x -C $OUT/src/ObfuscationOS
echo "kernel=$(git -C $K rev-parse --short HEAD) os=$(git -C $O rev-parse --short HEAD)" > $OUT/summary.txt
cd $OUT/src/ObfuscationKernel
# A run that dies on a signal (python3 segfaults on this host) is rerun, up to three tries; each try is logged.
run() { local n=$1; shift; local rc
  for try in 1 2 3; do "$@" > $OUT/logs/$n.try$try.log 2>&1; rc=$?; cp $OUT/logs/$n.try$try.log $OUT/logs/$n.log
    [ $rc -lt 128 ] && break; echo "$n try=$try rc=$rc (host crash, rerun)" >> $OUT/summary.txt; done; return $rc; }
for t in tests/host/*_sdk_contract_tests.py tests/host/module_exports_tests.py; do n=$(basename $t .py)
  run $n python3 -B $t -v; echo "$n rc=$? $(tail -3 $OUT/logs/$n.log | tr '\n' ' ')" >> $OUT/summary.txt; done
run sdk_boot_archive_receipt_tests python3 -B tests/host/sdk_boot_archive_receipt_tests.py --exporter tools/export_sdk.py
echo "receipt rc=$? $(tail -3 $OUT/logs/sdk_boot_archive_receipt_tests.log | tr '\n' ' ')" >> $OUT/summary.txt
run test_native_signal_export python3 -B tests/host/test_native_signal_export.py
echo "signal_export rc=$? $(tail -3 $OUT/logs/test_native_signal_export.log | tr '\n' ' ')" >> $OUT/summary.txt
for t in tests/host/test_terminal_poweroff_export.py tests/host/test_terminal_reboot_export.py; do n=$(basename $t .py)
  run $n python3 -B $t; echo "$n rc=$? $(tail -3 $OUT/logs/$n.log | tr '\n' ' ')" >> $OUT/summary.txt; done
echo done >> $OUT/summary.txt
