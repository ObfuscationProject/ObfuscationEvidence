#!/bin/sh
# Quick manual replica of the builder's graphics/QEMU stage (x86_64) to catch errors early.
set -eux
S=/media/data1/tab-work/qemu-virgl
P=$S/gfxprobe/prefix; B=$S/gfxprobe/build
rm -rf $S/gfxprobe; mkdir -p $P $B
python3 -m venv $B/venv
$B/venv/bin/python3 -m pip install --no-index --no-deps $S/cache/sources/src/qemu-10.2.0/python/wheels/meson-1.9.0-py3-none-any.whl
M=$B/venv/bin/meson
export PKG_CONFIG_PATH=$P/lib/pkgconfig CFLAGS=-O2 LDFLAGS='-Wl,-rpath,$ORIGIN:$ORIGIN/../lib'
COMMON="--prefix=$P --libdir=lib --libexecdir=libexec --buildtype=release --wrap-mode=nodownload -Dstrip=true -Ddefault_library=shared"
$M setup $B/epoxy $S/cache/sources/src/libepoxy-1.5.10 $COMMON -Ddocs=false -Dtests=false -Degl=yes -Dglx=yes -Dx11=true
ninja -C $B/epoxy -j16 && $M install -C $B/epoxy --no-rebuild
$M setup $B/virgl $S/cache/sources/src/virglrenderer-1.3.0 $COMMON -Dplatforms=egl,glx -Dvenus=true -Dvulkan-dload=true -Drender-server-worker=process -Dvideo=false -Dtests=false -Dtracing=none
ninja -C $B/virgl -j16 && $M install -C $B/virgl --no-rebuild
export LDFLAGS='-Wl,-rpath,$ORIGIN/../lib:$ORIGIN/..'
mkdir -p $B/qemu && cd $B/qemu
$S/cache/sources/src/qemu-10.2.0/configure --target-list=x86_64-softmmu --prefix=$P --libdir=lib --without-default-features --disable-docs --disable-werror --disable-user --disable-linux-user --disable-bsd-user --disable-tools --disable-guest-agent --disable-rust --enable-modules --disable-plugins --disable-download --enable-sdl --enable-gtk --enable-opengl --enable-virglrenderer --enable-pixman --enable-fdt=internal --enable-strip
ninja -j16 qemu-system-x86_64 modules && ninja install
