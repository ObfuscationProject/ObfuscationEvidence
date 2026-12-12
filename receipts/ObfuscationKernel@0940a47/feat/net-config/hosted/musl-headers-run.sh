#!/bin/bash
# Compile the probe against each profile's musl 1.2.5 headers (no execution).
KTC=/media/data1/Project/System/ObfuscationProject/ObfuscationKernel/toolchains
declare -A T=([i386]=i386-elf [x86_64]=x86_64-elf [aarch64]=aarch64-elf [arm32]=arm-none-eabi [rv64]=riscv64-elf [rv32]=riscv32-elf [loongarch64]=loongarch64-elf [mips]=mips-elf [mips64]=mips64-elf [ppc]=powerpc-eabi)
declare -A F=([i386]="" [x86_64]="" [aarch64]="" [arm32]="-march=armv7-a" [rv64]="" [rv32]="-march=rv32imac -mabi=ilp32" [loongarch64]="" [mips]="-march=mips32r2" [mips64]="-march=mips64r2 -mabi=64" [ppc]="")
fail=0
for a in i386 x86_64 aarch64 arm32 rv64 rv32 loongarch64 mips mips64 ppc; do
  cc=$KTC/${T[$a]}/bin/${T[$a]}-gcc; inc=$HOME/.cache/net-services/musl-$a-debug/sysroot/usr/include
  if $cc ${F[$a]} -std=c11 -D_GNU_SOURCE -nostdinc -isystem $inc -isystem $($cc ${F[$a]} -print-file-name=include) -c probe.c -o probe-$a.o 2> err-$a.txt; then
    echo "PASS $a musl=$(sha256sum $HOME/.cache/net-services/musl-$a-debug/manifest.json | cut -c1-16) object=$(sha256sum probe-$a.o | cut -c1-16)"
  else echo "FAIL $a"; cat err-$a.txt; fail=1; fi
done
exit $fail
