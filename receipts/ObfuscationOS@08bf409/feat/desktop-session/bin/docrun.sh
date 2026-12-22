#!/bin/bash
# The commands of docs/RUNNING_THE_DESKTOP.md as written, in two fresh clones; the last one with a hidden window for two minutes.
. $(dirname $0)/env.sh; R=$W/docrun; rm -rf $R; mkdir -p $R; cd $R
git clone -q --shared $K ObfuscationKernel && git clone -q --shared $OS ObfuscationOS || exit 1
git -C ObfuscationKernel checkout -q $(git -C $K rev-parse HEAD); git -C ObfuscationOS checkout -q $(git -C $OS rev-parse HEAD)
python3 - ObfuscationOS/docs/RUNNING_THE_DESKTOP.md > $R/run.sh <<'P'
import re, sys
blocks = re.findall(r'```sh\n(.*?)```', open(sys.argv[1]).read().split('## Start')[0], re.S)
print('set -ex'); print('\n'.join(blocks))
P
bash $R/run.sh; echo "docrun rc=$? $(date -Is)" >> $W/logs/summary.txt
