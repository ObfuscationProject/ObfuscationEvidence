#!/bin/bash
# Cross builds then images for the given profiles (TAG names the build set; images in i-TAG).
W=/media/data1/tab-work/desktop-apps; TAG=${TAG:-d4}
for a in "$@"; do
  TAG=$TAG $W/bin/cross.sh $a
  if tail -2 $W/logs/$TAG/summary.txt | grep -q "^$a try=.* rc=0"; then
    DESK=$TAG IMG=i-$TAG $W/bin/image.sh $a
  else
    echo "$a image=skipped-cross-failed $(date -Is)" >> $W/logs/i-$TAG/summary.txt
  fi
done
echo "matrix done $(date -Is)" >> $W/logs/i-$TAG/summary.txt
