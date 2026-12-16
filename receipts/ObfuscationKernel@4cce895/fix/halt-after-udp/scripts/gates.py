#!/usr/bin/env python3
"""gates.py: the OS packages and installer gates (feat/packages-installer c750c4c) on the fix-asis images, two at a time:
scripts/test_packages.py (6 boots) and scripts/test_installer.py --format-size 32 (3 boots, guest mke2fs via pkg format)."""
import concurrent.futures as cf, shutil, subprocess, sys, time
from pathlib import Path
S = Path('/media/data1/tab-work/halt-after-udp'); OS = S / 'os'; STC = Path.home() / '.cache/systoolchain-0.1.0/tc'
T = {'i386': ('i386-elf', 'i386'), 'x86_64': ('x86_64-elf', 'x86_64'), 'aarch64': ('aarch64-elf', 'aarch64'),
     'arm32': ('arm-none-eabi', 'arm'), 'rv64': ('riscv64-elf', 'riscv64'), 'rv32': ('riscv32-elf', 'riscv32'),
     'loongarch64': ('loongarch64-elf', 'loongarch64'), 'mips': ('mips-elf', 'mips'), 'mips64': ('mips64-elf', 'mips64'),
     'ppc': ('powerpc-eabi', 'ppc')}
R = S / 'gates.txt'
def one(job):
    lane, arch = job; art = S / 'art' / 'fix-asis' / arch
    while not (art / 'SHA256SUMS').exists(): time.sleep(20)
    qemu = STC / T[arch][0] / 'bin' / f'qemu-system-{T[arch][1]}'
    for attempt in (1, 2):
        out = S / 'gates' / f'{arch}-{lane}'
        if out.exists(): shutil.rmtree(out)
        out.parent.mkdir(parents=True, exist_ok=True)
        if lane == 'packages':
            cmd = ['python3', '-B', 'scripts/test_packages.py', '--arch', arch, '--qemu', qemu, '--kernel', art / 'kernel.bin',
                   '--rootfs', art / 'rootfs.ext4.img', '--out', out, '--timeout', '300']
        else:
            # The x86 image is a locked IDE disk: the installer lane boots its own copy (as the round 2 matrix).
            installer = art / 'installer-kernel.bin'
            if not installer.exists(): shutil.copy2(art / 'kernel.bin', installer)
            cmd = ['python3', '-B', 'scripts/test_installer.py', '--arch', arch, '--qemu', qemu, '--recovery-kernel',
                   art / 'recovery-kernel.bin', '--kernel', installer, '--format-size', '32', '--out', out, '--timeout', '300']
        log = S / 'gates' / f'{arch}-{lane}.log'
        with log.open('a') as f:
            f.write('$ ' + ' '.join(map(str, cmd)) + f'  (attempt {attempt})\n'); f.flush()
            p = subprocess.run([str(c) for c in cmd], cwd=OS, stdout=f, stderr=subprocess.STDOUT)
        text = log.read_text(errors='replace')
        if p.returncode and attempt == 1 and ('Segmentation fault' in text or 'returncode=-11' in text or 'SIGSEGV' in text or 'guest exited' in text):
            with (S / 'crashes.txt').open('a') as f: f.write(f"{time.strftime('%FT%T')} gate {arch} {lane} rc={p.returncode} -> rerun\n")
            continue
        break
    last = [l for l in text.splitlines() if l.strip()][-1][:200]
    with R.open('a') as f: f.write(f'{arch} {lane} rc={p.returncode} attempts={attempt} {last}\n')
jobs = [(lane, a) for a in sys.argv[1:] for lane in ('installer', 'packages')]
with R.open('a') as f: f.write(f"start {time.strftime('%FT%T')} os={subprocess.check_output(['git','-C',str(OS),'rev-parse','--short','HEAD'],text=True).strip()}\n")
with cf.ThreadPoolExecutor(2) as pool: list(pool.map(one, jobs))
with R.open('a') as f: f.write(f"done {time.strftime('%FT%T')}\n")
