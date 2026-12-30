#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
setdir=$(mktemp -d "$PWD/build/icon.XXXXXX")
trap 'rm -rf "$setdir"' EXIT
mkdir "$setdir/Studio.iconset"
for size in 16 32 128 256 512; do
  for scale in 1 2; do
    suffix=""
    if [[ $scale == 2 ]]; then suffix="@2x"; fi
    source_icon=brand/icon.svg
    if (( size * scale <= 64 )); then source_icon=brand/icon-small.svg; fi
    rsvg-convert -w "$((size * scale))" "$source_icon" > "$setdir/Studio.iconset/icon_${size}x${size}${suffix}.png"
  done
done
iconutil -c icns "$setdir/Studio.iconset" -o App/Contents/Resources/Studio.icns
cp "$setdir/Studio.iconset/icon_512x512@2x.png" brand/icon.png
sed -E 's/#[A-Fa-f0-9]{6}/#000000/g' brand/mark-small.svg >brand/menu.svg
rsvg-convert -w 36 brand/menu.svg >App/Contents/Resources/StudioTemplate.png
rsvg-convert -w 240 brand/mark.svg >App/Contents/Resources/StudioMark.png
