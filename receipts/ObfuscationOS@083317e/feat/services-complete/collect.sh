#!/bin/bash
# Copy the final evidence into ObfuscationEvidence receipts (local commit only).
set -eu
W=/media/data1/tab-work/services-complete
OS=/media/data1/Project/System/ObfuscationProject/wt/os-services-complete
K=/media/data1/Project/System/ObfuscationProject/wt/kernel-main-sdk-services
KP=/media/data1/Project/System/ObfuscationProject/wt/kernel-main-sdk-services-pcpower
E=/media/data1/Project/System/ObfuscationProject/ObfuscationEvidence
SHA=083317e
R=$E/receipts/ObfuscationOS@$SHA/feat/services-complete
rm -rf $R; mkdir -p $R
for gate in $(ls $W/final); do
  mkdir -p $R/$gate
  for f in $W/final/$gate/*.out; do a=$(basename $f .out); xz -9c $f > $R/$gate/$a.out.xz; done
  for d in $W/final/$gate/*/; do
    a=$(basename $d); mkdir -p $R/$gate/$a
    for f in $d*; do
      case $f in
        *.json|*.txt) cp $f $R/$gate/$a/ ;;
        *.log|*.ppm) xz -9c $f > $R/$gate/$a/$(basename $f).xz ;;
      esac
    done
  done
done
mkdir -p $R/hosted
cp $W/logs/final.log $R/run-1.log; cp $W/logs/final2.log $R/run-2.log; cp $W/logs/hosted-fat-rerun.log $R/hosted/fat-media-rerun.log 2>/dev/null || true
cp $W/build_mm2.sh $W/final2.sh $W/collect.sh $W/export_sdks.sh $W/build_images.sh $W/build_mm.sh $W/build_netfixture.sh $W/run_gate.sh $W/run_net.sh $W/final.sh $R/
mkdir -p $R/hosted; xz -9c $W/logs/hosted-all.log > $R/hosted/unittest-discover.log.xz
{
  echo '{'
  echo '  "os_head": "'$(git -C $OS rev-parse HEAD)'",'
  echo '  "kernel_head": "'$(git -C $K rev-parse HEAD)'",'
  echo '  "sdk_manifests": {'
  for a in x86_64 i386 aarch64 arm32 rv64 rv32 loongarch64 mips mips64 ppc; do
    echo '    "'$a'": "'$(sha256sum $K/build/sdk/$a/debug/manifest.json | cut -c1-64)'",'
  done
  echo '    "x86_64-pcpower": "'$(sha256sum $KP/build/sdk/x86_64/debug/manifest.json | cut -c1-64)'"'
  echo '  },'
  echo '  "images": {'
  first=1
  for d in $W/images/*/; do
    n=$(basename $d)
    for f in $d*; do [ $first = 1 ] || echo ','; first=0; printf '    "%s/%s": "%s"' $n $(basename $f) $(sha256sum $f | cut -c1-64); done
  done
  echo; echo '  },'
  echo '  "net_fixtures": {'
  first=1
  for d in $W/netfix/*/; do n=$(basename $d); [ $first = 1 ] || echo ','; first=0; printf '    "%s": "%s"' $n $(sha256sum $d/kernel.bin | cut -c1-64); done
  echo; echo '  }'
  echo '}'
} > $R/hashes.json
echo $R
