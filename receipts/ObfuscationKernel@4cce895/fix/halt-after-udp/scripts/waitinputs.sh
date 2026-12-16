#!/bin/bash
# waitinputs.sh ARCH: wait until the copied inputs of ARCH are complete (the next profile's copy started, or all done).
S=/media/data1/tab-work/halt-after-udp; order=(i386 x86_64 aarch64 arm32 rv64 rv32 loongarch64 mips mips64 ppc)
for i in "${!order[@]}"; do [ "${order[$i]}" = "$1" ] && next=${order[$((i+1))]}; done
until [ -s $S/inputs.manifests.sha256 ] || { [ -n "$next" ] && [ -d $S/inputs/pk-$next-h ]; }; do sleep 20; done
