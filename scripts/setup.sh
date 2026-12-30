#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
[[ $(uname -m) == arm64 ]] || { echo "Use Apple Silicon"; exit 1; }
xcodebuild -version
python3 -c 'import sys; assert sys.version_info >= (3,12), "Use Python 3.12+"'
case "${1:-dev}" in
  dev) scripts/build-dev.sh ;;
  release)
    STUDIO_SUFFIX='' STUDIO_LABEL='' scripts/build-dev.sh
    scripts/package.sh ;;
  *) echo "Usage: scripts/setup.sh [dev|release]"; exit 2 ;;
esac
