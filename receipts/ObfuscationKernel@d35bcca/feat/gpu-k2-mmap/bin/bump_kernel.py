import re, sys
from pathlib import Path
root = Path(sys.argv[1]); files = [l.strip() for l in open(sys.argv[2]) if l.strip() and not l.strip().endswith('.md')]
for name in files:
    p = root / name; s = p.read_text(); o = s
    # 1. shift the refused future value 96 -> 97
    s = re.sub(r"module_abi = 96(['\"])", r"module_abi = 97\1", s)
    s = s.replace("93, 94, 96)", "93, 94, 95, 97)")
    s = s.replace("(*range(1, 95), 96)", "(*range(1, 96), 97)")
    # 2. current 95 -> 96
    s = s.replace("module_abi = 95", "module_abi = 96")
    s = s.replace("kernel_module_abi_version = 95", "kernel_module_abi_version = 96")
    s = re.sub(r"(_module_abi(?:_version)?) == 95\b", r"\1 == 96", s)
    s = re.sub(r"(#define \w+_module_abi) 95\\n", r"\1 96\\n", s)
    s = s.replace("ABI95", "ABI96").replace("SDK95", "SDK96").replace("module ABI 95", "module ABI 96")
    s = s.replace("'version = 95'", "'version = 96'").replace("'= 95;'", "'= 96;'")
    s = s.replace('"abi_version": 95', '"abi_version": 96').replace("['abi_version'], 95)", "['abi_version'], 96)")
    s = re.sub(r'(_module_abi", "u32", )"95"', r'\1"96"', s)
    s = re.sub(r'(_module_abi", )"95"', r'\1"96"', s)
    s = s.replace('!= ["95"]', '!= ["96"]')
    # 3. insert the predecessor 95 into explicit replace() series ending ... 94, 97
    lines = s.split('\n'); out = []
    for i, line in enumerate(lines):
        out.append(line)
        if re.search(r"module_abi = 94(['\"])", line) and i + 1 < len(lines) and \
                lines[i + 1] == re.sub(r"module_abi = 94(['\"])", r"module_abi = 97\1", line).replace(line[len(line)-len(line.lstrip()):], lines[i+1].lstrip()) and 'module_abi = 97' in lines[i + 1]:
            out.append(re.sub(r"module_abi = 94(['\"])", r"module_abi = 95\1", line))
    s = '\n'.join(out)
    if s != o:
        p.write_text(s); print('changed', name)
