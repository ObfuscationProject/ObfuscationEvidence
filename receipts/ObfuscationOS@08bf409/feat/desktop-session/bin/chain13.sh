#!/bin/bash
# everything from one kernel head and one OS head
cd /media/data1/tab-work/desktop-session/integration; export J=10
A="x86_64 ppc aarch64 loongarch64 mips mips64 rv32 rv64 arm32 i386"
rm -f img/*/*/commit
rm -rf src/*/build src/*/.xmake
bin/osb.sh gimg x86_64 ppc
bin/osb.sh "eimg cfix stand plain csess" x86_64
bin/osb.sh "comp desk net gimg" aarch64 loongarch64 mips mips64
bin/osb.sh "eimg cfix stand plain csess" ppc
bin/osb.sh "comp desk net gimg" rv32 rv64 arm32 i386
bin/osb.sh cons x86_64
echo "chain12 done $(date -Is)" >> logs/summary.txt
taskset -c 0-9 bin/ktest.sh i386 x86_64 aarch64 arm32 rv64 rv32 loongarch64 mips mips64 ppc
taskset -c 0-9 bin/suite.sh z > logs/suite-z.out 2>&1
bin/ci6.sh "" $A
bin/ci_x86.sh x86_64; bin/ci_x86.sh arm32
taskset -c 0-9 bin/hosted.sh
taskset -c 0-9 bin/docrun.sh > logs/docrun.log 2>&1
echo "all done $(date -Is)" >> logs/summary.txt
bin/osb.sh "eimg cfix" arm32; bin/osb.sh eimg mips64
TMO=6000 bin/lanes.sh lf arm32 "comp apps clip imlock tablet"; TMO=6000 bin/lanes.sh lf mips64 "clip imlock tablet"
echo "extra done $(date -Is)" >> logs/summary.txt
