#!/usr/bin/env python3
"""Qualification table from gate result.json files (RUN directory)."""
import json, sys
from pathlib import Path
run = Path(sys.argv[1])
order = ["i386", "x86_64", "aarch64", "arm32", "rv64", "rv32", "loongarch64", "mips", "mips64", "ppc"]
print("| Profile | Gate | Terminal frames (replayed) | CJK wide cols / ink widths px | Editor frames write+reopen+boot2 | Compositor digests matched/logged | Journal replayed at boot 2 | e2fsck after cut / final |")
print("| --- | --- | --- | --- | --- | --- | --- | --- |")
for arch in order:
    tries = sorted(run.glob(f"{arch}-*/result.json"))
    if not tries:
        print(f"| {arch} | not run | | | | | | |"); continue
    d = json.loads(tries[-1].read_text())
    note = "passed" + (" (first try)" if len(tries) == 1 else f" (try {len(tries)})") if d["status"] == "passed" else "FAILED: " + d.get("error", "")[:80]
    if d["status"] != "passed":
        print(f"| {arch} | {note} | | | | | | |"); continue
    b1 = d["boot1"]; t = b1["terminal"]
    cps = [t["checkpoints"]["cjk"], b1["write"]["saved"], b1["reopen"]["cjk"], d["boot2"]["reopen"]["reopened"]]
    matched = sum(c["compositor"]["matched"] for c in cps); logged = sum(c["compositor"]["logged"] for c in cps)
    print(f"| {arch} | {note} | {t['checkpoints']['cjk']['frames']} | {','.join(map(str,t['cjk_row']['wide']))} / {','.join(map(str,t['ink_widths']))} | "
          f"{b1['write']['frames']}+{b1['reopen']['frames']}+{d['boot2']['reopen']['frames']} | {matched}/{logged} | {d['boot2']['storage']['replayed']} | "
          f"{d['host']['e2fsck_exit']} / {d['host']['e2fsck_final_exit']} |")
