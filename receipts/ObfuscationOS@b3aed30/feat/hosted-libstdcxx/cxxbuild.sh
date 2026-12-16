#!/bin/bash
# cxxbuild.sh <outdir> <arch...>: libstdc++ builds against $F/shared (rerun once on failure).
export TMPDIR=/media/data1/tab-work/shared-musl-loader/tmp
S=/media/data1/tab-work/shared-musl-loader; F=${F:-$S/r2}; out=$(readlink -f $1); shift
O=/media/data1/Project/System/ObfuscationProject/wt/os-hosted-libstdcxx
mkdir -p $out
for a in "$@"; do
  tc=$(python3 -c "import json;print(json.load(open('$F/shared/$a-debug/manifest.json'))['tools']['gcc']['path'].rsplit('/bin/',1)[0])")
  for try in 1 2; do
    rm -rf $out/$a-debug
    (cd $O && python3 -B tools/build_libstdcxx.py --arch $a --mode debug --archive /home/tab/port-archives/gcc-14.2.0.tar.xz \
      --shared-build $F/shared/$a-debug --shared-manifest-sha256 $(sha256sum $F/shared/$a-debug/manifest.json | cut -d' ' -f1) \
      --toolchain $tc --out $out/$a-debug --jobs ${JOBS:-8}) > $out/$a.log 2>&1 && { echo "$a ok try=$try" >> $out/summary.txt; break; }
    echo "$a FAIL try=$try $(tail -1 $out/$a.log)" >> $out/summary.txt
  done
done
