#!/bin/bash
# final_shared.sh: build shared musl and the dynamic guest programs for all ten profiles with the committed
# OS recipe (worktree HEAD) into final/shared and final/tests. Each build reruns once on failure (host crashes).
export TMPDIR=/media/data1/tab-work/shared-musl-loader/tmp
S=/media/data1/tab-work/shared-musl-loader; F=${F:-$S/final}
O=/media/data1/Project/System/ObfuscationProject/wt/os-shared-musl-loader
STC=/home/tab/.cache/systoolchain-0.1.0/tc; L=/media/data1/Project/System/ObfuscationProject/ObfuscationKernel/toolchains
P=$(readlink -f /media/data1/Project/System/ObfuscationProject/build/prototypes)
Q=$(readlink -f /media/data1/Project/System/ObfuscationProject/build/qualification)
declare -A TC=([i386]=$STC/i386-elf [x86_64]=$STC/x86_64-elf [aarch64]=$STC/aarch64-elf [arm32]=$STC/arm-none-eabi
  [rv64]=$L/riscv64-elf [rv32]=$L/riscv32-elf [loongarch64]=$L/loongarch64-elf [mips]=$L/mips-elf [mips64]=$L/mips64-elf [ppc]=$L/powerpc-eabi)
declare -A X=(
 [rv64]="--linker-build=$P/shared-musl-build-v1/dynamic-linkers-v1/rv64 --linker-manifest-sha256=57907a863ffecc80ddf42aed1d9c19690a1eadf791ebd146af5690ebd361c952 --gcc-pic-runtime-build=$P/shared-musl-pic-libgcc-v2/artifact-rv64-debug-v2d --gcc-pic-runtime-manifest-sha256=d08df562d830a3034d4eba05ea0058a374a5dcb4f739963151ab7d94f967341a"
 [rv32]="--linker-build=$P/shared-musl-build-v1/dynamic-linkers-v1/rv32 --linker-manifest-sha256=bd108b74a6f65c42055638ced0d3a28263f2f7b7f785b1d1cec3f1afc820abcd --gcc-pic-runtime-build=$P/shared-musl-pic-libgcc-v2/artifact-rv32-debug-v2d --gcc-pic-runtime-manifest-sha256=bc4ab3484442fd63b155961b00853d2fd97dd32c2923aaecbc4edf84a92ddd61"
 [loongarch64]="--linker-build=$P/shared-musl-build-v1/dynamic-linkers-v1/loongarch64 --linker-manifest-sha256=30648657ed605c2ed1786ecae4d2173e0d52d1033912f1fdcfc17630bc4d4215 --gcc-pic-runtime-build=$P/shared-musl-pic-libgcc-v2/artifact-loongarch64-debug-v2d --gcc-pic-runtime-manifest-sha256=e2ad0472ba43a55d80f628c74ba575daf29f2e0c9f0bf00abc1133e07a653595"
 [mips]="--linker-build=$P/shared-musl-build-v1/dynamic-tools-mips-v1/mips --linker-manifest-sha256=dfb65c6dab0b92d967db7ee6093fffb8315fcedcd0089351787ca27f4995f925 --pic-runtime-build=$P/shared-musl-mips-runtime-v3/artifact-mips-debug-v3 --pic-runtime-manifest-sha256=ac939b334f9399c99d5fb823c7568238454d16d0fe3129b65f27266a047c2063"
 [mips64]="--linker-build=$P/shared-musl-build-v1/dynamic-tools-mips64-v1/mips64 --linker-manifest-sha256=ea9a66fc33b50b175eb217f265d3215c7690e8afa59099e401d7e82cc57788a0 --pic-runtime-build=$P/shared-musl-mips-runtime-v1/artifact-mips64-debug-v2 --pic-runtime-manifest-sha256=c2abd31152507259a6bec9829fba00a2f80c853ae0773eb4515c123a871c314c --softfp-build=$Q/mips64-softfp-build-v4-debug --softfp-manifest-sha256=a96d034437f059a0f3b37d266962f0d34f3fa42080275b99da1fcd2c82570486"
 [ppc]="--ppc-pic-runtime-build=$P/shared-musl-ppc-runtime-v1/debug --ppc-pic-runtime-manifest-sha256=aa1043cf6574ab0b246c15a6bfa1c93909e1b6bbcdd834022922fa226e17c66c")
mkdir -p $F/shared $F/tests $F/logs; cd $O
echo "start $(date -Is) os=$(git rev-parse --short HEAD) dirty=$(git status --porcelain --untracked-files=no | wc -l)" >> $F/build-summary.txt
for a in ${@:-i386 x86_64 aarch64 arm32 rv64 rv32 loongarch64 mips mips64 ppc}; do
  for try in 1 2; do
    rm -rf $F/shared/$a-debug $F/tests/$a-debug
    xmake musl-shared-build --arch=$a --mode=debug --archive=/home/tab/port-archives/musl-1.2.5.tar.gz --toolchain=${TC[$a]} \
        --out=$F/shared/$a-debug --jobs=16 ${X[$a]} > $F/logs/shared-$a.log 2>&1 &&
    xmake shared-musl-tests-build --arch=$a --mode=debug --shared-build=$F/shared/$a-debug \
        --shared-manifest-sha256=$(sha256sum $F/shared/$a-debug/manifest.json | cut -d' ' -f1) --toolchain=${TC[$a]} \
        --out=$F/tests/$a-debug > $F/logs/tests-$a.log 2>&1 && { echo "$a ok try=$try" >> $F/build-summary.txt; break; }
    echo "$a FAIL try=$try" >> $F/build-summary.txt
  done
done
echo "done $(date -Is)" >> $F/build-summary.txt
