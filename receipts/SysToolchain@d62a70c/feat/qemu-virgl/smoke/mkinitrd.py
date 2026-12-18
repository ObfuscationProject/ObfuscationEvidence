import stat, sys, hashlib, json
from pathlib import Path
work = Path(sys.argv[1]); out = Path(sys.argv[2])
mods = ["virtio", "virtio_ring", "virtio_pci_legacy_dev", "virtio_pci_modern_dev", "virtio_pci",
        "virtio_dma_buf", "drm", "drm_kms_helper", "drm_shmem_helper", "virtio-gpu"]
found = {p.stem: p for p in work.glob("lib/modules/*/kernel/**/*.ko")}
entries = [("dev", stat.S_IFDIR | 0o755, b""), ("dev/console", stat.S_IFCHR | 0o600, b""),
           ("proc", stat.S_IFDIR | 0o755, b""), ("sys", stat.S_IFDIR | 0o755, b""),
           ("modules", stat.S_IFDIR | 0o755, b""), ("init", stat.S_IFREG | 0o755, (work / "init").read_bytes())]
digests = {"init": hashlib.sha256(entries[-1][2]).hexdigest()}
for m in mods:
    data = found[m].read_bytes(); digests[f"modules/{m}.ko"] = hashlib.sha256(data).hexdigest()
    entries.append((f"modules/{m}.ko", stat.S_IFREG | 0o644, data))
blob = bytearray()
def pad():
    while len(blob) % 4: blob.append(0)
for ino, (name, mode, data) in enumerate(entries + [("TRAILER!!!", 0, b"")], 1):
    enc = name.encode() + b"\0"
    rmaj, rmin = (5, 1) if name == "dev/console" else (0, 0)
    fields = [ino, mode, 0, 0, 1, 0, len(data), 0, 0, rmaj, rmin, len(enc), 0]
    blob += b"070701" + b"".join(b"%08X" % f for f in fields) + enc; pad(); blob += data; pad()
out.write_bytes(bytes(blob))
print(json.dumps(digests, indent=1))
