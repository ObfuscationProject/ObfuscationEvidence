#!/bin/bash
# the CI's own acceptance steps on each profile: qemu-distro --require-native from the default configuration, terminal sessions, contract tests
. $(dirname $0)/env.sh; J=9
while [ -n "$1" ] && kill -0 $1 2>/dev/null; do sleep 5; done; shift
for a in "$@"; do S=$W/src/$a; rsync -rlpt --checksum --delete --exclude /build --exclude /.xmake --exclude /.git $OS/ $S/; cd $S
 pp=(); [ $a = ppc ] && pp=(--native-profile)
 step ci-conf-$a xmake f -c -y -m debug -a $a --systoolchain_dir=$STC/${T[$a]} --kernel_sdk=$W/sdk/$a
 step ci-contract-$a bash -c "xmake -y -j$J -b artifact-test && xmake -y -j$J -b kernel-sdk-check && xmake -y -j$J -b uapi-test && xmake -y -j$J -b libc-test"
 while [ $(pgrep -fc "^[^ ]*qemu-system.*desktop-session/integration") -ge 4 ]; do sleep 5; done
 step ci-distro-$a xmake qemu-distro --fs=simplefs --require-native --timeout=600
 case $a in x86_64|ppc|arm32) step ci-tty-$a xmake tty-sessions-test --timeout=600;; esac
done
echo "ci6 done $(date -Is)" >> $W/logs/summary.txt
