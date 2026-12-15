# Native QEMU probes at kernel 90dc0ab (fix/native-probes, over fix/firmware-handoff-inputs 8f1d187, over main 608d891)

Commands, run from the kernel worktree with a clean tree at 90dc0ab:

    python3 -B scripts/test_native_runtime_frames.py   --toolchain-dir ObfuscationKernel/toolchains --output <dir>/runtime_frames
    python3 -B scripts/test_native_qualified_memory.py --toolchain-dir ObfuscationKernel/toolchains --output <dir>/qualified_memory
    python3 -B scripts/test_native_firmware_handoff.py --toolchain-dir ObfuscationKernel/toolchains --output <dir>/firmware_handoff
    python3 -B scripts/test_native_object_isolation.py --toolchains    ObfuscationKernel/toolchains --output <dir>/object_isolation

QEMU is the host /usr/bin 8.2.2 build. All four runners pass on all ten
profiles (40 of 40 rows). The firmware handoff runner is included as a
regression check, because 90dc0ab changes the include follower it shares.

Each runner directory holds `results.json` (per-profile source, tool and QEMU
hashes plus the parsed facts) and `run.log`. Each profile directory holds
`result.json`, `serial.log` and `build.log`; object isolation also keeps
`configure.log`. Frozen sources, ELF files and images are not copied here.

Coverage on QEMU 8.2:

- runtime_frames and qualified_memory qualify 1024 pages on nine profiles.
  runtime_frames also runs the native user store, retirement and
  reclamation on those nine. mips and mips64 are new: they now read the
  Malta PROM and touch RAM through KSEG0.
- loongarch64 takes the `source_absent` path on both runners, because QEMU
  before 9.0 passes no EFI system table. No pages are qualified or written
  there. The runners do not yet model LoongArch's EFI/FDT path.
- object_isolation uses qualified firmware RAM on seven profiles and
  linker-reserved backing on mips, mips64 and loongarch64, as
  OBJECT_PAGE_ISOLATION.md describes.
- ppc passed on host QEMU 8.2 without `--native-profile`. These probes do
  not run ppc native userland.

What failed on main 608d891 (with 8f1d187's firmware runner fix):

- runtime_frames and object_isolation: `platform_irq.cpp` could not find
  `isa_irq.hpp`. Once headers resolved, links failed on NativeInstructions
  (`cpu_index`, interrupt masking), `clock_frequency` and
  `allocate_table_pages`/`release_table_pages`.
- qualified_memory: `firmware_handoff.hpp` could not find
  `ok/boot/loader_tables.hpp`.
- All three padded the x86 BIOS image to 8 MiB, but `boot16.S` reads
  16 MiB.
- mips/mips64 (runtime_frames, qualified_memory): the probes read the PROM
  through a physical pointer and hung on the first read. runtime_frames had
  no MIPS user program, and mips64 `boot.S` was assembled without
  `-I include`.
