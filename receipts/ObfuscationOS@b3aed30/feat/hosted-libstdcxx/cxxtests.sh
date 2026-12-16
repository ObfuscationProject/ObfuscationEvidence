#!/bin/bash
# cxxtests.sh <outdir> <arch...>: shared-musl guest programs with the C++ probe (stacked OS worktree).
export TMPDIR=/media/data1/tab-work/shared-musl-loader/tmp
S=/media/data1/tab-work/shared-musl-loader; F=${F:-$S/r2}; C=${C:-$S/cxxb}; out=$(readlink -f $1); shift
O=/media/data1/Project/System/ObfuscationProject/wt/os-hosted-libstdcxx
mkdir -p $out
for a in "$@"; do
  tc=$(python3 -c "import json;print(json.load(open('$F/shared/$a-debug/manifest.json'))['tools']['gcc']['path'].rsplit('/bin/',1)[0])")
  extra=(); [ -f $C/$a-debug/manifest.json ] && grep -q '"built-not-executed"' $C/$a-debug/manifest.json && \
    extra=(--libstdcxx-build $C/$a-debug --libstdcxx-manifest-sha256 $(sha256sum $C/$a-debug/manifest.json | cut -d' ' -f1))
  rm -rf $out/$a-debug
  (cd $O && python3 -B tools/build_shared_musl_tests.py --arch $a --mode debug --shared-build $F/shared/$a-debug \
     --shared-manifest-sha256 $(sha256sum $F/shared/$a-debug/manifest.json | cut -d' ' -f1) --toolchain $tc \
     --out $out/$a-debug "${extra[@]}") > $out/$a.log 2>&1 && echo "$a ok cxx=${#extra[@]}" >> $out/summary.txt || \
     echo "$a FAIL $(tail -c 300 $out/$a.log | tr '\n' ' ')" >> $out/summary.txt
done
