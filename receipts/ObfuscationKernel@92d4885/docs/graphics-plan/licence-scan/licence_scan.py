#!/usr/bin/env python3
"""File-by-file licence scan of the Linux DRM sources a LinuxKPI-style port
would import, for the ObfuscationKernel/ObfuscationOS graphics plan.

  licence_scan.py LINUX_TREE OUTPUT_DIR

For each import unit (a Kbuild composite object under a fixed configuration)
it evaluates the unit's Makefile, resolves every object to its .c file,
follows quoted includes and <drm/...>, <uapi/drm/...> includes transitively,
reads each file's SPDX line (or, without one, classifies the licence text in
the first 60 lines) and sorts every file into:

  import       MIT, X11/HPND-style permissive text, or a dual licence with MIT/BSD
  or-later     GPL-2.0-or-later (compatible with GPL-3.0, but not imported by default)
  clean-room   GPL-2.0(-only), GPL-2.0 AND MIT, or no licence found
  linux-api    <linux/...>, <asm/...> and other kernel API headers: never imported,
               provided by the compatibility layer

Output: scan.json (every file with its SPDX value and class), summary.md.
This is a licence-classification aid, not legal advice.
"""
import json
import re
import sys
from collections import defaultdict
from pathlib import Path

ROOT = Path(sys.argv[1]).resolve()
OUT = Path(sys.argv[2]).resolve()

# One configuration for every unit: x86_64 product build, no debug, no tests.
CONFIG_Y = {
    'CONFIG_DRM_XE_DISPLAY', 'CONFIG_ACPI', 'CONFIG_PCI', 'CONFIG_DRM_CLIENT',
    'CONFIG_DRM_DISPLAY_DP_HELPER', 'CONFIG_DRM_DISPLAY_DSC_HELPER',
    'CONFIG_DRM_DISPLAY_HDCP_HELPER', 'CONFIG_DRM_DISPLAY_HDMI_HELPER',
    'CONFIG_SYNC_FILE', 'CONFIG_DRM_PANEL_ORIENTATION_QUIRKS', 'CONFIG_X86',
}
# Everything else (DEBUG_FS, PCI_IOV, HWMON, PERF_EVENTS, CONFIGFS_FS, I2C, GPUSVM,
# FBDEV_EMULATION, DP_TUNNEL, KUNIT, COMPAT, OF, PANIC, AGP, ...) is off.

UNITS = [
    # (stage, unit name, Makefile dir, composite variable, object path prefix map)
    ('virtio', 'virtio-gpu', 'drivers/gpu/drm/virtio', 'virtio-gpu', {}),
    ('core', 'drm', 'drivers/gpu/drm', 'drm', {}),
    ('core', 'drm_kms_helper', 'drivers/gpu/drm', 'drm_kms_helper', {}),
    ('virtio', 'drm_shmem_helper', 'drivers/gpu/drm', 'drm_shmem_helper', {}),
    ('xe', 'drm_exec', 'drivers/gpu/drm', None, ['drm_exec.o']),
    ('xe', 'drm_gpuvm', 'drivers/gpu/drm', None, ['drm_gpuvm.o']),
    ('xe', 'drm_buddy', 'drivers/gpu/drm', None, ['drm_buddy.o']),
    ('xe', 'drm_suballoc_helper', 'drivers/gpu/drm', 'drm_suballoc_helper', {}),
    ('xe', 'drm_ttm_helper', 'drivers/gpu/drm', 'drm_ttm_helper', {}),
    ('xe', 'ttm', 'drivers/gpu/drm/ttm', 'ttm', {}),
    ('xe', 'gpu-sched', 'drivers/gpu/drm/scheduler', 'gpu-sched', {}),
    ('xe-display', 'drm_display_helper', 'drivers/gpu/drm/display', 'drm_display_helper', {}),
    ('core', 'dma-buf', 'drivers/dma-buf', 'obj', {}),
    ('xe', 'xe', 'drivers/gpu/drm/xe', 'xe', {
        'i915-display/': 'drivers/gpu/drm/i915/display/',
        'i915-soc/': 'drivers/gpu/drm/i915/soc/',
    }),
    ('i915-alt', 'i915', 'drivers/gpu/drm/i915', 'i915', {}),
]

