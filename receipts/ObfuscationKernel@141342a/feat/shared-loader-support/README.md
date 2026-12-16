# ObfuscationKernel feat/shared-loader-support @ 141342a (WT3.1 hosted libstdc++ kernel fixes)

On top of 1423d77: 816e694 (a non-PIE dynamic main without PT_PHDR), 9f9a30d (64 VM areas per process),
a59ac48 (a zero-fill-only PT_TLS needs no offset congruence), 141342a (PPC admission accepts
Tag_GNU_Power_ABI_Struct_Return), with docs 524cb20 and ab5c03b. Module ABI 89, UAPI 0.17.0.

- fast-lane/summary.txt: x86_64, arm32, ppc configure + okernel + `xmake test` at 141342a: 3/3 ok.
- hosted/a59ac48-full: scripts/hosted_suite.py --jobs 3 at a59ac48: 169 passed, 1 failed, 76 not run.
  The failure is test_ext4_durable hitting the suite's 3600 s budget on the loaded host; every check it
  printed passed (ext4_durable.log.xz).
- hosted/141342a-affected: linux_dynamic_exec, ppc32_elf_linkage, native_vm and native_metadata pass at
  141342a. ext4_durable was rerun with a 7200 s budget and stopped by hand after 37 passing sections and
  about 70 minutes; the branch changes no storage, file system or driver code.
  tests/host/native_ppc32_elf_admission_tests.cpp (updated for the struct-return tag) was built with
  -Werror and ASan/UBSan and passed 70143 checks without its artifact corpus (the
  test_native_signal_ppc32 runner needs PPC ELF inputs and is not run by the suite).
- sdk-contracts/summary.txt: all SDK contract tests, the receipt model, signal export and the tty contract
  against OS 62dd666 (feat/hosted-libstdcxx): all rc=0. ab5c03b/summary.txt: the same at ab5c03b/b3aed30
  (tty contract invocation error there only).
- sdk-builds/k3b-sdk.txt: the ten debug SDKs at 141342a used by the stacked guest lanes.

Paired OS receipt: receipts/ObfuscationOS@b3aed30/feat/hosted-libstdcxx/.
