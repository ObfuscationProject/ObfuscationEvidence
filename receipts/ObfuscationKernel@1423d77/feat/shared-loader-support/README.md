# ObfuscationKernel feat/shared-loader-support @ 1423d77 (WT3.1 restack onto module ABI 89)

Merge 637afe4 of kernel main 92d4885 (display-input, ABI 88, sdk-abi88-uapi0.17) and the 88 -> 89 bump in
1423d77 (markers, exporter, asserts, SDK contract refusal sets 84-88 and 90, PTY/TTY lists, modules.md).
UAPI stays 0.17.0.

- build-test/kernel-summary.txt: the CI build-and-test lane on ten profiles (configure, okernel, `xmake test`
  2/2, kernel-sdk with `"abi_version": 89`, native-probe; ppc with --native-profile): 10/10 ok.
  logs/kernel-<arch>.log.xz per profile; script kci.sh.
- sdk-contracts/summary.txt: every tests/host/*_sdk_contract_tests.py, the SDK boot archive receipt model and
  test_native_signal_export against OS 0292b8c: all rc=0. The tty contract runner was invoked without
  --output here (rc=2, harness error); it passes at the final heads (ObfuscationKernel@141342a receipt).

Paired OS receipt: receipts/ObfuscationOS@0292b8c/feat/shared-musl-loader/.
