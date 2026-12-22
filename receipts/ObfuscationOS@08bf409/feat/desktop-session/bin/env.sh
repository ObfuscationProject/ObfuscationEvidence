OS=/media/data1/Project/System/ObfuscationProject/wt/os-desktop-session
K=/media/data1/Project/System/ObfuscationProject/wt/kernel-desktop-session
W=/media/data1/tab-work/desktop-session/integration; DA=/media/data1/tab-work/desktop-apps; IN=/media/data1/tab-work/desktop-session/input
STC=$HOME/.cache/systoolchain-0.1.0/tc; KTC=/media/data1/Project/System/ObfuscationProject/ObfuscationKernel/toolchains
declare -A T=([i386]=i386-elf [x86_64]=x86_64-elf [aarch64]=aarch64-elf [arm32]=arm-none-eabi [rv64]=riscv64-elf [rv32]=riscv32-elf [loongarch64]=loongarch64-elf [mips]=mips-elf [mips64]=mips64-elf [ppc]=powerpc-eabi)
declare -A Q=([i386]=i386 [x86_64]=x86_64 [aarch64]=aarch64 [arm32]=arm [rv64]=riscv64 [rv32]=riscv32 [loongarch64]=loongarch64 [mips]=mips [mips64]=mips64 [ppc]=ppc)
export PYTHONDONTWRITEBYTECODE=1 TMPDIR=$W/tmp
ARCH_ALL="x86_64 ppc aarch64 arm32 i386 rv64 rv32 loongarch64 mips mips64"; J=${J:-8}
sha() { sha256sum $1/manifest.json | cut -d' ' -f1; }
crashed() { grep -aq "failed(-1)\|dumped core\|Segmentation fault\|SIGSEGV\|internal compiler error\|signal 11\|exit status -11" "$1"; }
# step LABEL cmd...: up to three tries, a rerun only after a recorded host crash
step() { local label=$1; shift; local log=$W/logs/$label.log rc try
  for try in 1 2 3; do echo "\$ $*" > $log; timeout 3600 "$@" >> $log 2>&1; rc=$?; [ $rc -eq 0 ] && break; crashed $log || break; done
  echo "$label rc=$rc tries=$try $(date -Is)" >> $W/logs/summary.txt; return $rc; }
