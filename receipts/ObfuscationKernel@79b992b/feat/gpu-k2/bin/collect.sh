#!/bin/bash
# Collects the K2 receipts into ObfuscationEvidence (summaries, markers, logs as tar.xz, scripts and hashes).
set -e
W=/media/data1/tab-work/gpu-k2
SHA=$1
E=/media/data1/Project/System/ObfuscationProject/ObfuscationEvidence/receipts/ObfuscationKernel@$SHA/feat/gpu-k2
mkdir -p $E/{bin,build,smp,models,suite,sdk-contracts,os-consumer,earlier,control}
cp $W/bin/*.sh $W/bin/*.py $E/bin/ 2>/dev/null || true
# Final head lanes
cp $W/kbuild-r4/summary.txt $E/build/r4-summary.txt; cp $W/kbuild-r4/markers.txt $E/build/r4-markers.txt
tar -C $W -cJf $E/build/logs.tar.xz kbuild-r4
for r in r5 r6; do cp $W/ksmp-$r/summary.txt $E/smp/$r-summary.txt; cp $W/ksmp-$r/markers.txt $E/smp/$r-markers.txt; done
tar -C $W -cJf $E/smp/logs.tar.xz ksmp-r5 ksmp-r6
cp $W/kmodels-r3/summary.txt $E/models/r3-summary.txt
tar -C $W -cJf $E/models/logs.tar.xz --exclude='out-module_loader' --exclude='shard-*' kmodels-r3
for r in kshards-r3 kshards-r4 kshards-r5 kshards-r6; do cp $W/$r/summary.txt $E/suite/$r-summary.txt; done
tail -1 $W/kmodels-r3/shard-1.log > $E/suite/kmodels-r3-shard-1-line.txt
cp $W/kshards-r3-rerun6.log $W/kshards-r3-rerun7.log $E/suite/
for d in $W/kmodels-r3/shard-1 $W/kshards-r3/shard-* $W/kshards-r4/shard-* $W/kshards-r5/shard-* $W/kshards-r6/shard-* $W/kshards-r3-rerun6 $W/kshards-r3-rerun7; do
  [ -f $d/summary.json ] && cp $d/summary.json $E/suite/$(basename $(dirname $d))-$(basename $d).json; done
tar -C $W -cJf $E/suite/shard-logs.tar.xz --exclude='*/source' --exclude='*/sources' --exclude='*.img' --exclude='*.o' \
  kmodels-r3/shard-1.log kshards-r3/shard-5.log kshards-r3/shard-6.log kshards-r3/shard-7.log kshards-r3/shard-8.log \
  kshards-r4/shard-2.log kshards-r5/shard-3.log kshards-r6/shard-4.log kshards-r3-rerun6.log kshards-r3-rerun7.log
cp $W/sdk-contracts-r3/summary.txt $E/sdk-contracts/r3-summary.txt; tar -C $W/sdk-contracts-r3 -cJf $E/sdk-contracts/r3-logs.tar.xz logs
for o in o7 o8; do cp $W/os-$o/summary.txt $E/os-consumer/$o-summary.txt; done
tar -C $W -cJf $E/os-consumer/logs.tar.xz --exclude='*.ppm' --exclude='*.img' os-o7 os-o8
# Earlier heads and the classification runs
for f in kbuild-r1 kbuild-r2 kbuild-r3 ksmp-r1 ksmp-r2 ksmp-t1 ksmp-t2 ksmp-t3 ksmp-t4 ksmp-t5 kmodels-r1 kmodels-r2 kshards-r1 kshards-r2 sdk-contracts-r1 sdk-contracts-r2 os-o1 os-o2 os-o3 os-o4 os-o5 os-o6 quick-q1 quick-q2; do
  [ -f $W/$f/summary.txt ] && cp $W/$f/summary.txt $E/earlier/$f-summary.txt; done
cp $W/fixcheck.log $W/fixcheck2.log $W/fixcheck3.log $E/earlier/ 2>/dev/null || true
cp $W/control-c1/summary.txt $E/control/compositor-k1-summary.txt; grep -a "OK_COMPOSITOR" $W/control-c1/gate/serial.log > $E/control/compositor-k1-marker.txt || true
for e in e1 e2 e3; do cp $W/exp-$e/summary.txt $E/control/exp-$e-summary.txt 2>/dev/null || true; done
cp $W/exp-e3/gate/serial.log $E/control/exp-e3-serial.log 2>/dev/null || true
cp $W/exp-e2/gate/serial.log $E/control/exp-e2-serial.log 2>/dev/null || true
cd $E && python3 -c "
import hashlib,json,os
out={}
for root,_,files in os.walk('.'):
    for f in sorted(files):
        p=os.path.join(root,f)[2:]
        if p!='hashes.json': out[p]=hashlib.sha256(open(p,'rb').read()).hexdigest()
json.dump(dict(sorted(out.items())),open('hashes.json','w'),indent=1)
"
echo collected $E
