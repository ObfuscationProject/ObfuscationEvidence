#!/bin/bash
# Guest gates for the given profiles, one QEMU at a time from this runner; waits for each image.
# A failed run is kept and rerun (up to three tries); every try is recorded.
W=/media/data1/tab-work/lark-names; OS=$W/os-gate
STC=$HOME/.cache/systoolchain-0.1.0/tc
TAG=${TAG:-d1}; RUN=${RUN:-g1}; REF=${REF:?the hosted reference build, relative to W}
declare -A T=([i386]=i386-elf [x86_64]=x86_64-elf [aarch64]=aarch64-elf [arm32]=arm-none-eabi [rv64]=riscv64-elf [rv32]=riscv32-elf [loongarch64]=loongarch64-elf [mips]=mips-elf [mips64]=mips64-elf [ppc]=powerpc-eabi)
declare -A Q=([i386]=i386 [x86_64]=x86_64 [aarch64]=aarch64 [arm32]=arm [rv64]=riscv64 [rv32]=riscv32 [loongarch64]=loongarch64 [mips]=mips [mips64]=mips64 [ppc]=ppc)
mkdir -p $W/gate/$RUN; export PYTHONDONTWRITEBYTECODE=1 TMPDIR=$W/tmp
cd $OS/scripts
for a in "$@"; do
  until grep -q "^$a image=" $W/logs/i-$TAG/summary.txt 2>/dev/null; do sleep 20; done
  if ! grep "^$a image=" $W/logs/i-$TAG/summary.txt | tail -1 | grep -q "image=0"; then
    echo "$a gate=skipped image-failed" >> $W/gate/$RUN/summary.txt; continue; fi
  extra=(); [ $a = ppc ] && extra=(--native-profile)
  for try in 1 2 3; do
    start=$(date +%s)
    out=$(timeout 7200 python3 -B test_desktop_apps.py --arch $a --qemu $STC/${T[$a]}/bin/qemu-system-${Q[$a]} \
      --kernel $W/i-$TAG/$a/kernel.bin --rootfs $W/i-$TAG/$a/rootfs.ext4.img --reference $W/$REF \
      --out $W/gate/$RUN/$a-$try --timeout 2400 "${extra[@]}" 2>&1 | tail -1)
    echo "$a try=$try seconds=$(( $(date +%s) - start )) $out" >> $W/gate/$RUN/summary.txt
    echo "$out" | grep -q "^PASS" && break
  done
done
echo "runner done $* $(date -Is)" >> $W/gate/$RUN/summary.txt
