#!/usr/bin/env python3
"""Guest reproduction: a recovery-image boot uses a UDP socket, then halts.

  repro_halt_udp.py --os-tree DIR --arch A --qemu QEMU --kernel recovery/kernel.bin
                    --nic default|none|virtio --workload mke2fs|none --out LOG.json

The recovery image (OS feat/packages-installer) publishes a zeroed disk as
/disk/vda. Workload `mke2fs` runs the guest `/bin/mke2fs -F -q /disk/vda`
without -U: with no /dev/random libuuid makes a time-based UUID and looks up
a MAC address through an AF_INET SOCK_DGRAM socket, which it closes. Then
`service-ctl halt`. The QEMU command is the installer gate's
(scripts/qemu_distro.command_for); --nic picks the board's default NIC (as the
gate runs), no NIC, or a modern virtio-net on every board (virtio-net-device
on the MMIO virt boards, virtio-net-pci,disable-legacy=on elsewhere) on a
QEMU hub with no peer.
"""
from __future__ import annotations

import argparse
import json
import os
import re
import select
import signal
import subprocess
import sys
import tempfile
import time
from pathlib import Path

PROMPT = b"oksh> "
MMIO = {"aarch64", "arm32", "rv64", "rv32"}


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--os-tree", required=True, type=Path)
    parser.add_argument("--arch", required=True)
    parser.add_argument("--qemu", required=True, type=Path)
    parser.add_argument("--kernel", required=True, type=Path)
    parser.add_argument("--nic", choices=("default", "none", "virtio"), required=True)
    parser.add_argument("--workload", choices=("mke2fs", "none"), required=True)
    parser.add_argument("--out", required=True, type=Path)
    parser.add_argument("--timeout", type=float, default=300)
    args = parser.parse_args()
    sys.path.insert(0, str(args.os_tree / "scripts"))
    from qemu_distro import command_for  # noqa: E402

    record = {"arch": args.arch, "nic": args.nic, "workload": args.workload, "kernel": str(args.kernel),
              "scope": "hardware", "platform": "qemu"}
    with tempfile.TemporaryDirectory(prefix="ok-halt-udp-") as directory:
        disk = Path(directory) / "disk.img"
        with disk.open("wb") as stream:
            stream.truncate(32 * 1024 * 1024)
        # The x86 image is an IDE disk that QEMU locks: every run boots its own copy.
        kernel = Path(directory) / args.kernel.name
        kernel.write_bytes(args.kernel.read_bytes())
        command = command_for(args.qemu.resolve(), args.arch, kernel, disk, "none",
                              native_profile=args.arch == "ppc")
        if args.nic != "default":
            command += ["-nic", "none"]
        if args.nic == "virtio":
            device = "virtio-net-device" if args.arch in MMIO else "virtio-net-pci"
            properties = "" if args.arch in MMIO else ",disable-legacy=on"
            command += ["-netdev", "hubport,id=n0,hubid=0", "-device",
                        f"{device},netdev=n0,mac=02:11:22:33:44:55{properties}"]
        record["argv"] = command
        process = subprocess.Popen(command, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        serial = bytearray()
        started = time.monotonic()

        def wait_for(predicate, timeout=args.timeout) -> bool:
            deadline = time.monotonic() + timeout
            while not predicate():
                if time.monotonic() >= deadline or process.poll() is not None:
                    return predicate()
                readable, _, _ = select.select([process.stdout], [], [], 0.1)
                if readable:
                    chunk = os.read(process.stdout.fileno(), 65536)
                    if not chunk:
                        return predicate()
                    serial.extend(chunk)
            return True

        def send(text: str) -> int:
            start = len(serial)
            process.stdin.write((text + "\n").encode())
            process.stdin.flush()
            return start

        try:
            if not wait_for(lambda: PROMPT in serial):
                record["result"] = "no-prompt"
            else:
                record["raw_disk"] = b"OK_RECOVERY target=raw device=/disk/vda" in serial
                if args.workload == "mke2fs":
                    # oksh runs lists but has no $?: a marker follows the command.
                    start = send("/bin/mke2fs -F -q /disk/vda; echo MKE2FS_DONE")
                    record["mke2fs_done"] = wait_for(lambda: b"MKE2FS_DONE" in serial[start:])
                    segment = bytes(serial[start:]).decode(errors="replace")
                    # The kernel's per-exit syscall family counters: net counts socket calls.
                    nets = [int(n) for n in re.findall(r"OK_SMP_KERNEL_FREE_FAMILIES scope=hardware .*? net=(\d+)", segment)]
                    record["net_syscalls_at_exit"] = max(nets) if nets else None
                    record["mke2fs_output"] = [line for line in segment.splitlines()
                                               if line.strip() and not line.startswith("OK_")][:6]
                start = send("service-ctl halt")
                # init answers PREPARE's refusal with "OK_INIT_CONTROL 1 ERROR code=unsupported|busy|denied"
                # (EOPNOTSUPP is "unsupported"); an accepted halt ends in the kernel's OK_SHUTDOWN line.
                refusal = re.compile(rb"OK_INIT_CONTROL 1 ERROR code=(\w+)")
                done = wait_for(lambda: b"OK_SHUTDOWN clean=1 action=halt" in serial[start:] or
                                b"OK_SHUTDOWN failed=" in serial[start:] or refusal.search(serial[start:]))
                tail = bytes(serial[start:]).decode(errors="replace")
                record["accepted"] = b"HALT accepted=1" in serial[start:]
                if b"OK_SHUTDOWN clean=1 action=halt" in serial[start:]:
                    record["result"] = "clean-halt"
                elif b"OK_SHUTDOWN failed=" in serial[start:]:
                    record["result"] = "shutdown-failed"
                elif done:
                    record["result"] = "refused-" + refusal.search(serial[start:])[1].decode()
                else:
                    record["result"] = "timeout"
                record["halt_output"] = [line for line in tail.splitlines()
                                         if line.strip() and "OK_SMP" not in line][:12]
                record["recovery_shutdown"] = re.findall(r"OK_RECOVERY_SHUTDOWN[^\r\n]*", tail)
        finally:
            process.send_signal(signal.SIGKILL)
            process.wait()
            try:
                while True:
                    chunk = os.read(process.stdout.fileno(), 65536)
                    if not chunk:
                        break
                    serial.extend(chunk)
            except OSError:
                pass
            record["qemu_returncode"] = process.returncode
            record["seconds"] = round(time.monotonic() - started, 1)
            args.out.with_suffix(".serial.log").write_bytes(bytes(serial))
            args.out.write_text(json.dumps(record, indent=2) + "\n")
    print(f"{args.arch} nic={args.nic} workload={args.workload}: {record.get('result')} "
          f"net={record.get('net_syscalls_at_exit')} {(record.get('halt_output') or [''])[:3]}", flush=True)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
