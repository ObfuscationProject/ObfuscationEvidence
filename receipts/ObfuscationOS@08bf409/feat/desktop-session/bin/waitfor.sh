#!/bin/bash
for i in $(seq 1 ${3:-540}); do grep -aqE "$2" "$1" 2>/dev/null && { grep -aE "$2" "$1" | tail -3; exit 0; }; sleep 1; done; echo TIMEOUT; tail -3 "$1"; exit 1
