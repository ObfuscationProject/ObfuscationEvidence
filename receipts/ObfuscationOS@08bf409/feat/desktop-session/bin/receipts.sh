#!/bin/bash
# Receipts of the final round into ObfuscationEvidence (not committed here).
. $(dirname $0)/env.sh; EV=/media/data1/Project/System/ObfuscationProject/ObfuscationEvidence/receipts
kr=$(git -C $K rev-parse --short=7 HEAD); or=${ORREV:-$(git -C $OS rev-parse --short=7 HEAD)}
R=$EV/ObfuscationOS@$or/feat/desktop-session; KR=$EV/ObfuscationKernel@$kr/feat/desktop-session; rm -rf $R $KR; mkdir -p $R/{bin,build,gate,pictures,os-tools,hosted} $KR
cp bin/*.sh bin/tables.py $R/bin/
awk '/chain|7360f70-conf/{f=1} f' $W/logs/summary.txt | grep -v "^k-" | tail -n +1 > $R/build/summary.txt
grep "^k-.*-$kr-" $W/logs/summary.txt > $KR/summary.txt
(cd $W/logs; tar cJf $KR/logs.tar.xz k-*-$kr-*.log; tar cJf $R/build/logs.tar.xz $(ls | grep -E "^(g|e|s|p|c)(distro|root)-|^(comp|desk|net|cfix|cfs|bb|conf)-|^ci-|^cx-" | grep "log$"))
for d in $W/gate/fin* $W/gate/lf-*; do t=$(basename $d); sed "s/^/$t /" $d/summary.txt; done > $R/gate/summary.txt
(cd $W/gate; find fin* lf-* failed/day6-ppc* failed/day7* \( -name "*.log" -o -name result.json \) -size -20M | tar cJf $R/gate/logs.tar.xz -T -)
for n in first-account desktop terminal candidates editor reopened tasks confirm lock login refused tasks-refused second-boot; do
 cp $W/gate/fin/x86_64-1/$n.png $R/pictures/ 2>/dev/null; cp $W/gate/fin-large/x86_64-1/$n.png $R/pictures/1024x768-$n.png 2>/dev/null; done
cp $W/suite/z/all.rc $R/os-tools/summary.txt; (cd $W/suite/z; tar cJf $R/os-tools/logs.tar.xz *.log)
grep "^hosted-\|^docrun" $W/logs/summary.txt | tail -5 > $R/hosted/summary.txt; (cd $W/logs; tar cJf $R/hosted/logs.tar.xz hosted-*.log docrun.log)
python3 - $R $KR <<'P'
import hashlib, json, sys
from pathlib import Path
W = Path('/media/data1/tab-work/desktop-session/integration'); h = lambda p: hashlib.sha256(p.read_bytes()).hexdigest()
out = {'images': {str(p.relative_to(W / 'img')): h(p) for p in sorted((W / 'img').glob('*/*/*')) if p.suffix in ('.bin', '.img')},
       'image_commits': {str(p.parent.relative_to(W / 'img')): p.read_text().strip() for p in sorted((W / 'img').glob('*/*/commit'))},
       'sdk_manifests': {p.parent.name: h(p) for p in sorted((W / 'sdk').glob('*/manifest.json'))},
       'port_manifests': {str(p.parent.relative_to(W)): h(p) for k in 'cdn' for p in sorted((W / k).glob('*/manifest.json'))}}
Path(sys.argv[1], 'hashes.json').write_text(json.dumps(out, indent=1) + '\n')
Path(sys.argv[2], 'hashes.json').write_text(json.dumps({'sdk_manifests': out['sdk_manifests']}, indent=1) + '\n')
P
du -sh $R $KR
