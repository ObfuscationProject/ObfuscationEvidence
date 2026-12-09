Local reproduction of the OS CI musl-userland job (issue #7), 2026-12-09.
Tree: ObfuscationOS chore/musl-ci (x86_64 at the final scripts of 56ac795;
arm32 ran the guest gate with the runner before the sh-acceptance plan lines,
same image inputs). Kernel SDKs: ObfuscationKernel 770b264 debug, built with
the SysToolchain 0.1.0 package (no --systoolchain_dir). QEMU 10.2.0 from that package.
commands.sh is the step sequence (mirrors .github/workflows/ci.yml musl-userland).

x86_64: pass; 53 sh checks, bzip2 the reviewed failure (out of memory at 128 MiB);
        suite 151 cases, 134 pass, the 8 reviewed failures, 9 untested.
arm32:  pass; 54 sh checks; suite 134 pass, 8 reviewed failures, 9 untested.
x86_64-512M-experiment: the same image with -m 512M added to the x86 disk boot
        (not committed): pass with all 54 sh checks; managed_pages=100454.

CI on the branch: https://github.com/ObfuscationProject/ObfuscationOS/actions/runs/48412847425
(da96013): all eight jobs pass; musl-userland x86_64 53 sh checks + bzip2 reviewed,
arm32 54; both suites 134 pass / 8 reviewed / 9 untested. The earlier run
48410609192 (56ac795) failed only because an archive download timed out on the
arm32 runner; da96013 adds fetch retries.

Superseded at 1da0b14: the x86 disk boot now runs with 512 MiB and the reviewed
x86_64 bzip2 entry is removed (receipts/ObfuscationOS@1da0b14/chore/musl-ci/).
