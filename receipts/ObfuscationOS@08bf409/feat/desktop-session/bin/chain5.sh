#!/bin/bash
cd /media/data1/tab-work/desktop-session/integration; export J=9
while kill -0 $1 2>/dev/null; do sleep 2; done
rm -f img/*/*/commit
bin/osb.sh gimg x86_64 ppc
bin/osb.sh "gimg" loongarch64
bin/osb.sh gimg aarch64 arm32 i386
bin/osb.sh "eimg cfix stand plain csess" x86_64
bin/osb.sh gimg rv64 rv32
bin/osb.sh gimg mips mips64
bin/osb.sh "eimg cfix stand plain csess" ppc
bin/osb.sh "cons" x86_64
