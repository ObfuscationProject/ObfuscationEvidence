#!/bin/bash
# Export debug kernel SDKs for the ten profiles from a detached kernel worktree.
set -u
K=${K:-/media/data1/Project/System/ObfuscationProject/wt/kernel-main-sdk-services}
TC=/home/tab/.cache/systoolchain-0.1.0/tc
declare -A T=([i386]=i386-elf [x86_64]=x86_64-elf [aarch64]=aarch64-elf [arm32]=arm-none-eabi [rv64]=riscv64-elf [rv32]=riscv32-elf [loongarch64]=loongarch64-elf [mips]=mips-elf [mips64]=mips64-elf [ppc]=powerpc-eabi)
ARCHES=${ARCHES:-"x86_64 i386 aarch64 arm32 rv64 rv32 loongarch64 mips mips64 ppc"}
EXTRA=${EXTRA:-}
cd "$K"
for a in $ARCHES; do
  for try in 1 2; do
    echo "== $a try $try $(date +%T)"
    if xmake f -y -m debug -a $a --systoolchain_dir=$TC/${T[$a]} $EXTRA >/dev/null && xmake -y -b kernel-sdk >/tmp/sdk-$$-$a.log 2>&1; then
      echo "OK $a"; break
    else
      tail -20 /tmp/sdk-$$-$a.log; echo "FAIL $a try $try"
    fi
  done
  rm -f /tmp/sdk-$$-$a.log
done
