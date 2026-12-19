#!/usr/bin/env python3
"""Mechanical module ABI restack 94 -> 95 over the files the previous restack touched."""
import re, subprocess, sys, pathlib
root = pathlib.Path(sys.argv[1])
commit = sys.argv[2] if len(sys.argv) > 2 else "837806e"
files = subprocess.run(["git", "-C", str(root), "show", "--name-only", "--format=", commit], capture_output=True, text=True, check=True).stdout.split()
files = [f for f in files if not f.startswith("docs/")]
ctx_next = [  # the "next" ABI (95) becomes 96
    (r"(\babi=)95\b", r"\g<1>96"),
    (r"(module_abi(?:_version)? = )95\b", r"\g<1>96"), (r"\bABI95\b", "ABI96"), (r"\bSDK95\b", "SDK96"),
    (r"(abi_version[\"']?\s*[:=]\s*)95\b", r"\g<1>96"),
]
ctx_cur = [
    (r"(module_abi(?:_version)? = )94\b", r"\g<1>95"), (r"\bABI94\b", "ABI95"), (r"\bSDK94\b", "SDK95"),
    (r"(abi_version[\"']?\s*[:=]\s*)94\b", r"\g<1>95"), (r"([\"'])94([\"'])", r"\g<1>95\g<2>"),
    (r"(==\s*)94\b", r"\g<1>95"), (r"(!=\s*)94\b", r"\g<1>95"), (r"(expected\s+)94\b", r"\g<1>95"),
    (r"(\bfound\s+)94\b", r"\g<1>95"),
    (r"(\babi=)94\b", r"\g<1>95"), (r"(\"virtio-rng\", )94\)", r"\g<1>95)"),
    (r"(\[[\"']abi_version[\"']\], )94\)", r"\g<1>95)"),
]
def tuples(text):
    # (..., 93, 95) -> (..., 93, 94, 96) in version tuples
    return re.sub(r"\b93, 95\)", "93, 94, 96)", text)
for name in files:
    path = root / name
    if not path.exists():
        continue
    text = path.read_text()
    original = text
    text = tuples(text)
    for pattern, repl in ctx_next:
        text = re.sub(pattern, repl, text)
    for pattern, repl in ctx_cur:
        text = re.sub(pattern, repl, text)
    # Insert a refusal of the old current ABI after each refusal of 93 whose source is 95.
    out = []
    for line in text.split("\n"):
        out.append(line)
        if re.search(r"= 95[\"'],\s*[\"'][^\"']*= 93[\"']\)", line):
            out.append(re.sub(r"(= )93([\"']\))", r"\g<1>94\g<2>", line))
    text = "\n".join(out)
    if text != original:
        path.write_text(text)
        print("restacked", name)
