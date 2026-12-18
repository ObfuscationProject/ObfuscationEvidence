#!/bin/bash
# Cross builds (d7), images (i-d7) and the gate (g6) for the art-direction round, chained.
W=/media/data1/tab-work/desktop-apps
FONTS=fonts-r TAG=d7 $W/bin/cross.sh "$@" &
OS_TREE=$W/os-gate KTREE=$W/kernel-combo TAG=d7 $W/bin/images_after_cross.sh "$@" &
wait
