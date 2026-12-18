"""Collects the feat/qemu-virgl qualification receipt into ObfuscationEvidence.

usage: python3 -I collect_evidence.py OUTDIR HEAD_SHA
"""
import hashlib
import json
import lzma
import platform
import re
import shutil
import subprocess
import sys
from pathlib import Path

S = Path('/media/data1/tab-work/qemu-virgl')
OUT = Path(sys.argv[1])
HEAD = sys.argv[2]
TARGETS = [('i386', 'i386-elf'), ('x86_64', 'x86_64-elf'), ('aarch64', 'aarch64-elf'),
           ('arm32', 'arm-none-eabi'), ('rv64', 'riscv64-elf'), ('rv32', 'riscv32-elf'),
           ('loongarch64', 'loongarch64-elf'), ('mips', 'mips-elf'), ('mips64', 'mips64-elf'),
           ('ppc', 'powerpc-eabi')]
ANSI = re.compile(r'\x1b\[[0-9;]*m')


def sha256(path):
    h = hashlib.sha256()
    with open(path, 'rb') as f:
        for chunk in iter(lambda: f.read(1 << 20), b''):
            h.update(chunk)
    return h.hexdigest()


def clean(text):
    return ANSI.sub('', text)


def xz_copy(src, dst):
    dst.parent.mkdir(parents=True, exist_ok=True)
    with open(src, 'rb') as f, lzma.open(dst, 'wb', preset=9) as g:
        g.write(clean(f.read().decode('utf-8', 'replace')).encode())


def excerpt(src, dst):
    lines = clean(src.read_text('utf-8', 'replace')).splitlines()
    keep = [f'{i + 1}: {l}' for i, l in enumerate(lines)
            if re.search(r'internal compiler error|Segmentation fault|^\[(build|verify|package|ok)\]|'
                         r'retrying unfinished|^error:|Error [0-9]', l)]
    dst.parent.mkdir(parents=True, exist_ok=True)
    dst.write_text('\n'.join(['# matching lines'] + keep + ['', '# last 40 lines'] + lines[-40:]) + '\n')


