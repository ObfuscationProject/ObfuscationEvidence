#!/bin/bash
# fix-asis (OS tree as is, gate images) now; fix-proto (OS prototype tree, recovery) after base-proto finished.
S=/media/data1/tab-work/halt-after-udp
$S/osbuild.sh $S/os $S/sdk-fix fix-asis gate i386 x86_64 aarch64 arm32 rv64 rv32 loongarch64 mips mips64 ppc &
until grep -q "^ppc rc=" $S/osbuild-base-proto.txt 2>/dev/null; do sleep 30; done
$S/osbuild.sh $S/os-proto $S/sdk-fix fix-proto recovery i386 x86_64 aarch64 arm32 rv64 rv32 loongarch64 mips mips64 ppc
wait
