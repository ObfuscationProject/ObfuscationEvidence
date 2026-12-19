"""Replay a previous ABI restack commit one generation higher."""
import re, subprocess, sys
repo, commit = sys.argv[1], sys.argv[2]
delta = int(sys.argv[3]) if len(sys.argv) > 3 else 1
diff = subprocess.run(["git", "-C", repo, "show", "--format=", "-U0", commit, "--", "include", "src", "tools", "tests", "scripts"],
                      capture_output=True, text=True, check=True).stdout
num = re.compile(r"\d+")
files = {}
cur = None
olds, news = [], []
pairs = {}
manual = []
def flush():
    global olds, news
    if cur is None:
        olds, news = [], []
        return
    if len(olds) == len(news):
        pairs.setdefault(cur, []).extend(zip(olds, news))
    else:
        manual.append((cur, olds, news))
    olds, news = [], []
for line in diff.splitlines():
    if line.startswith("+++ "):
        flush(); cur = line[6:]; continue
    if line.startswith("--- ") or line.startswith("diff ") or line.startswith("index "):
        flush(); continue
    if line.startswith("@@"):
        flush(); continue
    if line.startswith("-"):
        olds.append(line[1:])
    elif line.startswith("+"):
        news.append(line[1:])
flush()
for path, plist in pairs.items():
    full = f"{repo}/{path}"
    text = open(full).read().split("\n")
    for old, new in plist:
        so, sn = num.split(old), num.split(new)
        no, nn = num.findall(old), num.findall(new)
        if so != sn or len(no) != len(nn):
            manual.append((path, [old], [new])); continue
        out = []
        ok = True
        for a, b in zip(no, nn):
            if a == b:
                out.append(b)
            elif int(b) == int(a) + delta:
                out.append(str(int(b) + 1))
            else:
                ok = False
        if not ok:
            manual.append((path, [old], [new])); continue
        desired = sn[0] + "".join(o + s for o, s in zip(out, sn[1:]))
        idx = [i for i, l in enumerate(text) if l == new]
        if not idx:
            manual.append((path, ["<missing>"], [new])); continue
        for i in idx:
            text[i] = desired
    open(full, "w").write("\n".join(text))
for path, o, n in manual:
    print("MANUAL", path)
    for l in o: print("  -", l)
    for l in n: print("  +", l)
