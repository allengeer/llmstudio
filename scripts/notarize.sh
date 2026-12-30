#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
version=$(plutil -extract version raw App/Contents/Resources/app_version.json)
name="LLM-Studio-$version-arm64.pkg"
file="dist/$name"
pkgutil --check-signature "$file" | grep 'Developer ID Installer:'
if [[ -n "${NOTARY_PROFILE:-}" ]]; then
  auth=(--keychain-profile "$NOTARY_PROFILE")
else
  auth=(--key "${ASC_PRIVATE_KEY_PATH:?}" --key-id "${ASC_KEY_ID:?}" --issuer "${ASC_ISSUER_ID:?}")
fi
result="build/notary-$version.json"
xcrun notarytool submit "$file" "${auth[@]}" --wait --output-format json > "$result"
cat "$result"
if [[ $(plutil -extract status raw "$result") != Accepted ]]; then
  xcrun notarytool log "$(plutil -extract id raw "$result")" "${auth[@]}" "build/notary-log-$version.json"
  exit 1
fi
xcrun stapler staple "$file"
xcrun stapler validate "$file"
spctl --assess --type install --verbose "$file"
(cd dist && shasum -a 256 "$name" > "$name.sha256" && shasum -a 256 -c "$name.sha256")
