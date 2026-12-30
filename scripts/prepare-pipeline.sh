#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
file=build/GPU-Pipeline.pkg
digest=f29d9266c95b6b5ff7c64c48484c70e3d4e84bf3c0251625e026b75e38e2a697
if ! echo "$digest  $file" | shasum -a 256 -c - 2>/dev/null; then
  curl -fLsS --retry 3 --proto '=https' -o "$file" https://github.com/allengeer/gpupipeline/releases/download/v0.3.3/GPU-Pipeline-macos-arm64.pkg
fi
echo "$digest  $file" | shasum -a 256 -c -
pkgutil --check-signature "$file"
xcrun stapler validate "$file"
