#!/bin/bash
# Distribution kernel and journalled full ext4 root with BusyBox, the compositor and the desktop for one profile.
# Usage: DESK=TAG COMP=TAG image.sh ARCH...   (sequential: one xmake configuration in the worktree)
W=/media/data1/tab-work/desktop-apps; OS=${OS_TREE:-/media/data1/Project/System/ObfuscationProject/wt/os-desktop-apps}
K=${KTREE:-/media/data1/Project/System/ObfuscationProject/wt/kernel-desktop-apps-sdk}
STC=$HOME/.cache/systoolchain-0.1.0/tc
declare -A T=([i386]=i386-elf [x86_64]=x86_64-elf [aarch64]=aarch64-elf [arm32]=arm-none-eabi [rv64]=riscv64-elf [rv32]=riscv32-elf [loongarch64]=loongarch64-elf [mips]=mips-elf [mips64]=mips64-elf [ppc]=powerpc-eabi)
DESK=${DESK:-d2}; COMP=${COMP:-c1}; IMG=${IMG:-i-$DESK}
export PYTHONDONTWRITEBYTECODE=1 TMPDIR=$W/tmp
mkdir -p $W/logs/$IMG $W/$IMG
cd $OS
for a in "$@"; do
  log=$W/logs/$IMG/$a.log; : > $log
  sha() { sha256sum $1/manifest.json | cut -d' ' -f1; }
  rc=0
  for step in configure distro_image rootfs-ext4; do
    for try in 1 2; do
      case $step in
        configure) cmd=(xmake f -c -y -m debug -a $a --systoolchain_dir=$STC/${T[$a]} --kernel_sdk=$K/build/sdk/$a/debug
                        --userland_build=$W/ports/busybox-$a-debug --userland_manifest_sha256=$(sha $W/ports/busybox-$a-debug)
                        --compositor_build=$W/$COMP/$a --compositor_manifest_sha256=$(sha $W/$COMP/$a)
                        --desktop_build=$W/$DESK/$a --desktop_manifest_sha256=$(sha $W/$DESK/$a));;
        *) cmd=(xmake -y -b $step);;
      esac
      echo "\$ ${cmd[*]} (try $try)" >> $log
      "${cmd[@]}" >> $log 2>&1; rc=$?
      [ $rc -eq 0 ] && break
    done
    echo "$a $step rc=$rc tries=$try $(date -Is)" >> $W/logs/$IMG/summary.txt
    [ $rc -eq 0 ] || break
  done
  if [ $rc -eq 0 ]; then
    mkdir -p $W/$IMG/$a
    cp build/$a/debug/distro/kernel.bin build/$a/debug/rootfs.ext4.img $W/$IMG/$a/ 2>>$log || rc=1
    du -sb build/$a/debug/rootfs | cut -f1 > $W/$IMG/$a/rootfs-tree-bytes.txt
  fi
  echo "$a image=$rc $(date -Is)" >> $W/logs/$IMG/summary.txt
done
