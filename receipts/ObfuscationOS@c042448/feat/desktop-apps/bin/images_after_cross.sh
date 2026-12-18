#!/bin/bash
# Images for each profile once its cross build (TAG) finished; OS_TREE/KTREE select the trees.
W=/media/data1/tab-work/desktop-apps; TAG=${TAG:-d5}
for a in "$@"; do
  until grep -q "^$a try=.* rc=0" $W/logs/$TAG/summary.txt 2>/dev/null || [ $(grep -c "^$a try=" $W/logs/$TAG/summary.txt 2>/dev/null) -ge 2 ]; do sleep 20; done
  until grep -q "^$a-kernel-sdk" $W/logs/${SDKLOG:-kernel-sdk-combo}/summary.txt; do sleep 20; done
  if grep -q "^$a try=.* rc=0" $W/logs/$TAG/summary.txt; then DESK=$TAG IMG=i-$TAG $W/bin/image.sh $a
  else echo "$a image=skipped-cross-failed $(date -Is)" >> $W/logs/i-$TAG/summary.txt; fi
done
