#!/bin/bash
# wait up to 175 s, or until a new line appears in the gate summaries or a failed step
cd /media/data1/tab-work/desktop-session/integration; n() { cat gate/*/summary.txt | wc -l; }; f() { grep -c " rc=[1-9]" logs/summary.txt; }
a=$(n); b=$(f); for i in $(seq 52); do sleep 3; [ $(n) != $a ] || [ $(f) != $b ] && break; done
date +%T; tail -n 2 logs/summary.txt; grep " rc=[1-9]" logs/summary.txt | tail -n +$((b+1)); ls -t gate/*/summary.txt | head -2 | xargs tail -qn 1 | cut -c1-110; tail -qn 1 $(find gate -name "*-1.log" -mmin -4) 2>/dev/null | cut -c1-90
