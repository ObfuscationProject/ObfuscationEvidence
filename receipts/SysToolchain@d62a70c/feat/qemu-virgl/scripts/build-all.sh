#!/bin/sh
# Builds, verifies and packages the given targets, four at a time.
S=/media/data1/tab-work/qemu-virgl
printf '%s\n' "$@" | xargs -P4 -I{} sh -c 'set -- {}; a=${1%%:*}; t=${1#*:}; n=1; while [ -e '$S'/logs/build-$a.try$n.log ] || [ -e '$S'/logs/build-$a.try$n-*.log ]; do n=$((n+1)); done; '$S'/scripts/build-one.sh $a $t 6 > '$S'/logs/build-$a.try$n.log 2>&1; echo "$a try$n exit=$?"'
