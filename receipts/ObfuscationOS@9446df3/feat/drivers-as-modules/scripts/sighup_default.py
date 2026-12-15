#!/usr/bin/env python3
"""Run a command with SIGHUP at its default action: nohup (used to detach these runs) leaves it ignored, and the
OS job-control tests (test_oksh) require hung-up jobs to die. Usage: sighup_default.py CMD ARGS..."""
import os, signal, sys
signal.signal(signal.SIGHUP, signal.SIG_DFL)
os.execvp(sys.argv[1], sys.argv[1:])
