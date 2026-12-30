#!/usr/bin/env python3
"""Run regression checks and compile the engine."""
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'App' / 'Contents' / 'Resources'))


def run(command):
    return subprocess.run(command, cwd=ROOT, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)


def main():
    tests = run([sys.executable, '-m', 'unittest', 'discover', '-s', str(ROOT / 'tests'), '-v'])
    print(tests.stdout, end='')
    compilation = run([sys.executable, '-m', 'compileall', '-q', str(ROOT / 'App' / 'Contents' / 'Resources')])
    if compilation.stdout:
        print(compilation.stdout, end='')
    if compilation.returncode:
        print(compilation.stdout or 'Python compilation failed.', file=sys.stderr)
    status = 'passed' if tests.returncode == 0 and compilation.returncode == 0 else 'failed'
    print(f'Automated checks {status}. These results are not added to the feature benchmark report.')
    return 0 if status == 'passed' else 1


if __name__ == '__main__':
    raise SystemExit(main())
