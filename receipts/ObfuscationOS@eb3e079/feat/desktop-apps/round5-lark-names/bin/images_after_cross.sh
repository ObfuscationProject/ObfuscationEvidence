#!/bin/bash
# Images for each profile once its cross build (TAG) finished.
W=/media/data1/tab-work/lark-names; TAG=${TAG:-d1}
for a in "$@"; do
  until grep -q "^$a try=.* rc=0" $W/logs/$TAG/summary.txt 2>/dev/null || [ "$(grep -c "^$a try=" $W/logs/$TAG/summary.txt 2>/dev/null || true)" -ge 3 ] 2>/dev/null; do sleep 20; done
  if grep -q "^$a try=.* rc=0" $W/logs/$TAG/summary.txt; then DESK=$TAG IMG=i-$TAG $W/bin/image.sh $a
  else echo "$a image=skipped-cross-failed $(date -Is)" >> $W/logs/i-$TAG/summary.txt; fi
done