XE_DISPLAY_PREFIXES = ('display/', 'i915-display/', 'i915-soc/')
INCLUDE_DIRS = {
    'i915': ['drivers/gpu/drm/i915', 'drivers/gpu/drm/i915/display'],
    'xe': ['drivers/gpu/drm/xe', 'drivers/gpu/drm/xe/display/ext',
           'drivers/gpu/drm/xe/compat-i915-headers', 'drivers/gpu/drm/i915/display'],
}
GENERATED = {'generated/xe_wa_oob.h', 'generated/xe_device_wa_oob.h'}


def kbuild_objects(makefile: Path, var: str):
    """Minimal Kbuild evaluation: +=/:= lists, $(CONFIG_X) suffixes, ifeq/ifneq/ifdef."""
    text = makefile.read_text().replace('\\\n', ' ')
    objects, stack = [], []
    for raw in text.splitlines():
        line = raw.split('#', 1)[0].strip()
        if not line:
            continue
        m = re.match(r'(ifeq|ifneq)\s*\(\$\((CONFIG_\w+)\),\s*(\w*)\)', line)
        if m:
            value = 'y' if m.group(2) in CONFIG_Y else ''
            cond = (value == m.group(3)) if m.group(1) == 'ifeq' else (value != m.group(3))
            stack.append(cond)
            continue
        m = re.match(r'(ifdef|ifndef)\s+(CONFIG_\w+)', line)
        if m:
            cond = m.group(2) in CONFIG_Y
            stack.append(cond if m.group(1) == 'ifdef' else not cond)
            continue
        if re.match(r'(ifeq|ifneq|ifdef|ifndef)\b', line):
            stack.append(False)   # conditions on non-CONFIG variables (warning flags)
            continue
        if line == 'else':
            stack[-1] = not stack[-1]
            continue
        if line == 'endif':
            stack.pop()
            continue
        if not all(stack):
            continue
        m = re.match(r'([\w.-]+)-(y|\$\((CONFIG_\w+)\))\s*(\+=|:=)\s*(.*)', line)
        if not m or m.group(1) != var or (m.group(3) is None and m.group(2) != 'y'):
            continue
        if m.group(3) and m.group(3) not in CONFIG_Y:
            continue
        for token in m.group(5).split():
            ref = re.fullmatch(r'\$\(([\w.-]+)-y\)', token)
            if ref:
                objects += kbuild_objects(makefile, ref.group(1))
            elif token.endswith('.o'):
                objects.append(token)
    return objects


SPDX = re.compile(r'SPDX-License-Identifier:\s*(.+?)\s*(\*/|$)')


def licence(path: Path):
    try:
        head = path.read_text(errors='replace').splitlines()[:60]
    except FileNotFoundError:
        return 'MISSING'
    for line in head[:5]:
        m = SPDX.search(line)
        if m:
            return m.group(1).strip()
    body = ' '.join(head)
    if 'Permission is hereby granted, free of charge' in body:
        return 'MIT (text, no SPDX)'
    if 'Permission to use, copy, modify, distribute, and sell' in body:
        return 'HPND-style (text, no SPDX)'
    if 'GNU General Public License' in body:
        return 'GPL (text, no SPDX)'
    return 'NONE'


def classify(spdx: str):
    if spdx in ('MIT (text, no SPDX)', 'HPND-style (text, no SPDX)'):
        return 'import'
    s = spdx.replace('(', '').replace(')', '').strip()
    if s in ('MISSING', 'NONE') or s.startswith('GPL text'):
        return 'clean-room'
    alternatives = [a.strip() for a in re.split(r'\s+OR\s+', s, flags=re.I)]
    if len(alternatives) > 1 and any(a == 'MIT' or a.startswith('BSD') for a in alternatives):
        return 'import'
    if s == 'MIT' or s.startswith('BSD'):
        return 'import'
    if s in ('GPL-2.0+', 'GPL-2.0-or-later'):
        return 'or-later'
    return 'clean-room'


INCLUDE = re.compile(r'^\s*#\s*include\s*([<"])([^>"]+)[>"]', re.M)


def resolve_quoted(name, here: Path, unit):
    candidates = [here / name] + [ROOT / d / name for d in INCLUDE_DIRS.get(unit, [])]
    for c in candidates:
        if c.exists():
            return c
    return None


