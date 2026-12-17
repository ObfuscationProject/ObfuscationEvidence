#!/bin/bash
# Build the net-services programs and the supervised DHCP fixture for profiles:
#   ARCHES="x86_64 arm32" build_netfixture.sh
set -u
OS=/media/data1/Project/System/ObfuscationProject/wt/os-services-complete
K=/media/data1/Project/System/ObfuscationProject/wt/kernel-main-sdk-services
KTC=/media/data1/Project/System/ObfuscationProject/ObfuscationKernel/toolchains
STC=$HOME/.cache/systoolchain-0.1.0/tc
C=$HOME/.cache/net-services
W=/media/data1/tab-work/services-complete
declare -A T=([i386]=i386-elf [x86_64]=x86_64-elf [aarch64]=aarch64-elf [arm32]=arm-none-eabi [rv64]=riscv64-elf [rv32]=riscv32-elf [loongarch64]=loongarch64-elf [mips]=mips-elf [mips64]=mips64-elf [ppc]=powerpc-eabi)
cd $OS
for a in ${ARCHES:-x86_64}; do
  t=${T[$a]}; NS=$W/ns/$a; extra=(); [ $a = ppc ] && extra=(--ppc-clang /usr/bin/clang-18)
  ok=0
  for try in 1 2 3 4; do
    echo "== $a try $try $(date +%T)"
    rm -rf $NS; mkdir -p $W/ns
    python3 -B tools/build_net_services.py --arch $a --mode debug --musl-build $C/musl-$a-debug --toolchain $KTC/$t "${extra[@]}" --out $NS > $W/logs/ns-$a.log 2>&1 || { tail -5 $W/logs/ns-$a.log; continue; }
    SHA=$(sha256sum $NS/manifest.json | cut -c1-64)
    xmake f -c -y -a $a -m debug --systoolchain_dir=$STC/$t --kernel_sdk=$K/build/sdk/$a/debug --net_services_build=$NS --net_services_manifest_sha256=$SHA --net_services_supervised=y >> $W/logs/ns-$a.log 2>&1 || continue
    xmake -y -b net-services-dhcp-fixture-image >> $W/logs/ns-$a.log 2>&1 || { tail -5 $W/logs/ns-$a.log; continue; }
    xmake -y -b rootfs-simplefs >> $W/logs/ns-$a.log 2>&1 || continue
    ok=1; break
  done
  if [ $ok = 1 ]; then
    d=$W/netfix/$a; rm -rf $d; mkdir -p $d
    cp -r build/$a/debug/fixtures/net-services-dhcp/distro/kernel.bin build/$a/debug/fixtures/net-services/package build/$a/debug/rootfs.simplefs.img $d/
    echo "OK $a"
  else echo "FAIL $a"; fi
done
