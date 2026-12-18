#!/bin/bash
# Hosted desktop tests (model scope), plain and sanitized, retried on host crashes; each try recorded.
W=/media/data1/tab-work/lark-names; IN=/media/data1/tab-work/desktop-apps; OS=/media/data1/Project/System/ObfuscationProject/wt/os-desktop-apps
export PYTHONDONTWRITEBYTECODE=1 TMPDIR=$W/tmp
name=$1; shift
for try in 1 2 3; do
  python3 -B $OS/tests/desktop/run_host_tests.py --archives $IN/archives --fonts $IN/fonts-r --scanner $IN/scanner \
    --output $W/$name-$try "$@" > $W/logs/$name-$try.log 2>&1
  rc=$?
  echo "$name try=$try rc=$rc $(tail -1 $W/logs/$name-$try.log | cut -c1-200) $(date -Is)" >> $W/logs/host-summary.txt
  [ $rc -eq 0 ] && break
done
