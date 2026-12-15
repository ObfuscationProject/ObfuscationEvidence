# Shared settings for the module-loader ABI 87 restack validation.
W=/media/data1/tab-work/module-loader-abi87
K=/media/data1/Project/System/ObfuscationProject/wt/kernel-module-loader
O=/media/data1/Project/System/ObfuscationProject/wt/os-drivers-as-modules
STC=$HOME/.cache/systoolchain-0.1.0/tc
export TMPDIR=$W/tmp PYTHONDONTWRITEBYTECODE=1
mkdir -p $TMPDIR
declare -A T=([i386]=i386-elf [x86_64]=x86_64-elf [aarch64]=aarch64-elf [arm32]=arm-none-eabi [rv64]=riscv64-elf [rv32]=riscv32-elf [loongarch64]=loongarch64-elf [mips]=mips-elf [mips64]=mips64-elf [ppc]=powerpc-eabi)
declare -A Q=([i386]=qemu-system-i386 [x86_64]=qemu-system-x86_64 [aarch64]=qemu-system-aarch64 [arm32]=qemu-system-arm [rv64]=qemu-system-riscv64 [rv32]=qemu-system-riscv32 [loongarch64]=qemu-system-loongarch64 [mips]=qemu-system-mips [mips64]=qemu-system-mips64 [ppc]=qemu-system-ppc)
ALL="i386 x86_64 aarch64 arm32 rv64 rv32 loongarch64 mips mips64 ppc"
# step OUT LABEL CMD...: run, rerun once on failure (host crashes); every attempt is in OUT/LABEL.log.
step() {
  local out=$1 label=$2; shift 2; local log=$out/$label.log rc try
  for try in 1 2; do
    echo "\$ $* (try $try, $(date -Is))" >> $log; "$@" >> $log 2>&1; rc=$?
    [ $rc -eq 0 ] && break
  done
  echo "$label rc=$rc tries=$try" >> $out/summary.txt
  [ $try -gt 1 ] && echo "$label try1 failed; rerun rc=$rc" >> $out/reruns.txt
  return $rc
}
