#!/bin/bash
cd /media/data1/tab-work/desktop-session/integration; export J=9
bin/osb.sh gimg x86_64 ppc
bin/osb.sh "bb comp gimg" loongarch64
bin/osb.sh gimg aarch64
bin/osb.sh "eimg cfix stand plain csess" x86_64
bin/osb.sh gimg arm32 i386 rv64 rv32
bin/osb.sh "bb comp gimg" mips mips64
bin/osb.sh "eimg cfix stand plain csess" ppc
bin/osb.sh cons x86_64
