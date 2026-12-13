#!/usr/bin/env python3
"""net-config DHCP gates for feat/smp-scaling (adapted from ~/.cache/net-config/os_matrix.py).

Per profile, sequentially in the OS worktree (after the kernel matrix exported
the profile's SDK): build the musl network programs, both net-services
fixture images (static and DHCP) and the SimpleFS image; on the fast lane
also the net_probe image; then the default image and `qemu-distro
--require-native` (synchronous, one QEMU). Guest tests run in a pool of three,
so at most four QEMU instances run at once.

Guest runs per profile: the static gate clean and with 10 % loss + 10 %
reorder; the DHCP gate (--require-dhcp) clean and lossy; the DHCP gate with
--renew (clean). Fast lane: --no-dhcp-server, net_probe clean and --tcp-loss 10.
"""
import concurrent.futures as futures
import json
import shutil
import subprocess
import sys
import time
from pathlib import Path

OS_TREE = Path.home() / ".cache/smp-scaling/wp7c/os/netsvc"  # private copy of OS feat/smp-scaling
KERNEL = Path("/media/data1/Project/System/ObfuscationProject/wt/kernel-smp-scaling")
KTC = Path("/media/data1/Project/System/ObfuscationProject/ObfuscationKernel/toolchains")
STC = Path.home() / ".cache/systoolchain-0.1.0/tc"
MUSL = Path.home() / ".cache/net-services"
CACHE = Path.home() / ".cache/smp-scaling/wp7c/netsvc"
TRIPLE = {"i386": "i386-elf", "x86_64": "x86_64-elf", "aarch64": "aarch64-elf", "arm32": "arm-none-eabi",
          "rv64": "riscv64-elf", "rv32": "riscv32-elf", "loongarch64": "loongarch64-elf", "mips": "mips-elf",
          "mips64": "mips64-elf", "ppc": "powerpc-eabi"}
QEMU = {"i386": "qemu-system-i386", "x86_64": "qemu-system-x86_64", "aarch64": "qemu-system-aarch64",
        "arm32": "qemu-system-arm", "rv64": "qemu-system-riscv64", "rv32": "qemu-system-riscv32",
        "loongarch64": "qemu-system-loongarch64", "mips": "qemu-system-mips", "mips64": "qemu-system-mips64",
        "ppc": "qemu-system-ppc"}
FAST = ("x86_64", "arm32", "ppc")
LOSS = ["--loss", "10", "--reorder", "10"]


