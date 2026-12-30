#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
app="build/LLM Coding Studio.app/Contents"
ext="$app/PlugIns/StudioWidget.appex"
mkdir -p "$ext/Contents/MacOS" "$ext/Contents/Resources"
cp App/Contents/Resources/StudioMark.png "$ext/Contents/Resources/"
python3 - "$app/Info.plist" "$ext/Contents/Info.plist" <<'PY'
import plistlib,sys
with open(sys.argv[1], 'rb') as f:
    app = plistlib.load(f)
host = app['CFBundleIdentifier']
info = dict(CFBundleIdentifier=host+'.widget', CFBundleName='StudioWidget',
            CFBundleDisplayName='LLM Studio', CFBundleExecutable='StudioWidget',
            CFBundlePackageType='XPC!', CFBundleDevelopmentRegion='en',
            CFBundleInfoDictionaryVersion='6.0', LSMinimumSystemVersion='14.0',
            StudioScheme=host, CFBundleVersion=app['CFBundleVersion'],
            CFBundleShortVersionString=app['CFBundleShortVersionString'],
            NSExtension={'NSExtensionPointIdentifier':'com.apple.widgetkit-extension'})
with open(sys.argv[2], 'wb') as f:
    plistlib.dump(info, f)
PY
xcrun swiftc -swift-version 5 -parse-as-library -application-extension -target "$(uname -m)-apple-macos14.0" \
  Widget/StudioWidget.swift -o "$ext/Contents/MacOS/StudioWidget"
codesign --force --sign - --entitlements Widget/Widget.entitlements "$ext"
codesign --verify --strict "$ext"
