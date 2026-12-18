#!/bin/sh
# usage: build-one.sh ARCH TRIPLE JOBS  -- builds, verifies and packages one target in the 22.04 image
set -eu
WT=/media/data1/Project/System/ObfuscationProject/wt/systoolchain-qemu-virgl
S=/media/data1/tab-work/qemu-virgl
exec podman run --rm --network=host -v "$WT:$WT" -v "$S:$S" -w "$WT" \
  -e SYSTOOLCHAIN_SOURCE_CACHE=$S/cache/sources -e SYSTOOLCHAIN_BUILD_CACHE=$S/cache/work \
  -e SYSTOOLCHAIN_HOST_CC="ccache gcc" -e SYSTOOLCHAIN_HOST_CXX="ccache g++" -e CCACHE_DIR=$S/cache/ccache -e XMAKE_GLOBALDIR=$S/cache/xmake-global-$1 \
  localhost/systoolchain-virgl-builder:22.04-ccache sh -c "
    set -e
    xmake test-matrix
    xmake build-toolchain --arch=$1 --prefix=$S/toolchains/$2 --jobs=$3
    xmake package-toolchain --arch=$1 --sdkdir=$S/toolchains/$2 --output-dir=$S/release
  "