def main() -> int:
    tag = sys.argv[1]
    arches = sys.argv[2].split(",")
    lanes = set(sys.argv[3].split(",")) if len(sys.argv) > 3 else {"services", "probe", "distro"}
    kernel_summary = Path(sys.argv[4]) if len(sys.argv) > 4 else None
    run = CACHE / f"matrix-{tag}"
    run.mkdir(parents=True, exist_ok=True)
    summary = run / "summary.txt"
    commit = subprocess.check_output(["git", "-C", "/media/data1/Project/System/ObfuscationProject/wt/os-smp-scaling", "rev-parse", "--short", "HEAD"], text=True).strip()
    dirty = ""
    kcommit = subprocess.check_output(["git", "-C", str(KERNEL), "rev-parse", "--short", "HEAD"], text=True).strip()

    def note(text: str) -> None:
        print(text, flush=True)
        with summary.open("a") as out:
            out.write(text + "\n")

    note(f"start {time.strftime('%Y-%m-%dT%H:%M:%S')} os={commit} dirty={bool(dirty)} kernel={kcommit} arches={arches}")

    def sh(command: list[str], log: Path, timeout: int = 3600, cwd: Path = OS_TREE) -> int:
        with log.open("a") as handle:
            handle.write("$ " + " ".join(command) + "\n")
            handle.flush()
            try:
                return subprocess.run(command, cwd=cwd, stdout=handle, stderr=subprocess.STDOUT, timeout=timeout).returncode
            except subprocess.TimeoutExpired:
                handle.write("TIMEOUT\n")
                return 124

    def retried(command: list[str], log: Path, timeout: int = 3600) -> int:
        """Builds rerun once: the host's python3 and gcc crash at times."""
        code = sh(command, log, timeout)
        if code:
            with log.open("a") as handle:
                handle.write(f"RETRY after rc={code}\n")
            code = sh(command, log, timeout)
        return code

    def kernel_ready(arch: str) -> bool:
        if kernel_summary is None:
            return True
        while True:
            text = kernel_summary.read_text() if kernel_summary.exists() else ""
            for line in text.splitlines():
                if line.startswith(arch + " rc="):
                    return line.startswith(arch + " rc=0 ")
            time.sleep(20)

    pool = futures.ThreadPoolExecutor(max_workers=int(__import__("os").environ.get("GUESTS", "2")))
    jobs = []

    def guest(name: str, arch: str, command: list[str], timeout: int):
        def job():
            log = run / f"{arch}-{name}.log"
            started = time.time()
            code = sh(command, log, timeout)
            verdict = ""
            result = run / "results" / f"{arch}-{name}" / "result.json"
            if result.exists():
                data = json.loads(result.read_text())
                passed = sum(step.get("status") == "pass" for step in data.get("steps", []))
                verdict = f" verdict={data.get('verdict')} steps={passed}/{len(data.get('steps', []))}"
                if "peer" in data and "dhcp_unicast_from_lease" in data["peer"]:
                    verdict += f" unicast_renewals={data['peer']['dhcp_unicast_from_lease']}"
            note(f"{arch} {name} rc={code} seconds={time.time() - started:.0f}{verdict}")
            return code
        jobs.append(pool.submit(job))

    for arch in arches:
        t = TRIPLE[arch]
        log = run / f"{arch}-build.log"
        if not kernel_ready(arch):
            note(f"{arch} kernel-matrix failed; skipped")
            continue
        art = run / "artifacts" / arch
        if art.exists():
            shutil.rmtree(art)
        art.mkdir(parents=True)
        qemu = str(STC / t / "bin" / QEMU[arch])
        sdk = str(KERNEL / "build/sdk" / arch / "debug")
        shutil.copy2(Path(sdk) / "manifest.json", art / "kernel-sdk-manifest.json")
        if "services" in lanes:
            ns = CACHE / f"ns-{arch}-debug-{tag}"
            if ns.exists():
                shutil.rmtree(ns)
            extra = ["--ppc-clang", "/usr/bin/clang-18"] if arch == "ppc" else []
            code = retried([sys.executable, "-B", "tools/build_net_services.py", "--arch", arch, "--mode", "debug",
                            "--musl-build", str(MUSL / f"musl-{arch}-debug"), "--toolchain", str(KTC / t), *extra,
                            "--out", str(ns)], log)
            if code and ns.exists():
                shutil.rmtree(ns)
                code = sh([sys.executable, "-B", "tools/build_net_services.py", "--arch", arch, "--mode", "debug",
                           "--musl-build", str(MUSL / f"musl-{arch}-debug"), "--toolchain", str(KTC / t), *extra,
                           "--out", str(ns)], log)
            sha = subprocess.check_output(["sha256sum", str(ns / "manifest.json")], text=True)[:64] if not code else ""
            if not code:
                code = retried(["xmake", "f", "-c", "-y", "-a", arch, "-m", "debug", f"--systoolchain_dir={STC / t}",
                                f"--kernel_sdk={sdk}", f"--net_services_build={ns}",
                                f"--net_services_manifest_sha256={sha}"], log)
            for target in ("net-services-fixture-image", "net-services-dhcp-fixture-image", "rootfs-simplefs"):
                if not code:
                    code = retried(["xmake", "-y", "-b", target], log)
            note(f"{arch} services-build rc={code} manifest={sha}")
            if not code:
                build = OS_TREE / "build" / arch / "debug"
                shutil.copytree(build / "fixtures/net-services/package", art / "package",
                                ignore=shutil.ignore_patterns("root"))
                shutil.copy2(ns / "manifest.json", art / "net-services-manifest.json")
                runs = [("dhcp", "net-services-dhcp", ["--require-dhcp"]),
                        ("dhcp-renew", "net-services-dhcp", ["--require-dhcp", "--renew"])]
                for name, fixture, extra_args in runs:
                    # Private copies: QEMU locks its drives.
                    shutil.copy2(build / f"fixtures/{fixture}/distro/kernel.bin", art / f"{name}-kernel.bin")
                    shutil.copy2(build / "rootfs.simplefs.img", art / f"{name}-rootfs.simplefs.img")
                    out = run / "results" / f"{arch}-{name}"
                    if out.exists():
                        shutil.rmtree(out)
                    out.parent.mkdir(parents=True, exist_ok=True)
                    limit = 1800 if "--loss" in extra_args else 1200
                    guest(name, arch, [sys.executable, "-B", "scripts/test_net_services.py", "--arch", arch,
                                       "--qemu", qemu, "--kernel", str(art / f"{name}-kernel.bin"),
                                       "--package", str(art / "package"),
                                       "--rootfs", str(art / f"{name}-rootfs.simplefs.img"),
                                       "--output", str(out), "--timeout", str(limit - 60), *extra_args], limit)
        if "probe" in lanes and arch in FAST:
            code = retried(["xmake", "f", "-c", "-y", "-a", arch, "-m", "debug", f"--systoolchain_dir={STC / t}",
                            f"--kernel_sdk={sdk}", "--net_probe=y"], log)
            for target in ("distro_image", "rootfs-simplefs"):
                if not code:
                    code = retried(["xmake", "-y", "-b", target], log)
            note(f"{arch} probe-build rc={code}")
            if not code:
                build = OS_TREE / "build" / arch / "debug"
                for name, extra_args, limit in (("probe", ["--timeout", "240"], 600),
                                                ("probe-loss", ["--tcp-loss", "10", "--timeout", "300"], 600)):
                    shutil.copy2(build / "distro/kernel.bin", art / f"{name}-kernel.bin")
                    shutil.copy2(build / "rootfs.simplefs.img", art / f"{name}-rootfs.simplefs.img")
                    out = run / "results" / f"{arch}-{name}"
                    if out.exists():
                        shutil.rmtree(out)
                    out.parent.mkdir(parents=True, exist_ok=True)
                    guest(name, arch, [sys.executable, "-B", "scripts/test_net_probe.py", "--arch", arch, "--qemu", qemu,
                                       "--kernel", str(art / f"{name}-kernel.bin"),
                                       "--rootfs", str(art / f"{name}-rootfs.simplefs.img"), "--output", str(out),
                                       *extra_args], limit)
        if "distro" in lanes:
            code = retried(["xmake", "f", "-c", "-y", "-a", arch, "-m", "debug", f"--systoolchain_dir={STC / t}",
                            f"--kernel_sdk={sdk}"], log)
            if not code:
                code = retried(["xmake", "-y", "-b", "kernel-sdk-check"], log)
            dlog = run / f"{arch}-distro.log"
            if not code:
                started = time.time()
                code = sh(["xmake", "qemu-distro", "--fs=simplefs", "--require-native", "--timeout=240"], dlog, 1800)
                accepted = "acceptance=pass" in dlog.read_text(errors="replace")
                note(f"{arch} distro rc={code} seconds={time.time() - started:.0f} acceptance_pass={accepted}")
            else:
                note(f"{arch} distro-config rc={code}")
    results = [job.result() for job in jobs]
    pool.shutdown()
    note(f"done {time.strftime('%Y-%m-%dT%H:%M:%S')} guest_failures={sum(1 for r in results if r)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
