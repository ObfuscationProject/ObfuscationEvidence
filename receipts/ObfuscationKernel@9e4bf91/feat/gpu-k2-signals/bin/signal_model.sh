#!/bin/bash
# Dev build of the module file signal model only (the runner builds it too).
set -e
ROOT=${ROOT:-/media/data1/Project/System/ObfuscationProject/wt/kernel-gpu-k2-signals}
OUT=${OUT:-/media/data1/tab-work/gpu-k2/signals/dev/module-file-signals}
cd "$ROOT"
SRC=$(python3 - <<'PY'
from pathlib import Path
root=Path('.')
s=[]
for part in ("core","rescue","driver","fs","gui","interrupt","ipc","memory","net","posix","sched","smp","syscall","user"):
    s+= [str(p) for p in sorted((root/"src"/part).rglob("*.cpp")) if p.name not in ("entry.cpp","kernel_main.cpp","runtime.cpp") and p.parent.name!="runtime"]
s+=["src/arch/arch.cpp","src/arch/terminal_power.cpp","src/arch/x86_64/ops.cpp"]
print(" ".join(s))
PY
)
g++ -std=c++23 -O1 -Wall -Wextra -Wpedantic -Werror -ffunction-sections -fdata-sections -Wl,--gc-sections ${SAN} \
  -DOK_ARCH_TARGET_X86_64 -I include tests/host/module_file_signal_tests.cpp $SRC -o "$OUT"
"$OUT"
