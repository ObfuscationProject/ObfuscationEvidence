#!/bin/bash
# SDK contract tests on clean git archives of both heads (no build products, no other checkouts).
W=/media/data1/tab-work/desktop-apps/kernel
K=${KTREE:-/media/data1/Project/System/ObfuscationProject/wt/kernel-ext4-names-sockets}
O=/media/data1/Project/System/ObfuscationProject/ObfuscationOS
OUT=$W/sdk-contracts-$1; rm -rf $OUT; mkdir -p $OUT/src/ObfuscationKernel $OUT/src/ObfuscationOS $OUT/logs
export PYTHONDONTWRITEBYTECODE=1 TMPDIR=/media/data1/tab-work/desktop-apps/tmp
git -C $K archive HEAD | tar -x -C $OUT/src/ObfuscationKernel
git -C $O archive HEAD | tar -x -C $OUT/src/ObfuscationOS
echo "kernel=$(git -C $K rev-parse --short HEAD) os=$(git -C $O rev-parse --short HEAD)" > $OUT/summary.txt
cd $OUT/src/ObfuscationKernel
for t in tests/host/*_sdk_contract_tests.py; do n=$(basename $t .py)
  python3 -B $t -v > $OUT/logs/$n.log 2>&1; echo "$n rc=$? $(tail -3 $OUT/logs/$n.log | tr '\n' ' ')" >> $OUT/summary.txt; done
python3 -B tests/host/sdk_boot_archive_receipt_tests.py --exporter tools/export_sdk.py > $OUT/logs/sdk_boot_archive_receipt_tests.log 2>&1
echo "receipt rc=$? $(tail -3 $OUT/logs/sdk_boot_archive_receipt_tests.log | tr '\n' ' ')" >> $OUT/summary.txt
python3 -B tests/host/test_native_signal_export.py > $OUT/logs/test_native_signal_export.log 2>&1
echo "signal_export rc=$? $(tail -3 $OUT/logs/test_native_signal_export.log | tr '\n' ' ')" >> $OUT/summary.txt
