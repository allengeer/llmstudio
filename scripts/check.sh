#!/bin/bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "$0")/.." && pwd -P)"
python3 "$ROOT/scripts/run_checks.py"
mkdir -p "$ROOT/build"
xcrun swiftc -parse-as-library "$ROOT/App/Contents/Resources/StudioReleases.swift" \
    "$ROOT/tests/ReleaseChecks.swift" -o "$ROOT/build/ReleaseChecks"
"$ROOT/build/ReleaseChecks"
