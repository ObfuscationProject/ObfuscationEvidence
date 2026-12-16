#!/bin/bash
# chain.sh: guest runs after the base-proto plan, one runner at a time (at most two QEMU): fix-proto, fix-asis, gates.
S=/media/data1/tab-work/halt-after-udp; cd $S
until grep -q "^done" guests-plan-base-proto.txt 2>/dev/null; do sleep 30; done
python3 -B guests.py plan-fix-proto.txt > guests-fix-proto.stdout 2>&1
python3 -B guests.py plan-fix-asis.txt > guests-fix-asis.stdout 2>&1
python3 -B gates.py i386 x86_64 aarch64 arm32 rv64 rv32 loongarch64 mips mips64 ppc > gates.stdout 2>&1
