#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/identity.sh
: "${APPLE_TEAM_ID:?Set APPLE_TEAM_ID to the release team}"
version=$(plutil -extract version raw App/Contents/Resources/app_version.json)
build=$(plutil -extract build raw App/Contents/Resources/app_version.json)
name="LLM-Studio-$version-arm64.pkg"
folder=${1:-dist}
pkg="$folder/$name"
[[ $(cat "$pkg.sha256") == "$(cd "$folder" && shasum -a 256 "$name")" ]]
signature=$(pkgutil --check-signature "$pkg")
grep -F "($APPLE_TEAM_ID)" <<< "$signature"
xcrun stapler validate "$pkg"
spctl --assess --type install --verbose "$pkg"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
pkgutil --expand-full "$pkg" "$work/check"
apps="$work/check/studio.pkg/Payload/Applications"
for bundle in "LLM Coding Studio" "LLM Studio Setup"; do
  app="$apps/$bundle.app"
  expected="$STUDIO_BUNDLE_ID"
  if [[ "$bundle" == "LLM Studio Setup" ]]; then expected="$expected.setup"; fi
  plist="$app/Contents/Info.plist"
  [[ $(plutil -extract CFBundleIdentifier raw "$plist") == "$expected" ]]
  [[ $(plutil -extract CFBundleShortVersionString raw "$plist") == "$version" ]]
  [[ $(plutil -extract CFBundleVersion raw "$plist") == "$build" ]]
  codesign --verify --strict --deep -R="anchor apple generic and certificate leaf[subject.OU] = \"$APPLE_TEAM_ID\"" "$app"
done
for file in App/Contents/Resources/*.{py,json,png,icns}; do
  cmp "$file" "$apps/LLM Coding Studio.app/Contents/Resources/$(basename "$file")"
done
for file in packaging/{model_setup.py,models.json}; do
  cmp "$file" "$apps/LLM Studio Setup.app/Contents/Resources/$(basename "$file")"
done
cmp packaging/scripts/postinstall "$work/check/studio.pkg/Scripts/postinstall"
cmp build/GPU-Pipeline.pkg "$apps/LLM Studio Setup.app/Contents/Resources/GPU Pipeline.pkg"
echo "Verified $name"
