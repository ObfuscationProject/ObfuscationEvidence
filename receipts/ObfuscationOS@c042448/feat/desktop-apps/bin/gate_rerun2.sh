#!/bin/bash
# After g6: rerun the profiles without a pass in g6b.
W=/media/data1/tab-work/desktop-apps
while pgrep -f "RUN=g6 \|gates.sh x86_64 arm32 ppc i386 aarch64" >/dev/null || pgrep -f "bin/gates.sh x86_64 arm32 ppc i386" >/dev/null; do sleep 30; done
todo=""
for a in x86_64 arm32 ppc i386 aarch64 rv64 rv32 loongarch64 mips mips64; do
  grep -q "^$a try=.* PASS" $W/gate/g6/summary.txt || todo="$todo $a"
done
[ -n "$todo" ] && OS_TREE=$W/os-gate TAG=d7 RUN=g6b REF=hostt9/build $W/bin/gates.sh $todo
echo "rerun done:$todo"
