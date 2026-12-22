#!/bin/bash
# wait 170 s or until something fails; then all results of the final round in short
cd /media/data1/tab-work/desktop-session/integration; bad() { cat gate/fin*/summary.txt gate/lf-*/summary.txt logs/summary.txt 2>/dev/null | grep -c " rc=[1-9]"; }
b=$(bad); for i in $(seq 56); do sleep 3; [ $(bad) != $b ] && break; done
date +%T; tail -n 2 logs/summary.txt; for f in gate/fin*/summary.txt gate/lf-*/summary.txt; do sed "s|^|$(basename $(dirname $f)) |" $f; done | awk '{print $1,$2,$4,$6}' | paste -sd';'
grep " rc=[1-9]" logs/summary.txt | tail -n 2
