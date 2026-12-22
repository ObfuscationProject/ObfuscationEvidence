#!/bin/bash
# suite.sh TAG [module...]: OS tool suite, one process per module, 8 at a time, from a snapshot; a crash is rerun and recorded
. $(dirname $0)/env.sh; tag=$1; shift; S=$W/suite/$tag/tree; mkdir -p $S; rsync -a --delete --exclude /build --exclude /.xmake --exclude /.git $OS/ $S/
export OK_TEST_KERNEL_SDK=$W/sdk/x86_64 OK_TEST_KERNEL_ARCH=x86_64 OK_TEST_KERNEL_MODE=debug
R=$W/suite/$tag; rm -f $R/*.log $R/*.rc; cd $S; git init -q . 2>/dev/null; mods=("$@"); [ ${#mods[@]} = 0 ] && mods=($(ls tests/tools/test_*.py | xargs -n1 basename | sed 's/.py$//'))
one() { m=$1; for t in 1 2 3; do mkdir -p $TMPDIR/s-$m; TMPDIR=$TMPDIR/s-$m timeout 3000 python3 -B -m unittest discover -s tests/tools -p "$m.py" > $R/$m.log 2>&1; rc=$?; rm -rf $TMPDIR/s-$m
  echo "$m rc=$rc try=$t $(grep -a "^Ran\|^OK\|^FAILED" $R/$m.log | tr '\n' ' ')" >> $R/all.rc; [ $rc -ge 128 ] || grep -qa "Segmentation fault\|dumped core\|SIGSEGV" $R/$m.log && [ $rc -ne 0 ] || break; done; }
export -f one; export R TMPDIR; printf '%s\n' "${mods[@]}" | xargs -P 8 -I{} bash -c 'one {}'
echo "modules $(wc -l < $R/all.rc) failed: $(grep -v "rc=0" $R/all.rc | cut -d' ' -f1 | tr '\n' ' ')"
