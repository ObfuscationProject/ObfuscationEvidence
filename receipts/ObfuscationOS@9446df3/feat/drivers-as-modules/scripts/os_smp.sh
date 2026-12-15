#!/bin/bash
# OS SMP gates on the SMP profiles against the exported kernel SDKs, one QEMU at a time: qemu-distro --smp=4
# (simplefs, require-native), then scripts/test_smp_stress.py --smp 4 (static musl probe on scratch ext4,
# legacy format and journalled/durable format). usage: os_smp.sh TAG arch...
source /media/data1/tab-work/module-loader-abi87/scripts/env.sh
C=$W/os-smp; OUT=$W/ossmp-$1; shift; mkdir -p $OUT $W/ports; cd $C; P=$W/ports
echo "start $(date -Is) os=archive-$(cat .archive-commit) kernel=$(git -C $K rev-parse --short HEAD)" >> $OUT/summary.txt
for a in "$@"; do
  sdk=$W/sdk/$a/debug; tc=$STC/${T[$a]}
  step $OUT $a-configure xmake f -c -y -m debug -a $a --systoolchain_dir=$tc --kernel_sdk=$sdk || continue
  step $OUT $a-build xmake -y -b -j8 distro_image || continue
  step $OUT $a-rootfs xmake -y -b rootfs-simplefs
  step $OUT $a-rootfs-ext4 xmake -y -b rootfs-ext4
  step $OUT $a-qemu-distro-smp4 timeout 1800 xmake qemu-distro --fs=simplefs --require-native --timeout=300 --smp=4
  if [ ! -f $P/musl-$a-debug/manifest.json ]; then
    musl=$(python3 -B tools/ports.py fetch --name musl --dir $HOME/port-archives)
    step $OUT $a-port-musl xmake port-build --name=musl --arch=$a --mode=debug --archive=$musl --out=$P/musl-$a-debug --jobs=8
  fi
  rm -rf $P/probe-$a; step $OUT $a-probe python3 -B tools/build_musl_probe.py --arch $a --musl-build $P/musl-$a-debug --toolchain $tc \
    --source tests/musl/smp_stress.c --linker-script tests/musl/bootstrap.ld --out $P/probe-$a
  for fmt in legacy journalled; do
    rm -rf $OUT/$a-stress-$fmt
    step $OUT $a-smp-stress-4-$fmt timeout 2400 python3 -B scripts/test_smp_stress.py --arch $a --mode debug --smp 4 \
      --qemu $tc/bin/${Q[$a]} --kernel build/$a/debug/distro/kernel.bin --kernel-sdk $sdk --ext4-format $fmt \
      --rootfs-tree build/$a/debug/rootfs --probe $P/probe-$a/bootstrap.elf --musl-build $P/musl-$a-debug --out $OUT/$a-stress-$fmt
    echo "$a $fmt | $(grep -ah 'SMP_STRESS_PASS' $OUT/$a-smp-stress-4-$fmt.log | tail -1 | cut -c1-200) | $(grep -ah 'OK_SMP_KERNEL_CHECKS' $OUT/$a-smp-stress-4-$fmt.log | tail -1 | cut -c1-400)" >> $OUT/summary.txt
  done
  echo "$a distro-smp4 | $(grep -ah 'OK_DRIVER_MODULE code_sync' $OUT/$a-qemu-distro-smp4.log | tail -1)" >> $OUT/summary.txt
done
echo "done $(date -Is)" >> $OUT/summary.txt
