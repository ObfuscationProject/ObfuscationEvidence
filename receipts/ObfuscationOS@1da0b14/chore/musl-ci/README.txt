ObfuscationOS chore/musl-ci at 1da0b14 (x86 BIOS disk boot with -m 512M, no
reviewed sh-acceptance failures), 2026-12-09. Kernel SDKs: ObfuscationKernel
770b264 debug, built with the SysToolchain 0.1.0 package; QEMU 10.2.0 from it.

x86_64/            musl lane (commands.sh): musl and BusyBox built-not-executed,
                   qemu-distro --fs=ext4 --require-native pass, musl-shell-test
                   pass: 54/54 sh checks, suite 151 cases, 134 pass, the 8
                   reviewed failures, 9 untested; managed_pages=100453.
boots/             okcrt images, qemu-distro --require-native: i386 simplefs and
                   ext4 pass (managed_pages=101707), x86_64 simplefs and ext4
                   pass; x86_64 tty-sessions-test 2 runs x 20 cases pass;
                   x86_64 test_persistent_ext4.py pass (fsck clean).
tests/tools discovery with the x86_64 SDK: 1409 run, OK (35 skipped). One earlier
attempt ended with a Python segfault (exit 139) mid-run on the loaded host; the
rerun passed and the segfault did not recur.

CI: https://github.com/ObfuscationProject/ObfuscationOS/actions/runs/48426844860
all eight jobs pass; musl-userland x86_64 and arm32 both 54/54 sh checks and
suite 134 pass / 8 reviewed / 9 untested.
