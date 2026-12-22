#!/bin/bash
cd /media/data1/tab-work/desktop-session/integration
while kill -0 $1 2>/dev/null; do sleep 5; done
taskset -c 0-9 bin/hosted.sh; taskset -c 0-9 bin/docrun.sh > logs/docrun.log 2>&1
