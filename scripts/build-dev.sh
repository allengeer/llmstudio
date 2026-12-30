#!/bin/bash
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "$0")/.." && pwd -P)"
source "$ROOT/scripts/identity.sh"
RES="$ROOT/App/Contents/Resources"
OUT="$ROOT/build/LLM Coding Studio.app"
APP_VERSION="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["version"])' "$RES/app_version.json")"
APP_BUILD="$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["build"])' "$RES/app_version.json")"
mkdir -p "$OUT/Contents/MacOS" "$OUT/Contents/Resources"
SDK="$(xcrun --sdk macosx --show-sdk-path)"
xcrun --sdk macosx swiftc -swift-version 5 -parse-as-library -O -target "$(uname -m)-apple-macos13.0" -sdk "$SDK" "$RES/StudioNative.swift" "$RES/StudioReleases.swift" -framework WebKit -o "$OUT/Contents/MacOS/Studio"
xcrun --sdk macosx swiftc -swift-version 5 -parse-as-library -O -target "$(uname -m)-apple-macos13.0" -sdk "$SDK" -framework PDFKit -framework Vision -framework ImageIO "$RES/DocumentExtractor.swift" -o "$OUT/Contents/MacOS/DocumentExtractor"
xcrun --sdk macosx swiftc -swift-version 6 -parse-as-library -O -target "$(uname -m)-apple-macos26.0" -sdk "$SDK" "$RES/intelligence.swift" -o "$OUT/Contents/MacOS/StudioIntelligence"
for source_file in "$RES"/*.{py,json,icns,png}; do
  if [[ -f "$source_file" ]]; then cp "$source_file" "$OUT/Contents/Resources/"; fi
done
cat > "$OUT/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Studio</string>
<key>CFBundleIdentifier</key><string>$STUDIO_BUNDLE_ID${STUDIO_SUFFIX-.dev}</string>
<key>CFBundleURLTypes</key><array><dict><key>CFBundleURLSchemes</key><array><string>$STUDIO_BUNDLE_ID${STUDIO_SUFFIX-.dev}</string></array></dict></array>
<key>CFBundleIconFile</key><string>Studio.icns</string>
<key>CFBundleName</key><string>LLM Coding Studio${STUDIO_LABEL- Dev}</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>$APP_VERSION</string>
<key>CFBundleVersion</key><string>$APP_BUILD</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
</dict></plist>
PLIST
"$ROOT/scripts/build-widget.sh"
echo "$OUT"
