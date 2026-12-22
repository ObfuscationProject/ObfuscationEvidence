#!/bin/bash
cd /media/data1/tab-work/desktop-session/integration; export J=10
rm -f img/*/*/commit
bin/osb.sh gimg ppc x86_64 aarch64 loongarch64 mips
bin/osb.sh "eimg cfix stand plain csess" x86_64
bin/osb.sh gimg mips64 rv32 rv64 arm32 i386
bin/osb.sh "eimg cfix stand plain csess" ppc
for a in x86_64 ppc aarch64 loongarch64 mips mips64 rv32 rv64 arm32 i386; do c=$(cat img/$a/desktop/commit 2>/dev/null); [ -n "$c" ] || bin/osb.sh gimg $a; done
bin/osb.sh cons x86_64
echo "chain7 done $(date -Is)" >> logs/summary.txt
