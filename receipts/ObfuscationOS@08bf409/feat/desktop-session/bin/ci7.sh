#!/bin/bash
# as ci6.sh; the tool suite (artifact-test) only on the CI's own profiles, since suite.sh ran it whole
. $(dirname $0)/env.sh; J=5
for a in "$@"; do S=$W/src/$a; rsync -rlpt --checksum --delete --exclude /build --exclude /.xmake --exclude /.git $OS/ $S/; cd $S
 step ci-conf-$a xmake f -c -y -m debug -a $a --systoolchain_dir=$STC/${T[$a]} --kernel_sdk=$W/sdk/$a
 step ci-check-$a bash -c "xmake -y -j$J -b kernel-sdk-check && xmake -y -j$J -b uapi-test && xmake -y -j$J -b libc-test"
 step ci-distro-$a xmake qemu-distro --fs=simplefs --require-native --timeout=600
 step ci-tty-$a xmake tty-sessions-test --timeout=600
done
echo "ci7 done $(date -Is)" >> $W/logs/summary.txt
