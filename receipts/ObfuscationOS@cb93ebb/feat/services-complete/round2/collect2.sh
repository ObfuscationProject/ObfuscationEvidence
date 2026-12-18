#!/bin/bash
set -eu
W=/media/data1/tab-work/services-complete
E=/media/data1/Project/System/ObfuscationProject/ObfuscationEvidence/receipts
pack() { # source-dir dest-dir
  mkdir -p $2
  for f in $1/*; do
    [ -f "$f" ] || continue
    case $f in *.json|*.txt) cp $f $2/ ;; *) xz -9c $f > $2/$(basename $f).xz ;; esac
  done
}
A=$E/ObfuscationKernel@d837a59/fix/module-load-credentials; rm -rf $A; mkdir -p $A
pack $W/kA $A/build-and-test; cp $W/logs/kA-bat.log $A/build-and-test-summary.txt
cp $W/logs/kA-hosted.log $A/hosted-models.txt; pack $W/kA-os $A/os-drivers-as-modules
cp $W/logs/kA-os.log $A/os-drivers-as-modules-summary.txt; grep -A1 "A rv32" $W/logs/chain2.log >> $A/os-drivers-as-modules-summary.txt
B=$E/ObfuscationKernel@d0612a0/fix/durable-persistent-sync; rm -rf $B; mkdir -p $B
pack $W/kB $B/build-and-test; cp $W/logs/kB-bat.log $B/build-and-test-summary.txt
cp $W/logs/kB-hosted.log $B/hosted-models.txt; xz -9c $W/logs/kB-durable.log > $B/ext4-durable-lanes.log.xz
xz -9c $W/logs/kB-roundtrip.log > $B/linux-roundtrip.log.xz; [ -f $W/kB/roundtrip/receipt.json ] && cp $W/kB/roundtrip/receipt.json $B/linux-roundtrip-receipt.json
grep -E "^(pass|fail|timeout|hosted suite)" $W/logs/kB-suite.log > $B/hosted-suite-ext4-vfs-subset.txt
C=$E/ObfuscationKernel@dedb265/feat/platform-power; rm -rf $C; mkdir -p $C
pack $W/kC $C/build-and-test; cp $W/logs/kC-bat.log $C/build-and-test-summary.txt
grep -a -h OK_POWER_PLATFORM $W/kC/*.log | sort | uniq -c > $C/power-platform-lines.txt
{ grep -E "^(pass|fail|timeout|hosted suite)" $W/logs/kC-suite.log; echo "--- remainder"; grep -E "^(pass|fail|timeout|hosted suite)" $W/logs/kC-suite2.log; echo "--- rerun"; tail -2 $W/logs/kC-mt.log; } > $C/hosted-suite.txt
O=$E/ObfuscationOS@cb93ebb/feat/services-complete/round2; rm -rf $O; mkdir -p $O
for gate in power logrot; do
  mkdir -p $O/$gate
  for f in $W/r2/$gate/*.out; do xz -9c $f > $O/$gate/$(basename $f).xz; done
  for d in $W/r2/$gate/*/; do a=$(basename $d); mkdir -p $O/$gate/$a
    for f in $d*; do case $f in *.json) cp $f $O/$gate/$a/;; *.log) xz -9c $f > $O/$gate/$a/$(basename $f).xz;; esac; done; done
done
mkdir -p $O/single-runs; for d in $W/r2pre-*/; do a=$(basename $d); mkdir -p $O/single-runs/$a; cp $d/result.json $O/single-runs/$a/ 2>/dev/null || true; done
cp $W/logs/chain2.log $O/run.log
cp $W/kbat.sh $W/hosted_models.sh $W/os_native.sh $W/chain2.sh $W/run_gate.sh $W/build_images.sh $W/kB_roundtrip.sh $W/after_kB.sh $W/collect2.sh $O/
du -sh $A $B $C $O
