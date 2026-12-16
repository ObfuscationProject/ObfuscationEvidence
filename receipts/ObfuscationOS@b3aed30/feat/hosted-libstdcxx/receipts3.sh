#!/bin/bash
# Round-2 receipts: restack validation (kernel 1423d77 / OS 0292b8c) and the stacked hosted-libstdc++ lanes
# (kernel 141342a / OS b3aed30), with kernel hosted models, SDK contracts and the fast lane.
set -e
S=/media/data1/tab-work/shared-musl-loader; E=/media/data1/Project/System/ObfuscationProject/ObfuscationEvidence/receipts
KA=$E/ObfuscationKernel@1423d77/feat/shared-loader-support; KB=$E/ObfuscationKernel@141342a/feat/shared-loader-support
OR=$E/ObfuscationOS@0292b8c/feat/shared-musl-loader; CR=$E/ObfuscationOS@b3aed30/feat/hosted-libstdcxx
mkdir -p $KA/{build-test,logs,sdk-contracts} $KB/{fast-lane,hosted,sdk-contracts,sdk-builds} \
  $OR/{guest-matrix/results,guest-matrix/serial,guest-matrix/manifests,guest-matrix/logs,ci-os,ci-os-musl-rerun} \
  $CR/{guest-matrix/results,guest-matrix/serial,guest-matrix/manifests,guest-matrix/logs,libstdcxx,interim}