def attempts():
    results = {}
    for driver in sorted((S / 'logs').glob('build-all.round*.log')):
        for line in clean(driver.read_text()).splitlines():
            m = re.match(r'(\S+) (round\d+) (attempt\d+).* exit=(\d+)', line)
            if m:
                results[(m[1], m[2], m[3])] = int(m[4])
    return results


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    driver_exits = attempts()
    targets = {}
    for arch, triple in TARGETS:
        logs = sorted((S / 'logs').glob(f'build-{arch}.*.log'))
        entries = []
        for log in logs:
            name = log.name
            text = clean(log.read_text('utf-8', 'replace'))
            m = re.match(rf'build-{arch}\.(round\d+)\.(attempt\d+)\.log$', name)
            exit_code = driver_exits.get((arch, m[1], m[2])) if m else None
            stopped = (log.parent / (name + '.failfast')).exists()
            entry = {
                'log': name,
                'ice': text.count('internal compiler error'),
                'parallel_fallback': 'retrying unfinished work' in text,
                'stopped_at_j1_fallback': stopped,
                'exit': exit_code,
                'verify_passes': len(re.findall(rf'^\[verify\] {arch} passed', text, re.M)),
            }
            if exit_code == 0:
                xz_copy(log, OUT / 'logs' / 'build' / (name + '.xz'))
                entry['stored'] = f'logs/build/{name}.xz'
            else:
                excerpt(log, OUT / 'logs' / 'build-failed' / (name + '.excerpt.txt'))
                entry['stored'] = f'logs/build-failed/{name}.excerpt.txt'
            entries.append(entry)
        archive = S / 'release' / f'systoolchain-0.1.1-linux-x86_64-{triple}.tar.xz'
        targets[arch] = {
            'triple': triple,
            'attempts': entries,
            'archive': archive.name if archive.exists() else None,
            'archive_sha256': sha256(archive) if archive.exists() else None,
            'archive_sha256_file': (archive.with_name(archive.name + '.sha256').read_text().split()[0]
                                    if archive.exists() else None),
        }
        caps = S / 'smoke' / 'final-logs' / f'host-{arch}-capabilities.txt'
        tc = S / 'toolchains' / triple / 'bin'
        qemu = next(tc.glob('qemu-system-*'), None)
        if qemu:
            dev = subprocess.run([str(qemu), '-device', 'help'], capture_output=True, text=True).stdout
            targets[arch]['gl_devices'] = sorted(set(re.findall(r'name "(virtio-(?:gpu|vga)[^"]*)"', dev)))
        if caps.exists():
            targets[arch]['capabilities_log'] = f'smoke/{caps.name}'
        klog = S / 'logs' / f'kernel-{arch}.try1.log'
        klogs = sorted((S / 'logs').glob(f'kernel-{arch}.*.log'))
        targets[arch]['kernel_xmake_test'] = []
        for k in klogs:
            text = clean(k.read_text('utf-8', 'replace'))
            summary = re.findall(r'^\S*\s*(\d+% tests passed, \d+ test\(s\) failed out of \d+.*)$', text, re.M)
            xz_copy(k, OUT / 'logs' / 'kernel' / (k.name + '.xz'))
            targets[arch]['kernel_xmake_test'].append({'log': f'logs/kernel/{k.name}.xz',
                                                       'summary': summary[-1] if summary else None})

    smoke_dir = OUT / 'smoke'
    smoke_dir.mkdir(parents=True, exist_ok=True)
    for f in sorted((S / 'smoke' / 'final-logs').iterdir()):
        shutil.copy(f, smoke_dir / f.name)
    for name in ('smoke_init.c', 'mkinitrd.py', 'initrd-files.json'):
        shutil.copy(S / 'smoke' / name, smoke_dir / name)
    r3 = OUT / 'smoke' / 'round3-x86_64-archive'
    r3.mkdir(exist_ok=True)
    for f in sorted((S / 'smoke' / 'final-logs-round3-archive').iterdir()):
        if not f.name.startswith(('host-aarch64', 'host-rv64')):
            shutil.copy(f, r3 / f.name)
    prelim = OUT / 'smoke' / 'preliminary'
    prelim.mkdir(exist_ok=True)
    for f in list((S / 'smoke' / 'logs').glob('*.log')) + list((S / 'logs').glob('prelim-*.log')) + \
            list((S / 'logs').glob('gfx-probe*.log')):
        xz_copy(f, prelim / (f.name + '.xz'))

    scripts = OUT / 'scripts'
    scripts.mkdir(exist_ok=True)
    for f in sorted((S / 'scripts').iterdir()):
        if f.is_file() and f.suffix in ('.sh', '.py'):
            shutil.copy(f, scripts / f.name)
    for name, src in (('Containerfile.builder', S / 'image' / 'Containerfile'),
                      ('Containerfile.builder-ccache', S / 'image' / 'Containerfile.ccache'),
                      ('Containerfile.runtime-24.04', S / 'image-runtime' / 'Containerfile'),
                      ('Containerfile.minimal-24.04', S / 'image-minimal' / 'Containerfile')):
        shutil.copy(src, scripts / name)

    consumer = OUT / 'consumer'
    consumer.mkdir(exist_ok=True)
    for repo, rel in (('ObfuscationRepo', 'packages/s/systoolchain/xmake.lua'),
                      ('ObfuscationKernel', 'xmake.lua')):
        pinned = subprocess.run(['git', '-C', f'/media/data1/Project/System/ObfuscationProject/{repo}',
                                 'show', f'{"a6179edfba9e5c0835b07306467c11aa5011c8e5" if repo == "ObfuscationRepo" else "92d4885965bf8e3d3b929e1de989c2b3f637752c"}:{rel}'],
                                capture_output=True, text=True, check=True).stdout
        orig = consumer / f'{repo}.orig'
        orig.write_text(pinned)
        diff = subprocess.run(['diff', '-u', '--label', f'a/{rel}', '--label', f'b/{rel}', str(orig),
                               str(S / 'consumer' / repo / rel)], capture_output=True, text=True).stdout
        (consumer / f'{repo}.scratch.diff').write_text(diff)
        orig.unlink()

    receipt = json.loads((S / 'receipt-base.json').read_text())
    receipt['head'] = HEAD
    receipt['targets'] = targets
    (OUT / 'receipt.json').write_text(json.dumps(receipt, indent=1, ensure_ascii=False) + '\n')


main()
