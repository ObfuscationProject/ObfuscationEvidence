#!/usr/bin/env python3
"""EGD entropy server for QEMU's rng-egd backend that answers every Nth request late.

QEMU sends [0x02, n] (blocking read of n bytes) and waits for n bytes without
blocking its main loop or the vCPU, so a delayed answer is a host entropy
backend that is slow while the guest clock (host time under TCG) runs on.
"""
import os, socket, sys, time
path, every, delay, log = sys.argv[1], int(sys.argv[2]), float(sys.argv[3]), sys.argv[4]
try:
    os.unlink(path)
except FileNotFoundError:
    pass
server = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
server.bind(path)
server.listen(1)
connection, _ = server.accept()
count = 0
with open(log, 'a', buffering=1) as out:
    while True:
        header = b''
        while len(header) < 2:
            chunk = connection.recv(2 - len(header))
            if not chunk:
                sys.exit(0)
            header += chunk
        if header[0] != 2:
            out.write(f'EGD_UNEXPECTED {header.hex()}\n')
            sys.exit(1)
        count += 1
        stalled = every > 0 and count % every == 0
        out.write(f'EGD request={count} bytes={header[1]}{" stalled" if stalled else ""} t={time.monotonic():.3f}\n')
        if stalled:
            time.sleep(delay)
        connection.sendall(os.urandom(header[1]))
