#!/bin/bash
# Alternate arm32 musl-shell-test runs on main (b6b03c1 + kernel 608d891 SDK) and the branch (9446df3 + f97e3aa
# SDK), keeping every result and serial. One QEMU at a time. usage: musl_ab.sh TAG ROUNDS
# MUSL_TIMEOUT overrides the guest timeout (CI uses 300).
source /media/data1/tab-work/module-loader-abi87/scripts/env.sh
OUT=$W/muslab-$1; mkdir -p $OUT
for r in $(seq 1 $2); do
  for side in main branch; do
    [ $side = main ] && C=$W/main-check/o || C=$W/os-musl
    cd $C; log=$OUT/$side-$r.log
    $W/scripts/sighup_default.py timeout 1800 xmake musl-shell-test --timeout=${MUSL_TIMEOUT:-300} > $log 2>&1; rc=$?
    cp build/arm32/debug/musl-shell/result.json $OUT/$side-$r-result.json 2>/dev/null
    cp build/arm32/debug/musl-shell/serial.log $OUT/$side-$r-serial.log 2>/dev/null
    st=$(python3 -c "import json;r=json.load(open('$OUT/$side-$r-result.json'));print(r['status'], r.get('failure'))" 2>/dev/null)
    echo "$side round $r rc=$rc result=[$st] checks=$(grep -ac OK_MUSL_SH_CHECK $OUT/$side-$r-serial.log) last=$(grep -a OK_MUSL_SH_CHECK $OUT/$side-$r-serial.log | tail -1)" >> $OUT/summary.txt
  done
done
echo "done $(date -Is)" >> $OUT/summary.txt
