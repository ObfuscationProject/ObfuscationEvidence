#!/bin/bash
# gate.sh <arch> <cpus> <tag> [runner args] -- SMP stress gate: export $W's SDK (MODE, default debug; SECTIONS=on|off;
# KEXTRA extra kernel config, KTAG names it), build the OS copy $OS against it, build the musl probe (PROBE, default
# smp_stress; futex_smp_atomic selects scripts/test_futex_smp_atomic.py) and run the strict runner.
# Env: W, OS (a PRIVATE OS copy), LOG. SKIP_SDK=1 / SKIP_OS=1 reuse the previous export / distro.
MUSL=/home/tab/.cache/smp-scaling/musl
: ${W:?}; : ${OS:?}; LOG=${LOG:-$OS/../logs}; mkdir -p $LOG
S=$(dirname $(readlink -f $0))
arch=$1; cpus=$2; tag=$3
mode=${MODE:-debug}; sections=${SECTIONS:-on}
TC=/home/tab/.cache/systoolchain-0.1.0/tc
declare -A T=([i386]=i386-elf [x86_64]=x86_64-elf [aarch64]=aarch64-elf [arm32]=arm-none-eabi [rv64]=riscv64-elf [rv32]=riscv32-elf [loongarch64]=loongarch64-elf [mips]=mips-elf [mips64]=mips64-elf [ppc]=powerpc-eabi)
declare -A Q=([i386]=i386 [x86_64]=x86_64 [aarch64]=aarch64 [arm32]=arm [rv64]=riscv64 [rv32]=riscv32 [loongarch64]=loongarch64 [mips]=mips [mips64]=mips64 [ppc]=ppc)
opt=smp_sections; grep -q "smp_unlocked" "$W/xmake.lua" && opt=smp_unlocked  # renamed in WP7c
if [ "$sections" = off ]; then extra=--$opt=n; else extra=--$opt=y; fi
kt=${KTAG:-plain}
if [ "${SKIP_SDK:-0}" != 1 ]; then
  MODE=$mode KTAG=gate-$sections-$kt KEXTRA="$extra ${KEXTRA:-}" $S/kbuild.sh $arch $cpus sdk > $LOG/sdk-$arch-$mode-$sections-$kt.log 2>&1 || { echo sdk-failed; tail -5 $LOG/sdk-$arch-$mode-$sections-$kt.log; exit 1; }
fi
cd "$OS" || exit 1
if [ "${SKIP_OS:-0}" != 1 ]; then
  xmake f -c -y -m "$mode" --native_init_acceptance=y -a "$arch" --kernel_sdk="$W/build/sdk/$arch/$mode" --systoolchain_dir="$TC/${T[$arch]}" > "$LOG/cfg-$arch-$mode.log" 2>&1 || { echo os-config-failed; tail -3 "$LOG/cfg-$arch-$mode.log"; exit 1; }
  (xmake -y -r -b distro_image && xmake -y -b rootfs-stage) > "$LOG/build-$arch-$mode.log" 2>&1 || { echo os-build-failed; tail -5 "$LOG/build-$arch-$mode.log"; exit 1; }
fi
musl=$MUSL/musl-$arch-$mode
[ -f "$musl/manifest.json" ] || { echo "missing prebuilt musl $musl"; exit 1; }
src=${PROBE:-smp_stress}; probe=$LOG/probe-$src-$arch-$mode
# PowerPC ordinary main needs the pinned Linux Clang frontend (EABI GCC injects __eabi).
ppc=(); [ "$arch" = ppc ] && ppc=(--ppc-clang /usr/lib/llvm-18/bin/clang)
if [ ! -f "$probe/manifest.json" ] || [ tests/musl/$src.c -nt "$probe/manifest.json" ]; then
  rm -rf "$probe"; python3 -B tools/build_musl_probe.py --arch "$arch" --musl-build "$musl" --toolchain "$TC/${T[$arch]}" --source tests/musl/$src.c --linker-script tests/musl/bootstrap.ld --out "$probe" "${ppc[@]}" > "$LOG/probe-$src-$arch-$mode.log" 2>&1 || { echo probe-failed; tail -5 "$LOG/probe-$src-$arch-$mode.log"; exit 1; }
fi
out=$LOG/$src-$arch-$cpus-$mode-$sections-$kt-$tag; rm -rf "$out"
start=$(date +%s)
runner=scripts/test_smp_stress.py; sec="--smp-sections $sections"; [ "$src" = futex_smp_atomic ] && { runner=scripts/test_futex_smp_atomic.py; sec=""; }; [ "$src" = cpu_sysfs_probe ] && { runner=scripts/test_cpu_sysfs.py; sec=""; }
[ -n "$RUNNER" ] && { runner=$RUNNER; sec=""; }
PYTHONDONTWRITEBYTECODE=1 timeout 1800 python3 -B $runner --arch "$arch" --mode "$mode" --smp "$cpus" \
  --qemu "$TC/${T[$arch]}/bin/qemu-system-${Q[$arch]}" --kernel "build/$arch/$mode/distro/kernel.bin" \
  --kernel-sdk "$W/build/sdk/$arch/$mode" --rootfs-tree "build/$arch/$mode/rootfs" --probe "$probe/bootstrap.elf" \
  --musl-build "$musl" --out "$out" $sec "${@:4}" > "$out.log" 2>&1
rc=$?
echo "$src $arch smp=$cpus $mode sections=$sections $kt $tag rc=$rc $(( $(date +%s)-start ))s"
python3 -c "import json;d=json.load(open('$out/result.json'));print(d.get('status'),d.get('accelerator'),d.get('result'),d.get('failure','')[:400] if d.get('failure') else '')" 2>/dev/null || tail -5 "$out.log"
grep -a -h "^OK_SMP_KERNEL\|^OK_SMP_HOTPLUG\|FUTEX_SMP\|CPU_SYSFS" "$out/serial.log" "$out.log" 2>/dev/null | tail -6
exit $rc