def scan():
    files = {}          # relpath -> record
    linux_api = defaultdict(set)   # header -> units
    unresolved = defaultdict(set)
    per_unit = {}
    for stage, unit, directory, var, prefixes in UNITS:
        if var is None:
            objects = prefixes
            prefixes = {}
        else:
            objects = kbuild_objects(ROOT / directory / 'Makefile', var)
        sources = []
        for obj in objects:
            path = None
            for prefix, target in prefixes.items():
                if obj.startswith(prefix):
                    path = ROOT / target / (obj[len(prefix):][:-2] + '.c')
            if path is None:
                path = ROOT / directory / (obj[:-2] + '.c')
            obj_stage = stage
            if unit == 'xe' and obj.startswith(XE_DISPLAY_PREFIXES):
                obj_stage = 'xe-display'
            sources.append((path, obj_stage))
        seen, queue = set(), list(sources)
        while queue:
            path, st = queue.pop()
            if (path, st) in seen:
                continue
            seen.add((path, st))
            rel = str(path.relative_to(ROOT))
            spdx = licence(path)
            rec = files.setdefault(rel, {'spdx': spdx, 'class': classify(spdx), 'units': [], 'stages': [],
                                         'lines': len(path.read_text(errors='replace').splitlines())
                                         if path.exists() else 0})
            if unit not in rec['units']:
                rec['units'].append(unit)
            if st not in rec['stages']:
                rec['stages'].append(st)
            if not path.exists():
                continue
            for kind, name in INCLUDE.findall(path.read_text(errors='replace')):
                if kind == '"':
                    if name in GENERATED or name.startswith(('tests/', 'selftests/')) or 'selftest' in Path(name).name:
                        continue
                    target = resolve_quoted(name, path.parent, unit)
                    if target is None:
                        unresolved[name].add(rel)
                    else:
                        queue.append((target.resolve(), st))
                elif name.startswith(('drm/', 'uapi/drm/')):
                    for base in ('include/' + name, 'include/uapi/' + name):
                        if (ROOT / base).exists():
                            queue.append(((ROOT / base).resolve(), st))
                            break
                    else:
                        unresolved[name].add(rel)
                else:
                    linux_api[name].add(st)
        per_unit[unit] = sorted({str(p.relative_to(ROOT)) for p, _ in seen})
    return files, linux_api, unresolved, per_unit


def main():
    files, linux_api, unresolved, per_unit = scan()
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / 'scan.json').write_text(json.dumps({
        'tree': str(ROOT.name), 'config_y': sorted(CONFIG_Y),
        'files': dict(sorted(files.items())),
        'linux_api_headers': {k: sorted(v) for k, v in sorted(linux_api.items())},
        'unresolved_quoted_includes': {k: sorted(v) for k, v in sorted(unresolved.items())},
        'units': per_unit}, indent=1) + '\n')
    stages = ['virtio', 'core', 'xe', 'xe-display', 'i915-alt']
    lines = [f'# Licence scan of {ROOT.name}', '',
             'Generated by licence_scan.py; not legal advice.', '',
             '| Stage | Class | Files | Lines |', '| --- | --- | --- | --- |']
    for st in stages:
        for cls in ('import', 'or-later', 'clean-room'):
            sel = [r for r in files.values() if st == min(r['stages'], key=stages.index) and r['class'] == cls]
            if sel:
                lines.append(f'| {st} | {cls} | {len(sel)} | {sum(r["lines"] for r in sel)} |')
    lines += ['', '## Files not imported (or-later and clean-room)', '',
              '| File | SPDX | First stage | Lines |', '| --- | --- | --- | --- |']
    for rel, r in sorted(files.items()):
        if r['class'] != 'import':
            lines.append(f'| `{rel}` | {r["spdx"]} | {min(r["stages"], key=stages.index)} | {r["lines"]} |')
    by_spdx = defaultdict(int)
    for r in files.values():
        by_spdx[r['spdx']] += 1
    lines += ['', '## SPDX values', ''] + [f'- {k}: {v}' for k, v in sorted(by_spdx.items(), key=lambda x: -x[1])]
    for st in stages:
        cum = {h for h, v in linux_api.items() if any(stages.index(x) <= stages.index(st) for x in v)}
        lines.append(f'- Linux API headers needed up to stage {st}: {len(cum)}')
    lines += ['', f'## Linux API headers the imported files include: {len(linux_api)}', '',
              ', '.join(f'`{h}`' for h in sorted(linux_api))]
    if unresolved:
        lines += ['', '## Unresolved quoted includes', ''] + [f'- `{k}` from {", ".join(sorted(v))}'
                                                               for k, v in sorted(unresolved.items())]
    (OUT / 'summary.md').write_text('\n'.join(lines) + '\n')
    print('\n'.join(lines[:30]))


if __name__ == '__main__':
    main()
