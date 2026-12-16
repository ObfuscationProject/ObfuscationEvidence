# ObfuscationOS feat/shared-musl-loader @ 0292b8c (WT3.1 restack onto module ABI 89)

Merges adc1d12 (OS main c1ae377, drivers-as-modules, ABI 87) and 4ef46f9 (feat/display-input-drivers
3a12ed6, ABI 88); 0292b8c requires SDK module ABI 89. Paired kernel: feat/shared-loader-support @ 1423d77.
The branch head is now bc7ef0a: docs (dab11f4, bc7ef0a) and a tree-neutral merge (15320d0) of OS main
08d39dd, which merged 3a12ed6 after this run.

- guest-matrix/summary.txt, results, serial: ten profiles 6/6 (60/60), shared musl and probes rebuilt
  against the ABI 89 SDKs; x86_64 passed on its rerun (r2b; r2 timed out at boot with an ext4 I/O error
  under host load), mips after a step rerun. All passed qemu-distro --require-native.
- ci-os/summary.txt: the OS CI jobs against kernel 524cb20 SDKs (ABI 89): distro x86_64, arm32, ppc
  PASS (ppc artifact-test passed on its rerun); musl-userland x86_64 and arm32 FAIL on the 300 s guest
  budget ("timeout waiting for the guest", no sh check reached).
- musl-baseline-main: OS main 08d39dd with kernel main 92d4885 on the same host: musl-userland x86_64
  fails the same way at 300 s (0 sh checks).
- ci-os-musl-rerun: musl-userland x86_64 with a 1500 s budget PASS (54 sh checks, BusyBox suite pass);
  arm32 with 1500 s FAIL on three attempts: once all 54 sh checks passed and the BusyBox suite then met
  ext4 "I/O error" (musl-shell-arm32-1500), once 0 checks (attempts/arm32-6), once ext4 "I/O error"
  after 21 checks (attempts/arm32-7); guest timer lateness 12-14 s.
- musl-baseline-main also holds arm32 with 1500 s on OS main 08d39dd / kernel main 92d4885 run side by
  side: both attempts ran no sh check (attempts/arm32-6, arm32-7). The branch changes no storage, fs or
  driver code; GitHub CI is the arbiter for the musl-userland lanes.
- Scripts: osrun.sh, ci_os.sh, musl_only.sh, sdk_contracts.sh and others.

Scope: QEMU guest execution only, debug mode.
