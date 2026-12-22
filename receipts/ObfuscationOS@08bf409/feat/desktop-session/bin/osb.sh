#!/bin/bash
# usage: osb.sh "comp desk net gimg eimg cons stand cfix sfs" arch...   builds from the OS worktree as it is now.
# comp desk net: port programs into c/ d/ n/ARCH; images into img/ARCH/{desktop,ext4,console,stand,cfix}/
. $(dirname $0)/env.sh; what=$1; shift
AR=$IN/archives; FONTS=${FONTS:-$IN/fonts}; P=$DA/ports; BB=${BB:-$W/bb}
conf() { local a=$1; shift; step conf-$a xmake f -c -y -m debug -a $a --systoolchain_dir=$STC/${T[$a]} --kernel_sdk=$W/sdk/$a "$@"; }
bbdir() { [ -f $BB/$1/manifest.json ] && echo $BB/$1 || echo $P/busybox-$1-debug; }
S0=$OS
for a in "$@"; do rev=$(git -C $S0 rev-parse HEAD); [ -z "$(git -C $S0 status --porcelain)" ] || rev=$rev-dirty
  S=$W/src/$a; mkdir -p $S; rsync -rlpt --checksum --delete --exclude /build --exclude /.xmake --exclude /.git $OS/ $S/
  I=$W/img/$a; mkdir -p $I $W/{c,d,n}
  x=(); [ $a = ppc ] && x+=(--ppc-clang /usr/lib/llvm-18/bin/clang)
  [ $a = mips64 ] && x+=(--softfp-build $DA/softfp-mips64-debug --softfp-manifest-sha256 $(sha $DA/softfp-mips64-debug))
  cd $S
  for w in $what; do
    u=(--userland_build=$(bbdir $a) --userland_manifest_sha256=$(sha $(bbdir $a)))
    dk=(); [ -f $W/d/$a/manifest.json ] && dk=(--compositor_build=$W/c/$a --compositor_manifest_sha256=$(sha $W/c/$a) --desktop_build=$W/d/$a --desktop_manifest_sha256=$(sha $W/d/$a))
    ns=(); [ -f $W/n/$a/manifest.json ] && ns=(--net_services_build=$W/n/$a --net_services_manifest_sha256=$(sha $W/n/$a))
    rm -f $I/*/.none; case $w in gimg) rm -f $I/desktop/commit;; eimg) rm -f $I/ext4/commit;; cons) rm -f $I/console/commit;; stand|plain|cfix|csess|sgui) rm -f $I/$w/commit;; esac
    case $w in
    comp) rm -rf $W/c/$a; step comp-$a python3 -B tools/build_compositor.py build --arch $a --mode debug --musl-build $P/musl-$a-debug --toolchain $KTC/${T[$a]} "${x[@]}" --kernel-sdk $W/sdk/$a --scanner $DA/scanner --archives $AR --out $W/c/$a || break;;
    desk) rm -rf $W/d/$a; step desk-$a python3 -B tools/build_desktop.py build --arch $a --mode debug --musl-build $P/musl-$a-debug --toolchain $KTC/${T[$a]} "${x[@]}" --scanner $DA/scanner --archives $AR --fonts $FONTS --fonts-manifest-sha256 $(sha $FONTS) --out $W/d/$a || break;;
    net) rm -rf $W/n/$a; step net-$a python3 -B tools/build_net_services.py --arch $a --mode debug --musl-build $P/musl-$a-debug --toolchain $KTC/${T[$a]} "${x[@]}" --out $W/n/$a || break;;
    bb) rm -rf $BB/$a; step bb-$a python3 -B tools/ports.py build --name busybox --arch $a --mode debug --archive $AR/busybox-1.37.0.tar.bz2 --musl-build $P/musl-$a-debug --toolchain $KTC/${T[$a]} "${x[@]}" --jobs $J --out $BB/$a || break;;
    gimg) conf $a "${u[@]}" "${dk[@]}" "${ns[@]}" && step gdistro-$a xmake -y -j$J -b distro_image && step groot-$a xmake -y -j$J -b rootfs-desktop && mkdir -p $I/desktop && cp build/$a/debug/distro/kernel.bin $I/desktop/ && cp build/$a/debug/rootfs.desktop.img $I/desktop/rootfs.img || break;;
    eimg) conf $a "${u[@]}" "${dk[@]}" && step edistro-$a xmake -y -j$J -b distro_image && step eroot-$a xmake -y -j$J -b rootfs-ext4 && mkdir -p $I/ext4 && cp build/$a/debug/distro/kernel.bin $I/ext4/ && cp build/$a/debug/rootfs.ext4.img $I/ext4/rootfs.img || break;;
    cons) conf $a && step cdistro-$a xmake -y -j$J -b distro_image && step croot-$a xmake -y -j$J -b rootfs-desktop && mkdir -p $I/console && cp build/$a/debug/distro/kernel.bin $I/console/ && cp build/$a/debug/rootfs.desktop.img $I/console/rootfs.img || break;;
    stand) conf $a --desktop_session=stand-ins && step sdistro-$a xmake -y -j$J -b distro_image && step sroot-$a xmake -y -j$J -b rootfs-desktop && mkdir -p $I/stand && cp build/$a/debug/distro/kernel.bin $I/stand/ && cp build/$a/debug/rootfs.desktop.img $I/stand/rootfs.img || break;;
    plain) conf $a && step pdistro-$a xmake -y -j$J -b distro_image && step proot-$a xmake -y -j$J -b rootfs-ext4 rootfs-simplefs && mkdir -p $I/plain && cp build/$a/debug/distro/kernel.bin $I/plain/ && cp build/$a/debug/rootfs.ext4.img $I/plain/rootfs.img && cp build/$a/debug/rootfs.simplefs.img $I/plain/ || break;;
    cfix) conf $a "${dk[@]}" && step cfix-$a xmake -y -j$J -b compositor-fixture-image && step cfs-$a xmake -y -j$J -b rootfs-simplefs && mkdir -p $I/cfix && cp build/$a/debug/fixtures/compositor/distro/kernel.bin $I/cfix/ && cp build/$a/debug/rootfs.simplefs.img $I/cfix/rootfs.img || break;;
    csess) mkdir -p $I/csess && cp $I/cfix/kernel.bin $I/csess/ && cp $I/plain/rootfs.img $I/csess/ && rm -rf $I/csess/package && cp -r build/$a/debug/fixtures/compositor/package/root $I/csess/package || break;;
    sgui) conf $a && step sgui-$a xmake -y -j$J -b system-gui-fixture-image && step sgfs-$a xmake -y -j$J -b rootfs-simplefs && mkdir -p $I/sgui && cp build/$a/debug/fixtures/system-gui/distro/kernel.bin $I/sgui/ && cp build/$a/debug/rootfs.simplefs.img $I/sgui/rootfs.img || break;;
  esac; case $w in gimg) k=desktop;; eimg) k=ext4;; cons) k=console;; stand|plain|cfix|csess|sgui) k=$w;; *) k=;; esac
  [ -n "$k" ] && [ -d $I/$k ] && echo $rev > $I/$k/commit; done
  echo "osb done $what $a $(date -Is)" >> $W/logs/summary.txt
done
