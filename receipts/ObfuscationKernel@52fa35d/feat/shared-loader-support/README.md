# ObfuscationKernel feat/shared-loader-support @ 52fa35d

Code identical to the branch head (5bf9929 adds documentation only).

- build-test/kernel-summary.txt: ten profiles configure, okernel, kernel-sdk export (module ABI 86 on the
  branch); fast lane xmake test x86_64, arm32, ppc 2/2 each. logs/kernel-<arch>.log.xz.
- hosted/suite: scope=model runners from HEAD: linux_dynamic_exec (ten profiles), native_vm (ten profiles,
  both fork variants), ppc32_elf_linkage, native_signal_mips_o32, native_signal_mips64_n64: 5/5 pass.
- hosted/fixture-admission.txt: the hosted DynamicExec model admits all 30 OS-built dynamic programs
  (three per profile) with their libc.so as interpreter.
- Guest execution against these SDKs: receipts/ObfuscationOS@83afbec/feat/shared-musl-loader.
