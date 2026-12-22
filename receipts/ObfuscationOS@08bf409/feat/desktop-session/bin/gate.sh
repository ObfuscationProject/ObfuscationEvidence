#!/bin/bash
# usage: IMG=desktop gate.sh SCRIPT TAG arch...  (scripts/SCRIPT.py; image img/ARCH/$IMG; REF=host reference; X=extra args)
. $(dirname $0)/env.sh; s=$1; tag=$2; shift 2; mkdir -p $W/gate/$tag $W/guest; IMG=${IMG:-desktop}
for a in "$@"; do x=($X); [ $a = ppc ] && [ -z "$NP" ] && x+=(--native-profile); [ -n "$REF" ] && x+=(--reference $REF); [ -n "$PKG" ] && x+=(--package $W/c/$a/stage)
 S=$W/snap-$tag-$a; mkdir -p $S; rsync -a --delete --exclude /build --exclude /.xmake --exclude /.git $OS/ $S/
 for try in 1 2 3; do
  o=$W/gate/$tag/$a-$try; rm -rf $o; st=$(date +%s); cp $W/img/$a/$IMG/kernel.bin $W/guest/$tag-$a.bin; cp --sparse=always $W/img/$a/$IMG/rootfs.img $W/guest/$tag-$a.img
  [ -n "$OUTFLAG" ] || OUTFLAG=--out
  timeout 9000 python3 -B $S/scripts/$s.py --arch $a --qemu $STC/${T[$a]}/bin/qemu-system-${Q[$a]} --kernel $W/guest/$tag-$a.bin --rootfs $W/guest/$tag-$a.img \
    $OUTFLAG $o --timeout ${TMO:-1800} "${x[@]}" > $W/gate/$tag/$a-$try.log 2>&1; rc=$?
  hc=no; grep -aq "Segmentation fault\|SIGSEGV\|SIGBUS\|dumped core" $W/gate/$tag/$a-$try.log && hc=yes; [ $rc -ge 128 ] && [ $rc -ne 143 ] && hc=yes
  echo "$a try=$try rc=$rc host_crash=$hc seconds=$(( $(date +%s) - st )) $(tail -1 $W/gate/$tag/$a-$try.log)" | tee -a $W/gate/$tag/summary.txt
  [ $rc -eq 0 ] && break; [ $hc = yes ] || break
 done; rm -rf $S $W/guest/$tag-$a.*; done
