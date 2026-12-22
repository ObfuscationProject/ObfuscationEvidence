#!/bin/bash
# the lanes' gates on x86_64 and the 1024x768 day, once their images are from the present commit; then ppc's
cd /media/data1/tab-work/desktop-session/integration; . bin/env.sh
ok() { c=$(cat img/$1/$2/commit 2>/dev/null); [ -n "$c" ] && git -C $OS diff --quiet $c HEAD -- . ':!scripts' ':!docs' ':!tests' ':!.github'; }
until ok x86_64 desktop; do sleep 5; done
REF=$PWD/h1 X="--size 1024x768" bin/gate.sh test_desktop_workflow fin-large x86_64
until ok x86_64 csess && ok x86_64 stand && ok x86_64 ext4; do sleep 5; done
REF=$PWD/h1 X="--memory 1024M" bin/gate.sh test_desktop_workflow fin-1024m x86_64
bin/lanes.sh lf x86_64
until ok ppc csess && ok ppc stand && ok ppc ext4; do sleep 5; done
TMO=6000 bin/lanes.sh lf ppc
echo "after done $(date -Is)" >> logs/summary.txt
