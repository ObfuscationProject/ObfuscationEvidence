# ObfuscationOS feat/shared-musl-loader @ 83afbec (WT3.1, first increment)

Paired kernel: ObfuscationKernel feat/shared-loader-support @ 52fa35d (debug SDKs, module ABI 86 on the
branch; takes 89 at merge). SysToolchain 0.1.0 packages (QEMU 10.2.0); rv64, rv32, loongarch64, mips,
mips64 and ppc shared builds use ObfuscationKernel/toolchains/<triple> with the matrix-v7 helper artifacts
in ObfuscationEvidence/archive/prototypes (see manifests/*-shared-musl.json).

- guest-matrix/summary.txt: ten profiles, `xmake shared-musl-test`, 6/6 checks each (60/60): dynamic,
  dlopen, pthread (cancellation), missing_interpreter, native_after, dynamic_again. Every lane also passed
  `qemu-distro --fs=ext4 --require-native` with the shared loader staged (logs/<arch>-lane.log.xz).
- guest-matrix/results/<arch>.json, serial/<arch>.serial.log.xz: per-profile receipt and serial log.
- guest-matrix/manifests: shared musl build and guest-program build manifests (hashes of every input/output).
- guest-matrix/reruns.txt: steps rerun once after host crashes (Python segfaults); none was a product failure.
- hosted/unittest-x86_64-summary.txt: tests/tools discovery, 1441 run, 35 skipped, one load-sensitive
  failure (test_fat_media_runner) that passes alone.
- Scripts used: osrun.sh, osfinal.sh, final_shared.sh.

Scope: QEMU guest execution only; no physical hardware, no release mode, no hosted libstdc++ (blocked).
