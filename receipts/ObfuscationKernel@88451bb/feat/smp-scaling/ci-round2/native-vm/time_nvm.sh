#!/bin/bash
# time_nvm.sh <tree> <arch> <outdir> -- the test_native_vm.py --sanitize build and runs, timed separately.
R=$1; a=$2; O=$3; mkdir -p $O; A=${a^^}
F="-fsanitize=address,undefined -fno-sanitize=vptr -fno-omit-frame-pointer"
export ASAN_OPTIONS=detect_leaks=0:halt_on_error=1 UBSAN_OPTIONS=halt_on_error=1
for v in cow eager; do D=""; [ $v = cow ] && D=-DOK_NATIVE_COW_FORK
  s=$(date +%s.%N); g++ -std=c++23 -O2 -Wall -Wextra -Wpedantic -Werror -fno-exceptions -ffunction-sections -fdata-sections -Wl,--gc-sections $F -DOK_ARCH_TARGET_$A $D -I$R/include $R/tests/host/native_vm_tests.cpp $R/src/sched/process.cpp $R/src/memory/memory.cpp -o $O/nvm-$v-$a || exit 1
  c=$(date +%s.%N); $O/nvm-$v-$a > $O/run-$v-$a.log 2>&1 || { echo FAIL run; exit 1; }
  r=$(date +%s.%N); $O/nvm-$v-$a --modeled-qualified-pool > $O/runq-$v-$a.log 2>&1 || { echo FAIL runq; exit 1; }
  q=$(date +%s.%N); printf "%s %s compile=%.1f run=%.1f qualified=%.1f\n" $a $v $(echo "$c-$s"|bc) $(echo "$r-$c"|bc) $(echo "$q-$r"|bc)
done
