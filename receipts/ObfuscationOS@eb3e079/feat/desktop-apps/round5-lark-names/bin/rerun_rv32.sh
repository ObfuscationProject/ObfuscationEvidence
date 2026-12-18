#!/bin/bash
# rv32's first image run hit a host crash (xmake execv of python3 failed on all three distro_image tries);
# rebuild it once the serial image chain is done (same gate tree), then gate it once one of the two gate
# runners has finished (so at most two QEMU run).
W=/media/data1/tab-work/lark-names
until grep -q "^mips64 image=" $W/logs/i-d2/summary.txt 2>/dev/null; do sleep 20; done
DESK=d2 IMG=i-d2 $W/bin/image.sh rv32
until [ "$(grep -c '^runner done' $W/gate/g2/summary.txt 2>/dev/null || true)" -ge 1 ] 2>/dev/null; do sleep 20; done
TAG=d2 RUN=g2 REF=host2-1/build $W/bin/gates.sh rv32
