# ObfuscationOS feat/hosted-libstdcxx @ b3aed30 (WT3.1 hosted libstdc++, stacked on feat/shared-musl-loader)

Paired kernel: ObfuscationKernel feat/shared-loader-support @ 141342a, debug SDKs (module ABI 89, UAPI
0.17.0). libstdc++-v3 from the pinned GCC 14.2.0 source (ports/libstdcxx, sha256 a7b39bc6...) built
against the shared musl 1.2.5 builds of the restack round; SysToolchain 0.1.0 compilers (QEMU 10.2.0).
The branch head is now 246ec72 (docs 65f90b7 and merges of feat/shared-musl-loader that change only
docs); b3aed30 is the tree the guest lanes ran.

- guest-matrix/summary.txt: ten profiles, `xmake shared-musl-test` with the C++ check: nine profiles
  7/7 (dynamic, dlopen, pthread, cxx, missing_interpreter, native_after, dynamic_again), i386 6/6 without
  cxx: 69/69. Every lane passed `qemu-distro --fs=ext4 --require-native` first (logs/<arch>-lane.log.xz).
  The cxx check: OK_SHARED_MUSL_CXX exceptions=pass iostream=pass threads=pass futures=pass library=pass.
- guest-matrix/results, serial, manifests: per-profile receipt, serial log and probe build manifest.
- guest-matrix/reruns.txt: steps rerun once (guest boot timeouts on the loaded host, Python segfaults).
- libstdcxx/<arch>-manifest.json and logs: the libstdc++ build per profile (host triple, configure flags,
  library_dir, unwinder, input and output hashes); build-summary.txt: 9 ok, i386 FAIL.
- libstdcxx/i386-blocker: the i386 failure. The i386-elf compiler types size_t as long unsigned int and
  ptrdiff_t as long int; musl i386 uses unsigned int and int; libsupc++/tinfo.h: "reference to
  'ptrdiff_t' is ambiguous".
- interim: the guest failures that drove the kernel fixes (rv64 TLS offset EINVAL, ppc cxx ENOSYS from
  the struct-return attribute, mips native_after "I/O error" from the root while the host was loaded,
  guest timer lateness 10.9 s) and the round-3 summaries on earlier kernels. mips64 first failed to stage:
  the 32 MiB ext4 root had no room for cxx-probe (rootfs.ext4 now 64 MiB with --shared_musl_build).

Scope: QEMU guest execution, debug mode; libstdc++ static (no libstdc++.so); C++ programs are dynamic
ET_EXECs over musl libc.so. No physical hardware.
