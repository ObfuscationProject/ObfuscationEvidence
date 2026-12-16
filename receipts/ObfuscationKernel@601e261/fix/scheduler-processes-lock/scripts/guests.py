#!/usr/bin/env python3
"""guests.py PLAN: run repro_halt_udp.py for each 'tag arch nic workload' line of PLAN, two QEMU at a time.
Waits for $S/art/<tag>/<arch>/recovery-kernel.bin. A run whose QEMU died by a signal (host SIGSEGV) or that
reached no prompt is rerun once (noted). Results: $S/guest/<tag>/<arch>-<nic>-<workload>.json, summary in
$S/guests-<plan name>.txt."""
import concurrent.futures as cf, json, os, subprocess, sys, time
from pathlib import Path
S = Path('/media/data1/tab-work/halt-after-udp'); STC = Path.home() / '.cache/systoolchain-0.1.0/tc'
T = {'i386': ('i386-elf', 'i386'), 'x86_64': ('x86_64-elf', 'x86_64'), 'aarch64': ('aarch64-elf', 'aarch64'),
     'arm32': ('arm-none-eabi', 'arm'), 'rv64': ('riscv64-elf', 'riscv64'), 'rv32': ('riscv32-elf', 'riscv32'),
     'loongarch64': ('loongarch64-elf', 'loongarch64'), 'mips': ('mips-elf', 'mips'), 'mips64': ('mips64-elf', 'mips64'),
     'ppc': ('powerpc-eabi', 'ppc')}
plan = Path(sys.argv[1]); summary = S / f'guests-{plan.stem}.txt'
def one(line):
    tag, arch, nic, workload = line.split()
    kernel = S / 'art' / tag / arch / 'recovery-kernel.bin'
    while not kernel.exists(): time.sleep(20)
    out = S / 'guest' / tag / f'{arch}-{nic}-{workload}.json'; out.parent.mkdir(parents=True, exist_ok=True)
    os_tree = S / (os.environ.get('OK_GUEST_TREE') or ('os-proto' if 'proto' in tag else 'os'))
    for attempt in (1, 2):
        cmd = [sys.executable, '-B', str(S / 'repro_halt_udp.py'), '--os-tree', str(os_tree), '--arch', arch,
               '--qemu', str(STC / T[arch][0] / 'bin' / f'qemu-system-{T[arch][1]}'), '--kernel', str(kernel),
               '--nic', nic, '--workload', workload, '--out', str(out)]
        p = subprocess.run(cmd, capture_output=True, text=True)
        try: rec = json.loads(out.read_text())
        except Exception: rec = {'result': f'runner-rc={p.returncode}'}
        crashed = rec.get('result') in ('no-prompt',) or (rec.get('qemu_returncode', -9) not in (-9,)) or p.returncode
        if crashed and attempt == 1:
            with (S / os.environ.get('OK_CRASH_LOG', 'crashes.txt')).open('a') as f: f.write(f"{time.strftime('%FT%T')} guest {tag} {arch} {nic} {workload} result={rec.get('result')} qemu_rc={rec.get('qemu_returncode')} runner_rc={p.returncode} -> rerun\n")
            continue
        break
    text = f"{tag} {arch} nic={nic} workload={workload} result={rec.get('result')} net={rec.get('net_syscalls_at_exit')} attempts={attempt} out={' | '.join((rec.get('halt_output') or [])[:3])[:160]}"
    with summary.open('a') as f: f.write(text + '\n')
    print(text, flush=True)
lines = [l for l in plan.read_text().splitlines() if l.strip() and not l.startswith('#')]
with summary.open('a') as f: f.write(f"start {time.strftime('%FT%T')} {len(lines)} runs\n")
with cf.ThreadPoolExecutor(int(os.environ.get('OK_GUEST_WORKERS', '2'))) as pool: list(pool.map(one, lines))
with summary.open('a') as f: f.write(f"done {time.strftime('%FT%T')}\n")
