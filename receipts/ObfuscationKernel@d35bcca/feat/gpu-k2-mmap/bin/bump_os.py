import re, sys
from pathlib import Path
root = Path(sys.argv[1])
files = ["tools/kernel_sdk.py", "tools/object_pressure_evidence.py", "tests/tools/test_kernel_sdk.py",
         "tests/tools/test_native_console_control_sdk.py", "tests/tools/test_native_group_signal_sdk.py",
         "tests/tools/test_native_metadata_sdk.py", "tests/tools/test_native_persistent_sync_sdk.py",
         "tests/tools/test_native_sessions_sdk.py", "tests/tools/test_native_tty_sdk.py",
         "tests/tools/test_object_pressure.py", "tests/tools/test_uapi_fields.py"]
for name in files:
    p = root / name; s = p.read_text(); o = s
    s = re.sub(r"module_abi = 96(['\"])", r"module_abi = 97\1", s)
    s = s.replace("93, 94, 96)", "93, 94, 95, 97)")
    s = s.replace("(*range(1, 95), 96)", "(*range(1, 96), 97)")
    s = s.replace("('abi_version', 94), ('abi_version', 96), ('abi_version', True), ('abi_version', 95.0)",
                  "('abi_version', 94), ('abi_version', 95), ('abi_version', 97), ('abi_version', True), ('abi_version', 96.0)")
    s = s.replace("module_abi = 95", "module_abi = 96")
    s = s.replace("kernel_module_abi_version = 95", "kernel_module_abi_version = 96")
    s = re.sub(r"(#define \w+_module_abi) 95\\n", r"\1 96\\n", s)
    s = s.replace("ABI95", "ABI96").replace("SDK95", "SDK96")
    s = s.replace("'= 95;'", "'= 96;'")
    s = s.replace('"abi_version": 95', '"abi_version": 96').replace("'abi_version': 95", "'abi_version': 96")
    s = s.replace("['abi_version'], 95)", "['abi_version'], 96)").replace('["abi_version"], 95)', '["abi_version"], 96)')
    s = s.replace('("abi_version", 95)', '("abi_version", 96)')
    s = s.replace("['abi_version'] != 95 ", "['abi_version'] != 96 ")
    s = s.replace("abi_version'], 95)", "abi_version'], 96)")
    s = s.replace('abi=95,', 'abi=96,').replace('("virtio-rng", 95)', '("virtio-rng", 96)')
    s = s.replace('(self.admit()[\'abi_version\'], 95)', '(self.admit()[\'abi_version\'], 96)')
    s = re.sub(r'(_module_abi", "u32", )"95"', r'\1"96"', s)
    s = re.sub(r'(_module_abi", )"95"', r'\1"96"', s)
    s = s.replace('!= ["95"]', '!= ["96"]')
    if s != o:
        p.write_text(s); print('changed', name)
