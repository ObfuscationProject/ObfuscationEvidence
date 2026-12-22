"""Markdown tables of the qualification page from the gates' own results."""
import json, re, sys
from pathlib import Path
G = Path('/media/data1/tab-work/desktop-session/integration/gate')
ARCH = 'i386 x86_64 aarch64 arm32 rv64 rv32 loongarch64 mips mips64 ppc'.split()
tag = sys.argv[1]
rows = ['| Profile | Result | Frames shown (compared) | Seconds: first boot, second boot |', '| --- | --- | --- | --- |']
def last(directory, arch):
    runs = sorted(directory.glob(f'{arch}-[0-9]'))
    return runs[-1] if runs else None
for arch in ARCH:
    run = last(G / tag, arch)
    r = json.loads((run / 'result.json').read_text()) if run and (run / 'result.json').exists() else {'status': 'none'}
    if r['status'] != 'passed':
        rows.append(f'| {arch} | {r["status"]} | | |'); continue
    a, b = r['boot1_replay'], r['boot2_replay']; s = {k: v['seconds'] for k, v in r['steps'].items()}
    second = s.pop('second-boot')
    rows.append(f'| {arch} | pass | {a["frames"] + b["frames"]} ({a["checked"] + b["checked"]}) | {sum(s.values()):.0f}, {second:.0f} |')
print('\n'.join(rows)); print()
names = [('comp', 'compositor'), ('csess', 'compositor_session'), ('serv', 'desktop_services'), ('shell', 'desktop_shell'), ('apps', 'desktop_apps'),
         ('clip', 'desktop_clipboard'), ('im', 'input_method'), ('imlock', 'input_method_lock'), ('tablet', 'tablet_input'), ('seat', 'seat_broker'), ('devs', 'session_devices')]
print('| Gate (`scripts/test_*.py`) | x86_64 | ppc |\n| --- | --- | --- |')
for tagname, name in names:
    cells = []
    for arch in ('x86_64', 'ppc'):
        f = G / f'{sys.argv[2]}-{tagname}' / 'summary.txt'
        lines = [l for l in f.read_text().splitlines() if l.startswith(arch + ' ')] if f.exists() else []
        cells.append(('pass' if ' rc=0 ' in lines[-1] else 'FAIL') + ', ' + re.search(r'seconds=(\d+)', lines[-1])[1] + ' s' if lines else 'none')
    print(f'| `{name}` | {cells[0]} | {cells[1]} |')