# kernel restack lane (1423d77)
cp $S/r2/kernel-summary.txt $S/bin/kci.sh $KA/build-test/
for f in $S/r2/logs/kernel-*.log; do xz -9 -c $f > $KA/logs/$(basename $f).xz; done
cp $S/r2/sdk-contracts/summary.txt $KA/sdk-contracts/; for f in $S/r2/sdk-contracts/logs/*.log; do xz -9 -c $f > $KA/sdk-contracts/$(basename $f).xz; done
# kernel final (141342a)
cp $S/r3/kernel/summary.txt $KB/fast-lane/; for f in $S/r3/kernel/*.log; do xz -9 -c $f > $KB/fast-lane/$(basename $f).xz; done
mkdir -p $KB/hosted/a59ac48-full $KB/hosted/141342a-affected
cp $S/r3/hosted-suite.log $KB/hosted/a59ac48-full/; cp $S/r3/hosted/summary.json $KB/hosted/a59ac48-full/ 2>/dev/null || true
xz -9 -c $S/r3/hosted/ext4_durable.log > $KB/hosted/a59ac48-full/ext4_durable.log.xz
cp $S/r4/hosted-final.log $KB/hosted/141342a-affected/ 2>/dev/null || true; cp $S/r4/hosted-final/summary.json $KB/hosted/141342a-affected/ 2>/dev/null || true
for f in $S/r4/hosted-final/*.log; do [ -f $f ] && xz -9 -c $f > $KB/hosted/141342a-affected/$(basename $f).xz; done
cp $S/r4/sdk-contracts-final/summary.txt $KB/sdk-contracts/; for f in $S/r4/sdk-contracts-final/logs/*.log; do xz -9 -c $f > $KB/sdk-contracts/$(basename $f).xz; done
mkdir -p $KB/sdk-contracts/ab5c03b; cp $S/r4/sdk-contracts/summary.txt $KB/sdk-contracts/ab5c03b/
cp $S/logs/k3b-sdk.txt $KB/sdk-builds/k3b-sdk.txt
# OS restack lanes and CI
for a in i386 x86_64 aarch64 arm32 rv64 rv32 loongarch64 mips mips64 ppc; do
  for tag in r2 r2b; do d=$S/runs/$a-$tag; [ -d $d ] || continue
    cp $d/result.json $OR/guest-matrix/results/$a-$tag.json; xz -9 -c $d/serial.log > $OR/guest-matrix/serial/$a-$tag.serial.log.xz
    [ -f $S/logs/os-$a-$tag.log ] && xz -9 -c $S/logs/os-$a-$tag.log > $OR/guest-matrix/logs/$a-$tag-lane.log.xz; done
  cp $S/r2/shared/$a-debug/manifest.json $OR/guest-matrix/manifests/$a-shared-musl.json
  cp $S/r2/tests/$a-debug/manifest.json $OR/guest-matrix/manifests/$a-shared-musl-tests.json
  d=$S/runs/$a-r4; cp $d/result.json $CR/guest-matrix/results/$a.json; xz -9 -c $d/serial.log > $CR/guest-matrix/serial/$a.serial.log.xz
  xz -9 -c $S/logs/os-$a-r4.log > $CR/guest-matrix/logs/$a-lane.log.xz
  cp $S/cxxt/$a-debug/manifest.json $CR/guest-matrix/manifests/$a-shared-musl-tests.json
  if [ -f $S/cxxb/$a-debug/manifest.json ]; then cp $S/cxxb/$a-debug/manifest.json $CR/libstdcxx/$a-manifest.json
    for l in configure build install; do [ -f $S/cxxb/$a-debug/work/$l.log ] && xz -9 -c $S/cxxb/$a-debug/work/$l.log > $CR/libstdcxx/$a-$l.log.xz; done; fi
done
cp $S/r2/os-summary.txt $S/r2/build-summary.txt $OR/guest-matrix/
cp $S/r2/ci-os/summary.txt $OR/ci-os/; cp $S/r2/ci-os/reruns.txt $OR/ci-os/ 2>/dev/null || true
for f in $S/r2/ci-os/*.log; do xz -9 -c $f > $OR/ci-os/$(basename $f).xz; done
cp $S/r2/ci-os-musl-rerun/summary.txt $OR/ci-os-musl-rerun/ 2>/dev/null || true
for d in $S/r2/ci-os-musl-rerun/musl-shell-*; do [ -d $d ] && { mkdir -p $OR/ci-os-musl-rerun/$(basename $d); cp $d/result.json $OR/ci-os-musl-rerun/$(basename $d)/; xz -9 -c $d/serial.log > $OR/ci-os-musl-rerun/$(basename $d)/serial.log.xz; }; done
mkdir -p $OR/musl-baseline-main; cp $S/r2/musl-baseline/summary.txt $OR/musl-baseline-main/; xz -9 -c $S/r2/musl-baseline/musl-x86_64.log > $OR/musl-baseline-main/musl-x86_64.log.xz
d=$S/r2/musl-baseline/musl-shell-x86_64-300; cp $d/result.json $OR/musl-baseline-main/; xz -9 -c $d/serial.log > $OR/musl-baseline-main/serial.log.xz
xz -9 -c $S/r2/musl-baseline/musl-arm32.log > $OR/musl-baseline-main/musl-arm32.log.xz
for base in $S/r2/musl-baseline $S/r2/ci-os-musl-rerun; do tgt=$OR/$( [ $base = $S/r2/musl-baseline ] && echo musl-baseline-main || echo ci-os-musl-rerun)/attempts
  for d in $base/attempts/*; do [ -d $d ] || continue; mkdir -p $tgt/$(basename $d); cp $d/result.json $tgt/$(basename $d)/; xz -9 -c $d/serial.log > $tgt/$(basename $d)/serial.log.xz; done; done
for f in $S/r2/ci-os-musl-rerun/*.log; do [ -f $f ] && xz -9 -c $f > $OR/ci-os-musl-rerun/$(basename $f).xz; done
mkdir -p $CR/libstdcxx/i386-blocker; for l in configure build; do xz -9 -c $S/cxxb/i386-debug/work/$l.log > $CR/libstdcxx/i386-blocker/$l.log.xz; done
cp $S/cxx-fail/i386-debug-sizet/manifest.json $CR/libstdcxx/i386-blocker/sizet-probe-manifest.json 2>/dev/null || true; for l in $S/cxx-fail/i386-debug-sizet/work/*.log; do [ -f $l ] && xz -9 -c $l > $CR/libstdcxx/i386-blocker/sizet-probe-$(basename $l).xz; done
cp $S/r4/os-summary.txt $CR/guest-matrix/summary.txt; cp $S/cxxb/summary.txt $CR/libstdcxx/build-summary.txt
cp $S/cxxt/summary.txt $CR/guest-matrix/build-summary.txt
cp $S/r3/os-summary.txt $CR/interim/r3-os-summary.txt; cp $S/r3old/os-summary.txt $CR/interim/r3old-summary.txt 2>/dev/null || true
for d in $S/r3old/rv64-r3-tls-offset $S/runs/ppc-r3 $S/runs/mips-r3; do [ -d $d ] && { mkdir -p $CR/interim/$(basename $d); cp $d/result.json $CR/interim/$(basename $d)/; xz -9 -c $d/serial.log > $CR/interim/$(basename $d)/serial.log.xz; }; done
grep -a "2026-12-16" $S/logs/reruns.txt > $OR/guest-matrix/reruns.txt || true; cp $OR/guest-matrix/reruns.txt $CR/guest-matrix/reruns.txt
cp $S/bin/osrun.sh $S/bin/osfinal.sh $S/bin/final_shared.sh $S/bin/ci_os.sh $S/bin/musl_only.sh $S/bin/sdk_contracts.sh $OR/
cp $S/bin/r4.sh $S/bin/r4plan.sh $S/bin/musl_baseline.sh $S/bin/receipts3.sh $S/bin/cxxbuild.sh $S/bin/cxxtests.sh $S/bin/after_ci.sh $CR/
for r in KA KB OR CR; do eval cp $S/readme/$r.md \$$r/README.md; done
echo assembled
