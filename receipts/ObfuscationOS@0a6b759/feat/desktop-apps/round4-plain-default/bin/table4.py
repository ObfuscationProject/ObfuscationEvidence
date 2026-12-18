#!/usr/bin/env python3
"""Round 4 qualification table from gate result.json files (RUN directory)."""
import json, sys
from pathlib import Path
run = Path(sys.argv[1])
order = ["i386", "x86_64", "aarch64", "arm32", "rv64", "rv32", "loongarch64", "mips", "mips64", "ppc"]
print("| Profile | Gate | Terminal titles: fresh > after Settings > after cut > after Settings | Settings titles: boot 1, boot 2 | Settings frames (boot 1 / boot 2) | Terminal / editor frames | Compositor digests matched/logged | Replayed at boot 2 | Disk after the cut |")
print("| --- | --- | --- | --- | --- | --- | --- | --- | --- |")
for arch in order:
    tries = sorted(run.glob(f"{arch}-*/result.json"))
    if not tries:
        print(f"| {arch} | not run | | | | | | | |"); continue
    d = json.loads(tries[-1].read_text())
    note = ("passed" + (" (first try)" if len(tries) == 1 else f" (try {len(tries)})")) if d["status"] == "passed" else "FAILED: " + d.get("error", "")[:90]
    if d["status"] != "passed":
        print(f"| {arch} | {note} | | | | | | | |"); continue
    b1, b2, h = d["boot1"], d["boot2"], d["host"]
    cps = [b1["terminal"]["checkpoints"]["cjk"], b1["write"]["saved"], b1["reopen"]["cjk"], b2["reopen"]["reopened"],
           b1["files"]["operations"], b1["logs"]["kernel"], b1["settings"]["toggle"], b2["settings"]["toggle"]]
    matched = sum(c["compositor"]["matched"] for c in cps); logged = sum(c["compositor"]["logged"] for c in cps)
    terms = [b1["terminal"]["title"], b1["names"]["title"]] + [n["title"] for n in b2["names"]]
    print(f"| {arch} | {note} | {' > '.join(terms)} | {' > '.join(b1['settings']['titles'])}, {' > '.join(b2['settings']['titles'])} | "
          f"{b1['settings']['toggle']['frames']} / {b2['settings']['toggle']['frames']} | "
          f"{b1['terminal']['checkpoints']['cjk']['frames']} / {b1['write']['frames']}+{b1['reopen']['frames']}+{b2['reopen']['frames']} | "
          f"{matched}/{logged} | {b2['storage']['replayed']} | "
          f"e2fsck {h['e2fsck_exit']}/{h['e2fsck_final_exit']}, names=fun {'yes' if h['settings_on_disk'] else 'no'} |")
