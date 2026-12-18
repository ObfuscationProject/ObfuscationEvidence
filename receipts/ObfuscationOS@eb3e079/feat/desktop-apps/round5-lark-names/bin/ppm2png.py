#!/usr/bin/env python3
"""Binary PPM (P6, maxval 255) to PNG, standard library only."""
import struct, sys, zlib
from pathlib import Path

def convert(src: Path, dst: Path) -> None:
    data = src.read_bytes()
    fields, pos = [], 2
    assert data[:2] == b"P6"
    while len(fields) < 3:
        while data[pos:pos + 1].isspace():
            pos += 1
        if data[pos:pos + 1] == b"#":
            pos = data.index(b"\n", pos) + 1
            continue
        end = pos
        while not data[end:end + 1].isspace():
            end += 1
        fields.append(int(data[pos:end]))
        pos = end
    width, height, maxval = fields
    assert maxval == 255
    pixels = data[pos + 1:pos + 1 + width * height * 3]
    raw = b"".join(b"\0" + pixels[y * width * 3:(y + 1) * width * 3] for y in range(height))
    chunk = lambda kind, body: struct.pack(">I", len(body)) + kind + body + struct.pack(">I", zlib.crc32(kind + body))
    dst.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0))
                    + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))

for name in sys.argv[2:]:
    src = Path(name)
    convert(src, Path(sys.argv[1]) / (src.stem + ".png"))
