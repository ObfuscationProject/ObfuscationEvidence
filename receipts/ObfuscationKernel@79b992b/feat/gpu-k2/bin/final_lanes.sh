#!/bin/bash
# Final verification at the branch head: the kernel build lane on all ten profiles, then the SMP lane
# (-smp 2 and -smp 4 on x86_64, aarch64, rv64). Run in the background by the driver below.
cd /media/data1/tab-work/gpu-k2
bash bin/k_build.sh r4 x86_64 arm32 ppc i386 aarch64 rv64 rv32 loongarch64 mips mips64
bash bin/k_smp.sh r5 2 x86_64 aarch64 rv64
bash bin/k_smp.sh r6 4 x86_64 aarch64 rv64
