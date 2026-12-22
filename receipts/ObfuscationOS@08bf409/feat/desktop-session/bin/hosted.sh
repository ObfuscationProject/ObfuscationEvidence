#!/bin/bash
# Hosted compositor and desktop suites with sanitizers, from a snapshot of the tree.
. $(dirname $0)/env.sh; S=$W/snap-hosted; mkdir -p $S; rsync -a --delete --exclude /build --exclude /.xmake --exclude /.git $OS/ $S/; cd $S
rm -rf $W/hosted-comp $W/hosted-desk
step hosted-comp python3 -B tests/compositor/run_host_tests.py --archives $IN/archives --fonts $IN/fonts --output $W/hosted-comp --sanitize
step hosted-desk python3 -B tests/desktop/run_host_tests.py --archives $IN/archives --fonts $IN/fonts --scanner $DA/scanner --output $W/hosted-desk --sanitize
for v in "" "--mode 1024x768 --locale zh"; do n=shell-${v:+wide}; rm -rf $W/hosted-$n
step hosted-$n python3 -B tests/desktop/run_shell_tests.py --desktop $W/hosted-desk/build --compositor $W/hosted-desk/compositor --fonts $IN/fonts/share/fonts/okgui --output $W/hosted-$n $v; done
