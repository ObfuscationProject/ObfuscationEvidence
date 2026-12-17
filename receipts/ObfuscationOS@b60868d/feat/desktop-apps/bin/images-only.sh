#!/bin/bash
W=/media/data1/tab-work/desktop-apps
for a in "$@"; do DESK=${DESK:-d4} IMG=${IMG:-i-d4s} $W/bin/image.sh $a; done
echo "images done $(date -Is)" >> $W/logs/${IMG:-i-d4s}/summary.txt
