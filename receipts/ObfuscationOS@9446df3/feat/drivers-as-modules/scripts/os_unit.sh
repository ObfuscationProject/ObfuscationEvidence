#!/bin/bash
# OS unit tests (tests/tools, unittest) one file per process against one exported SDK, from an archive copy.
# A file whose run ends without a unittest verdict (host python crash) is rerun once. usage: os_unit.sh TAG ARCH
source /media/data1/tab-work/module-loader-abi87/scripts/env.sh
C=$W/os-unit; D=$W/osunit-$1-$2; mkdir -p $D; cd $C
export OK_TEST_KERNEL_SDK=$W/sdk/$2/debug OK_TEST_KERNEL_ARCH=$2 OK_TEST_KERNEL_MODE=debug
echo "start $(date -Is) os=archive-$(cat .archive-commit) sdk=$OK_TEST_KERNEL_SDK" > $D/summary.txt
for f in tests/tools/test_*.py; do n=$(basename $f .py)
  for try in 1 2; do $W/scripts/sighup_default.py timeout 900 python3 -B -m unittest discover -s tests/tools -p "$n.py" > $D/$n.$try.log 2>&1; rc=$?
    grep -aq "^OK\|^FAILED\|NO TESTS RAN" $D/$n.$try.log && break; echo "$n try $try rc=$rc no verdict" >> $D/reruns.txt; done
  echo "$n tries=$try rc=$rc $(grep -a '^Ran\|^OK\|^FAILED\|NO TESTS' $D/$n.$try.log | tr '\n' ' ')" >> $D/summary.txt
done
echo "done $(date -Is)" >> $D/summary.txt
