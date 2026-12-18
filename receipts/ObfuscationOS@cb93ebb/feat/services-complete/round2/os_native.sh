#!/bin/bash
# OS drivers-as-modules guest path against a kernel worktree's SDKs:
# kernel-sdk-check, distro_image, rootfs-ext4, qemu-distro --fs=ext4 --require-native.
set -u
OS=/media/data1/Project/System/ObfuscationProject/wt/os-services-complete
TC=/home/tab/.cache/systoolchain-0.1.0/tc
declare -A T=([i386]=i386-elf [x86_64]=x86_64-elf [aarch64]=aarch64-elf [arm32]=arm-none-eabi [rv64]=riscv64-elf [rv32]=riscv32-elf [loongarch64]=loongarch64-elf [mips]=mips-elf [mips64]=mips64-elf [ppc]=powerpc-eabi)
mkdir -p $OUT
cd $OS
for a in ${ARCHES:-x86_64 i386 aarch64 arm32 rv64 rv32 loongarch64 mips mips64 ppc}; do
  log=$OUT/$a.log; : > $log; ok=0
  for try in 1 2 3; do
    echo "--- try $try" >> $log
    xmake f -c -y -m debug -a $a --kernel_sdk=$K/build/sdk/$a/debug --systoolchain_dir=$TC/${T[$a]} >> $log 2>&1 &&
    xmake -y -b kernel-sdk-check >> $log 2>&1 && xmake -y -b distro_image >> $log 2>&1 && xmake -y -b rootfs-ext4 >> $log 2>&1 &&
    xmake qemu-distro --fs=ext4 --require-native --timeout=120 >> $log 2>&1 && { ok=1; break; }
  done
  if [ $ok = 1 ]; then echo "$a pass try=$try $(grep -a -o 'OK_DRIVER_MODULE name=virtio-blk state=[a-z]*' $log | tail -1) $(grep -a -c 'state=loaded' $log)"; else echo "$a FAIL"; tail -5 $log; fi
done
