# test_native_firmware_handoff.py at kernel 8f1d187 (fix/firmware-handoff-inputs, over main 608d891)

Command:

    python3 -B scripts/test_native_firmware_handoff.py --output <dir> \
        --toolchain-dir ObfuscationKernel/toolchains

QEMU is the host /usr/bin 8.2 build. All ten profiles pass. `results.json` records each profile's source, tool and QEMU hashes and the parsed facts. Each profile directory holds its `result.json`, `serial.log` and `build.log`.

On main 608d891 the same command failed:

- every profile failed to build, because the fixed header list missed `ok/arch/arch.hpp`, which `smp.hpp` includes;
- once headers were resolved, i386 and x86_64 printed nothing, because the image was padded to 8 MiB while `boot16.S` reads 16 MiB since 376a6b7.
