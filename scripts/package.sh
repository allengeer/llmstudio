#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/identity.sh
app="build/LLM Coding Studio.app"
plist="$app/Contents/Info.plist"
[[ $(plutil -extract CFBundleIdentifier raw "$plist") == "$STUDIO_BUNDLE_ID" ]] || { echo "Build release configuration first"; exit 1; }
version=$(plutil -extract CFBundleShortVersionString raw "$plist")
work=$(mktemp -d "$PWD/build/pkg.XXXXXX")
trap 'rm -rf "$work"' EXIT
apps="$work/root/Applications"
wizard="$apps/LLM Studio Setup.app/Contents"
res="$wizard/Resources"
mkdir -p "$wizard/MacOS" "$res" dist
ditto --noextattr "$app" "$apps/LLM Coding Studio.app"
xcrun swiftc -swift-version 5 -parse-as-library -target arm64-apple-macos14.0 packaging/Setup.swift -o "$wizard/MacOS/Setup"
cp packaging/{models.json,model_setup.py} "$res/"
cp "$app/Contents/Resources/Studio.icns" "$res/"
cp "$plist" "$wizard/Info.plist"
plutil -replace CFBundleIdentifier -string "$STUDIO_BUNDLE_ID".setup "$wizard/Info.plist"
plutil -replace CFBundleName -string "LLM Studio Setup" "$wizard/Info.plist"
plutil -replace CFBundleExecutable -string Setup "$wizard/Info.plist"
plutil -replace LSMinimumSystemVersion -string 14.0 "$wizard/Info.plist"
plutil -insert LSUIElement -bool false "$wizard/Info.plist"
echo '<plist version="1.0"><dict><key>arch</key><array><string>arm64</string></array><key>os</key><array><string>14.0</string></array></dict></plist>' > "$work/requirements.plist"
# Bundle the scheduler as an optional product. Studio needs its own Python even if skipped.
scripts/prepare-pipeline.sh
cp build/GPU-Pipeline.pkg "$res/GPU Pipeline.pkg"
pkgutil --expand-full build/GPU-Pipeline.pkg "$work/core"
ditto "$work/core/core.pkg/Payload/Library/Application Support/GPU Pipeline Installer/python" "$apps/LLM Coding Studio.app/Contents/Resources/python"
if [[ -n "${HOTMODEL_PKG_PATH:-}" ]]; then
  cp "$HOTMODEL_PKG_PATH" "$res/HotModel.pkg"
fi
chmod -R a+rX "$apps"
sign_args=()
if [[ -n "${APP_SIGN_ID:-}" ]]; then
  : "${INSTALLER_SIGN_ID:?Set the Developer ID Installer identity}"
  studio="$apps/LLM Coding Studio.app/Contents"
  sign() { codesign --force --options runtime --timestamp --sign "$APP_SIGN_ID" "$@"; }
  sign "$studio/MacOS/DocumentExtractor"
  sign "$studio/MacOS/StudioIntelligence"
  sign --entitlements Widget/Widget.entitlements "$studio/PlugIns/StudioWidget.appex"
  for bundle in "$apps"/*.app; do
    sign "$bundle"
    codesign --verify --strict --deep "$bundle"
  done
  sign_args=(--sign "$INSTALLER_SIGN_ID" --timestamp)
fi
pkgbuild --analyze --root "$work/root" "$work/components.plist"
python3 - "$work/components.plist" <<'PY'
import plistlib,sys
with open(sys.argv[1],'rb') as f:
    components = plistlib.load(f)
for entry in components:
    entry['BundleIsRelocatable'] = False
    entry['BundleOverwriteAction'] = 'upgrade'
with open(sys.argv[1],'wb') as f:
    plistlib.dump(components, f)
PY
pkgbuild --root "$work/root" --component-plist "$work/components.plist" --scripts packaging/scripts \
  --identifier "$STUDIO_BUNDLE_ID".installer --version "${version%%-*}" --install-location / "$work/studio.pkg"
name="LLM-Studio-$version-arm64.pkg"
productbuild ${sign_args[@]+"${sign_args[@]}"} --product "$work/requirements.plist" --package "$work/studio.pkg" "dist/$name"
pkgutil --expand-full "dist/$name" "$work/check"
test -x "$work/check/studio.pkg/Scripts/postinstall"
installed="$work/check/studio.pkg/Payload/Applications"
for bundle in "LLM Coding Studio" "LLM Studio Setup"; do
  expected="$STUDIO_BUNDLE_ID"
  if [[ "$bundle" == "LLM Studio Setup" ]]; then expected="$expected.setup"; fi
  [[ $(plutil -extract CFBundleIdentifier raw "$installed/$bundle.app/Contents/Info.plist") == "$expected" ]]
done
studio="$installed/LLM Coding Studio.app/Contents"
test -x "$studio/MacOS/Studio"
test -s "$studio/Resources/StudioTemplate.png"
widget="$studio/PlugIns/StudioWidget.appex"
codesign --verify --strict "$widget"
[[ $(plutil -extract CFBundleIdentifier raw "$widget/Contents/Info.plist") == "$STUDIO_BUNDLE_ID.widget" ]]
[[ $(plutil -extract CFBundleURLTypes.0.CFBundleURLSchemes.0 raw "$studio/Info.plist") == "$STUDIO_BUNDLE_ID" ]]
test -x "$installed/LLM Studio Setup.app/Contents/MacOS/Setup"
pkgutil --expand-full "$installed/LLM Studio Setup.app/Contents/Resources/GPU Pipeline.pkg" "$work/optional"
test -x "$work/optional/core.pkg/Scripts/postinstall"
"$installed/LLM Coding Studio.app/Contents/Resources/python/bin/python3" \
  -IB scripts/smoke_package.py "$work/check"
(cd dist && shasum -a 256 "$name" > "$name.sha256" && shasum -a 256 -c "$name.sha256")
