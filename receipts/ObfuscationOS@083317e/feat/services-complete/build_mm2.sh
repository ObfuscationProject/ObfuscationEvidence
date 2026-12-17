#!/bin/bash
# Build the retained mounted-metadata lane (maintenance console) per profile:
# images/<arch>-mm/{kernel.bin,rootfs.ext4.img}.
set -u
OS=/media/data1/Project/System/ObfuscationProject/wt/os-services-complete
K=/media/data1/Project/System/ObfuscationProject/wt/kernel-main-sdk-services
W=/media/data1/tab-work/services-complete
TC=/home/tab/.cache/systoolchain-0.1.0/tc
L=/media/data1/Project/System/Kernel/linux-6.13.4/arch/x86/boot/bzImage
LS=da0c3d217193f65d62aa32fe46574d350326dd0493f65e1ca9d1253df8f7ef37
declare -A T=([i386]=i386-elf [x86_64]=x86_64-elf [aarch64]=aarch64-elf [arm32]=arm-none-eabi [rv64]=riscv64-elf [rv32]=riscv32-elf [loongarch64]=loongarch64-elf [mips]=mips-elf [mips64]=mips64-elf [ppc]=powerpc-eabi)
cd $OS
for a in ${ARCHES:-x86_64 arm32 ppc}; do
  ok=0
  for try in 1 2 3 4; do
    echo "== $a try $try $(date +%T)"
    xmake f -c -y -m debug -a $a --kernel_sdk=$K/build/sdk/$a/debug --systoolchain_dir=$TC/${T[$a]} --journal_root=mounted-metadata --linux_journal_image=$L --linux_journal_image_sha256=$LS --native_console_login=n > $W/logs/mm-$a.log 2>&1 &&
      rm -f build/$a/debug/rootfs.ext4-journalled.img build/$a/debug/rootfs.ext4-journalled.img.activation.log build/$a/debug/rootfs.ext4-journalled.img.manifest.json && xmake -y -b distro_image >> $W/logs/mm-$a.log 2>&1 && xmake -y -b rootfs-ext4-journalled >> $W/logs/mm-$a.log 2>&1 && { ok=1; break; }
    tail -5 $W/logs/mm-$a.log
  done
  if [ $ok = 1 ]; then
    d=$W/images/$a-mm; rm -rf $d; mkdir -p $d
    cp build/$a/debug/distro/kernel.bin $d/ && cp build/$a/debug/rootfs.ext4-journalled.img $d/rootfs.ext4.img && echo "OK $a"
  else echo "FAIL $a"; fi
done
