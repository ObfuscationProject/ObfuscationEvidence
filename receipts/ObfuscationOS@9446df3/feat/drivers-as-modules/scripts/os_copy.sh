#!/bin/bash
# Make a fresh git-archive copy of the OS head: os_copy.sh NAME -> $W/os-NAME
source /media/data1/tab-work/module-loader-abi87/scripts/env.sh
C=$W/os-$1; rm -rf $C; mkdir -p $C
git -C $O archive HEAD | tar -x -C $C && git -C $O rev-parse --short HEAD > $C/.archive-commit && echo $C
