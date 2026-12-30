#!/usr/bin/env python3
"""Run regression checks with visible progress and compile the engine."""
import compileall
import faulthandler
import os
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
RESOURCES = ROOT / "App" / "Contents" / "Resources"


def main():
    os.chdir(ROOT)
    sys.path.insert(0, str(RESOURCES))
    tests = unittest.defaultTestLoader.discover(str(ROOT / "tests"))
    if os.environ.get("CI"):
        faulthandler.dump_traceback_later(120, repeat=True)
    try:
        result = unittest.TextTestRunner(verbosity=2).run(tests)
    finally:
        faulthandler.cancel_dump_traceback_later()
    compiled = compileall.compile_dir(RESOURCES, quiet=1)
    return 0 if result.wasSuccessful() and compiled else 1


if __name__ == "__main__":
    raise SystemExit(main())
