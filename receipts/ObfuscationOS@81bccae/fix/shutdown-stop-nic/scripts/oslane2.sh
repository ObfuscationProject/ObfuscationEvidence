#!/bin/bash
# oslane.sh TREE SDKROOT TAG MODE ARCH... : the OS CI distro lane per profile, then the halt-after-udp guests.
# MODE fix: configure; artifact-test (x86_64, arm32, ppc as in CI), kernel-sdk-check, uapi-test, libc-test (compat-test on x86_64);
#   distro_image, linux-driver-compat, rootfs-simplefs, rootfs-ext4; qemu-distro --fs=simplefs --require-native
#   --timeout=90; tty-sessions-test --timeout=240; halt guests: default NIC + open-close (clean; on loongarch64 and
#   ppc, whose default NIC binds but has no backend, EBUSY first and clean once the stall interval passed), virtio +
#   send-close (clean), stalled virtio + send-close (EBUSY first, then clean), virtio without a socket (clean).
# MODE main: configure; kernel-sdk-check; distro_image, rootfs-simplefs, rootfs-ext4; qemu-distro (as above);
#   halt guests with open-close expecting EOPNOTSUPP where a link starts (virtio; default on loongarch64 and ppc),
#   clean otherwise, and virtio without a socket (clean).
# One QEMU at a time per tree. Steps rerun once (host python3/gcc/QEMU crashes), noted in the log.
TREE=$1; SDKROOT=$2; TAG=$3; MODE=$4; shift 4
S=/media/data1/tab-work/halt-after-udp; STC=$HOME/.cache/systoolchain-0.1.0/tc
declare -A T=([i386]=i386-elf [x86_64]=x86_64-elf [aarch64]=aarch64-elf [arm32]=arm-none-eabi [rv64]=riscv64-elf [rv32]=riscv32-elf [loongarch64]=loongarch64-elf [mips]=mips-elf [mips64]=mips64-elf [ppc]=powerpc-eabi)
declare -A Q=([i386]=i386 [x86_64]=x86_64 [aarch64]=aarch64 [arm32]=arm [rv64]=riscv64 [rv32]=riscv32 [loongarch64]=loongarch64 [mips]=mips [mips64]=mips64 [ppc]=ppc)
R=$S/oslane-$TAG.txt; L=$S/oslane-logs/$TAG; mkdir -p $L
echo "start $(date -Is) tree=$TREE os=$(git -C $TREE rev-parse --short HEAD) dirty=$(git -C $TREE status --porcelain | wc -l) sdk=$SDKROOT mode=$MODE" >> $R
cd $TREE
step() { # name command...
  local name=$1; shift; local log=$L/$a-$name.log rc
  for try in 1 2; do echo "\$ $* (try $try)" >> $log; "$@" >> $log 2>&1; rc=$?; [ $rc -eq 0 ] && break; echo "# RETRY after rc=$rc" >> $log; done
  echo "$a $name rc=$rc$( [ $(grep -c RETRY $log) -gt 0 ] && echo ' retried')" >> $R; return $rc
}
halt() { # nic workload expect
  local out=$S/halt/$TAG/$a-$1-$2 log=$L/$a-halt-$1-$2.log rc
  for try in 1 2; do rm -rf $out; mkdir -p $(dirname $out)
    python3 -B scripts/test_halt_after_udp.py --arch $a --qemu $STC/${T[$a]}/bin/qemu-system-${Q[$a]} \
      --kernel build/$a/debug/distro/kernel.bin --rootfs build/$a/debug/rootfs.ext4.img --nic $1 --workload $2 \
      --expect $3 --out $out > $log 2>&1; rc=$?
    [ $rc -eq 0 ] && break; [ $try = 1 ] && grep -q "did not reach the shell\|timeout" $log && { echo "# RETRY" >> $L/$a-halt-retries.log; mv $log $log.try1; continue; }; break
  done
  echo "$a halt nic=$1 workload=$2 expect=$3 rc=$rc $(tail -n 1 $log | cut -c1-160)" >> $R
}
for a in "$@"; do
  step configure xmake f -c -y -m debug -a $a --systoolchain_dir=$STC/${T[$a]} --kernel_sdk=$SDKROOT/$a/debug || continue
  if [ $MODE = fix ]; then
    case $a in x86_64|arm32|ppc) step artifact-test xmake -y -b artifact-test;; esac
    step kernel-sdk-check xmake -y -b kernel-sdk-check
    step uapi-test xmake -y -b uapi-test
    step libc-test xmake -y -b libc-test
    [ $a = x86_64 ] && step compat-test xmake -y -b compat-test
    step distro_image xmake -y -b -j8 distro_image || continue
    step linux-driver-compat xmake -y -b linux-driver-compat
  else
    step kernel-sdk-check xmake -y -b kernel-sdk-check
    step distro_image xmake -y -b -j8 distro_image || continue
  fi
  step rootfs-simplefs xmake -y -b rootfs-simplefs
  step rootfs-ext4 xmake -y -b rootfs-ext4 || continue
  step qemu-distro xmake qemu-distro --fs=simplefs --require-native --timeout=90
  [ $MODE = fix ] && step tty-sessions-test xmake tty-sessions-test --timeout=240
  if [ $MODE = fix ]; then
    case $a in loongarch64|ppc) d=busy-then-clean;; *) d=clean;; esac
    halt default open-close $d; halt virtio send-close clean; halt stalled send-close busy-then-clean; halt virtio none clean
  else
    case $a in loongarch64|ppc) d=refused;; *) d=clean;; esac
    halt default open-close $d; halt virtio open-close refused; halt virtio none clean
  fi
done
echo "done $(date -Is)" >> $R
