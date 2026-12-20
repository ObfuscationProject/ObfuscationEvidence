#!/bin/bash
# Negative check: OS main (a detached clone) refuses the module ABI 96 SDK exported by the kernel build lane.
W=/media/data1/tab-work/gpu-k2/restack96; O=$W/os-main; OUT=$W/negative; mkdir -p $OUT
STC=$HOME/.cache/systoolchain-0.1.0/tc; export PYTHONDONTWRITEBYTECODE=1 TMPDIR=$W/tmp
until [ -f $W/sdk/x86_64/manifest.json ]; do sleep 30; done
cd $O; echo "os=$(git rev-parse --short HEAD) sdk_abi=$(python3 -B -c 'import json,sys;print(json.load(open(sys.argv[1]))["abi_version"])' $W/sdk/x86_64/manifest.json)" > $OUT/summary.txt
python3 -B -c 'import sys; sys.path.insert(0, "tools"); import kernel_sdk; kernel_sdk.validate_sdk(__import__("pathlib").Path(sys.argv[1]), "x86_64", "debug")' $W/sdk/x86_64 > $OUT/validate.log 2>&1
echo "validate_sdk rc=$? $(tail -1 $OUT/validate.log)" >> $OUT/summary.txt
xmake f -c -y -m debug -a x86_64 --systoolchain_dir=$STC/x86_64-elf --kernel_sdk=$W/sdk/x86_64 > $OUT/configure.log 2>&1
echo "configure rc=$? $(tail -1 $OUT/configure.log)" >> $OUT/summary.txt
xmake -y -b kernel-sdk-check > $OUT/check.log 2>&1
echo "kernel-sdk-check rc=$? $(grep -a 'ABI\|error' $OUT/check.log | tail -1)" >> $OUT/summary.txt
