#!/bin/sh
# Stops one of this task's build containers as soon as its current attempt log
# shows the builder's -j1 fallback, so the driver starts a fresh ccache-backed
# -j6 attempt instead of a serial rebuild. Prints one line per stop.
S=/media/data1/tab-work/qemu-virgl
ROUND=$1
while true; do
  for log in $S/logs/build-*.$ROUND.attempt*.log; do
    [ -e "$log" ] || continue
    grep -q "retrying unfinished work with -j1" "$log" || continue
    [ -e "$log.failfast" ] && continue
    a=$(basename "$log" | cut -d. -f1 | sed 's/^build-//')
    for id in $(podman ps -q --filter ancestor=localhost/systoolchain-virgl-builder:22.04-ccache); do
      if podman inspect --format '{{join .Config.Cmd " "}}' "$id" | grep -q -- "--arch=$a --prefix"; then
        podman stop -t 2 "$id" >/dev/null 2>&1
        touch "$log.failfast"
        echo "stopped $a ($(basename $log)) at -j1 fallback"
      fi
    done
  done
  sleep 15
done
