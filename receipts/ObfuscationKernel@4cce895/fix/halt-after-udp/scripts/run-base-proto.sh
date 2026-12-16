#!/bin/bash
S=/media/data1/tab-work/halt-after-udp
for a in i386 x86_64 aarch64 arm32 rv64 rv32 loongarch64 mips mips64 ppc; do
  $S/waitinputs.sh $a; $S/osbuild.sh $S/os-proto $S/sdk-base base-proto recovery $a
done
