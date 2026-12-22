#!/bin/bash
cd /media/data1/tab-work/desktop-session/integration; export J=10
KTEST= bin/ksdk.sh x86_64 ppc aarch64 loongarch64 mips mips64 rv32 rv64 arm32 i386
bin/osb.sh "comp desk net gimg" x86_64 ppc
bin/osb.sh "eimg cfix stand plain csess" x86_64
bin/osb.sh "comp desk net gimg" aarch64 loongarch64 mips mips64 rv32 rv64 arm32 i386
bin/osb.sh "eimg cfix stand plain csess" ppc
bin/osb.sh cons x86_64
echo "chain9 done $(date -Is)" >> logs/summary.txt
