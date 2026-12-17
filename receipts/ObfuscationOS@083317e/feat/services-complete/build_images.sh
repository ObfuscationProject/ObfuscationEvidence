#!/bin/bash
# Build the OS distro image and journalled rootfs per profile against the
# services kernel SDK and copy them to images/<arch>/.
set -u
OS=/media/data1/Project/System/ObfuscationProject/wt/os-services-complete
K=${K:-/media/data1/Project/System/ObfuscationProject/wt/kernel-main-sdk-services}
W=/media/data1/tab-work/services-complete
TC=/home/tab/.cache/systoolchain-0.1.0/tc
declare -A T=([i386]=i386-elf [x86_64]=x86_64-elf [aarch64]=aarch64-elf [arm32]=arm-none-eabi [rv64]=riscv64-elf [rv32]=riscv32-elf [loongarch64]=loongarch64-elf [mips]=mips-elf [mips64]=mips64-elf [ppc]=powerpc-eabi)
ARCHES=${ARCHES:-"x86_64 i386 aarch64 arm32 rv64 rv32 loongarch64 mips mips64 ppc"}
TARGETS=${TARGETS:-"distro_image rootfs-ext4"}
EXTRA=${EXTRA:-}
TAG=${TAG:-}
cd $OS
for a in $ARCHES; do
  ok=0
  for try in 1 2 3 4; do
    echo "== $a try $try $(date +%T)"
    if xmake f -c -y -m debug -a $a --kernel_sdk=$K/build/sdk/$a/debug --systoolchain_dir=$TC/${T[$a]} $EXTRA >$W/logs/img-$a.log 2>&1; then
      ok=1
      for t in $TARGETS; do xmake -y -b $t >>$W/logs/img-$a.log 2>&1 || { ok=0; break; }; done
    fi
    [ $ok = 1 ] && break
    tail -15 $W/logs/img-$a.log; echo "FAIL $a try $try"
  done
  if [ $ok = 1 ]; then
    d=$W/images/$a$TAG; mkdir -p $d
    k=build/$a/debug/distro/kernel.bin; [ -f $k ] || k=build/$a/debug/distro/kernel.elf
    cp $k build/$a/debug/rootfs.ext4.img $d/ && echo "OK $a $(basename $k)"
  fi
done
