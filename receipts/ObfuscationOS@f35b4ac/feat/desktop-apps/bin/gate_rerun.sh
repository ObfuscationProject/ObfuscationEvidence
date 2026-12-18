#!/bin/bash
W=/media/data1/tab-work/desktop-apps
while pgrep -f "gates.sh x86_64 arm32 ppc i386" >/dev/null; do sleep 30; done
OS_TREE=$W/os-gate TAG=d6 RUN=g5b REF=hostt5/build $W/bin/gates.sh arm32 ppc
