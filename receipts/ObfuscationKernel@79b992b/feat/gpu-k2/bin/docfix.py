import pathlib, sys
root = pathlib.Path(sys.argv[1])
p = root / "docs/modules/module-files.md"; s = p.read_text()
def rep(old, new):
    global s
    assert old in s, old[:80]
    s = s.replace(old, new, 1)
rep("""- **Waits.** A blocking read registers the caller's wait on the file's
  channel (`ThreadWaitReason::device_read`, key `0x4d46 << 48 | generation
  << 16 | slot`) before it calls `read`, and cancels it when `read` returned
  anything but `-EAGAIN`, so a wake between the module's `-EAGAIN` and the
  park is never lost. `native_module_file_wake(file)` wakes the channel; it
  takes only the wait hash buckets and may be called from any context except
  an interrupt top half, including with the module's spin locks held.""",
"""- **Waits.** A read asks the module first. When a blocking read gets
  `-EAGAIN`, it links the caller's wait on the file's channel
  (`ThreadWaitReason::device_read`, key `0x4d46 << 48 | generation << 16 |
  slot`) and asks again: a wake between the first `-EAGAIN` and the link is
  seen by the second read (spec 4.3 A3), which either parks the caller or
  cancels the wait and returns. A read that finds data costs no wait.
  `native_module_file_wake(file)` wakes the channel; it takes the wait hash
  buckets (`wait_hash`, 50) and task locks, so it may be called from any
  context except an interrupt top half, holding no lock ranked at or above
  `wait_hash` (the row-10 word locks, `module_wait` 53, included).""")
rep("""| `readv`, `writev`, `lseek`, `pread64`, `pwrite64` | `EINVAL`, `ESPIPE` (no positioned I/O on module files yet) | same |""",
"""| `readv`, `writev`, `lseek`, `pread64`, `pwrite64` | not routed to the module (not yet): the device node's provider refuses the I/O | same |""")
rep("""The description is an ordinary one, so `dup`, `SCM_RIGHTS`, `fork`,
`close-on-exec`, `poll`, `epoll` and process exit need nothing new: they move
references to the description, and the description's last release drops the
file's reference. `fstat` of an anonymous file reports a regular-less
anonymous inode (mode 0600, size 0), as Linux's anon_inode does.""",
"""The description is an ordinary one, so `dup`, `SCM_RIGHTS`, `fork`,
`close-on-exec`, `poll`, `epoll` and process exit need nothing new: they move
references to the description, and the description's last release drops the
file's reference. The description has no node, so `fstat` answers it as any
node-less description (an anon_inode-style `fstat` is not yet provided).""")
rep("""In-guest (scope=hardware), the debug kernel's `module-files` test point loads
`ok-fixture-files` (`tests/kernel/modules/files.cpp`, `files_fixture.hpp`):
the module registers a region on 226 with two nodes and an anonymous file
kind. The kernel opens both nodes through the VFS and POSIX layers for a
kernel test process, calls `ioctl`, `read` and `poll` through the file layer,
creates and installs anonymous files, gets them back, duplicates and closes
descriptors, reads the sysfs device nodes, checks the refusals and the
unload holds, and that every file was released once and every frame
returned. It prints `OK_MODULE_FILES scope=hardware ...`, required on all
ten profiles by `scripts/qemu_test.py`.""",
"""In-guest (scope=hardware), the debug kernel's `module-files` test point loads
`ok-fixture-files` (`tests/kernel/modules/files.cpp`, `files_fixture.hpp`):
the module registers 226 with `dri/card0` and `dri/renderD128`, a dynamic
major it gives back, and a platform sysfs description, and checks 14
refusals. The kernel finds the nodes in a device filesystem (226:0 and
226:128), opens files through the table into a test process's open
descriptions, calls `ioctl` (a scalar request; a copy without an address
space faults), `read` (`-EAGAIN`) and `poll` before and after the module
fills and wakes the file, finds an unload held while the file lives, closes
it through the scheduler (the module's `release` runs once), installs an
anonymous file into the POSIX descriptor table from the module, gets it back
with `fget`, duplicates and closes it (one release, at the last close),
checks that a kernel reference outlives the module's own, follows
`/sys/dev/char/226:128` in a sysfs instance, tears the region down (the nodes
go) and checks that every file, description and frame returned after the
unload. It prints `OK_MODULE_FILES scope=hardware ...`, which
`scripts/qemu_test.py` requires on all ten profiles. With `--qemu_smp` the
same test point runs with the secondary CPUs online (the table's lock is the
real spin lock there and lock-debug checks its rank); concurrent free calls
from user threads on several CPUs run only in the hosted race build and in a
distribution's userland, not in this test point.""")
rep("""## Not yet

- Row 15 (above).
- Positioned I/O, `readv`/`writev`, `fasync`/`SIGIO` and `lseek` on module
  files.""",
"""## Not yet

- Row 15 (above).
- A userland gate in ObfuscationOS: a fixture module and native and musl
  probes that open, ioctl (with real user copies), read, poll, pass and close
  module files in a booted guest.
- Positioned I/O, `readv`/`writev`, `fasync`/`SIGIO`, `lseek` and an
  anon_inode `fstat` on module files.""")
p.write_text(s)
q = root / "include/ok/core/module_files.hpp"; t = q.read_text()
old = """// Wakes the processes waiting to read or polling the file. Any context but an
// interrupt top half; the module may hold its own spin locks.
void native_module_file_wake(ModuleFile *file);"""
new = """// Wakes the processes waiting to read or polling the file. Any context but an
// interrupt top half; it takes the wait channel buckets (rank wait_hash, 50)
// and task locks, so no lock ranked at or above wait_hash may be held.
void native_module_file_wake(ModuleFile *file);"""
assert old in t; q.write_text(t.replace(old, new))
print("docfix applied")
