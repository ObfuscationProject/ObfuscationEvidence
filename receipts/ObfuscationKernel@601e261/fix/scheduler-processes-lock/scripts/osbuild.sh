#!/bin/bash
# osbuild.sh TREE SDKROOT TAG LANES ARCH... : configure the OS tree for each profile against SDKROOT/<arch>/debug
# (with the copied packages build pk-<arch>-h and guest e2fsprogs e2fs-<arch>-c of the WT3.4 round 2 matrix),
# then kernel-sdk-check and the images; LANES = recovery | gate (distro_image, rootfs-ext4, recovery_image).
# Artifacts are copied to $S/art/TAG/<arch>/. Steps rerun once (host python3/gcc crashes).
TREE=$1; SDKROOT=$2; TAG=$3; LANES=$4; shift 4
S=/media/data1/tab-work/halt-after-udp; STC=$HOME/.cache/systoolchain-0.1.0/tc
E2FS=$HOME/.cache/storage-durable/e2fsprogs-1.47.2; E2FS_SHA=9d4d3eacff57455b7c074ab20c2339d6c0e8e26100101e4b2c4497c697ae0f76
declare -A T=([i386]=i386-elf [x86_64]=x86_64-elf [aarch64]=aarch64-elf [arm32]=arm-none-eabi [rv64]=riscv64-elf [rv32]=riscv32-elf [loongarch64]=loongarch64-elf [mips]=mips-elf [mips64]=mips64-elf [ppc]=powerpc-eabi)
R=$S/osbuild-$TAG.txt; mkdir -p $S/oslogs
echo "start $(date -Is) tree=$TREE os=$(git -C $TREE rev-parse --short HEAD) dirty=$(git -C $TREE status --porcelain | wc -l) sdk=$SDKROOT lanes=$LANES" >> $R
cd $TREE
for a in "$@"; do
  log=$S/oslogs/$TAG-$a.log; : > $log
  PK=$S/inputs/pk-$a-h; EF=$S/inputs/e2fs-$a-c
  steps=("xmake f -c -y -a $a -m debug --systoolchain_dir=$STC/${T[$a]} --kernel_sdk=$SDKROOT/$a/debug --e2fsprogs_build=$E2FS --e2fsprogs_manifest_sha256=$E2FS_SHA --packages_build=$PK --packages_manifest_sha256=$(sha256sum $PK/manifest.json | cut -c1-64) --guest_e2fsprogs_build=$EF --guest_e2fsprogs_manifest_sha256=$(sha256sum $EF/manifest.json | cut -c1-64)"
         "xmake -y -b kernel-sdk-check")
  [ "$LANES" = gate ] && steps+=("xmake -y -b -j8 distro_image" "xmake -y -b rootfs-ext4")
  steps+=("xmake -y -b -j8 recovery_image")
  rc=0
  for step in "${steps[@]}"; do
    for try in 1 2; do
      echo "\$ $step (try $try)" >> $log; $step >> $log 2>&1; rc=$?
      [ $rc -eq 0 ] && break; echo "# RETRY after rc=$rc" >> $log
    done
    [ $rc -ne 0 ] && break
  done
  if [ $rc -eq 0 ]; then
    art=$S/art/$TAG/$a; rm -rf $art; mkdir -p $art; b=build/$a/debug
    cp $b/recovery/kernel.bin $art/recovery-kernel.bin
    [ "$LANES" = gate ] && cp $b/distro/kernel.bin $art/kernel.bin && cp $b/rootfs.ext4.img $art/rootfs.ext4.img
    (cd $art && sha256sum * > SHA256SUMS)
  fi
  echo "$a rc=$rc abi=$(grep -o '"abi_version": [0-9]*' $SDKROOT/$a/debug/manifest.json) retries=$(grep -c RETRY $log)" >> $R
done
echo "done $(date -Is)" >> $R
