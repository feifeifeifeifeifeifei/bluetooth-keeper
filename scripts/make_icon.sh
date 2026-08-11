#!/bin/bash
# Render icon/BlueKeeper.svg into an .iconset and compile AppIcon.icns.
# Requires: rsvg-convert (brew install librsvg), iconutil (bundled with macOS).
set -euo pipefail

DIR="$(cd "$(dirname "$0")/.." && pwd)"
SVG="$DIR/icon/BlueKeeper.svg"
ICONSET="$DIR/icon/AppIcon.iconset"
ICNS="$DIR/icon/AppIcon.icns"
PREVIEW="$DIR/icon/preview-512.png"

rm -rf "$ICONSET"
mkdir -p "$ICONSET"

render() { rsvg-convert -w "$1" -h "$1" "$SVG" -o "$2"; }

render 16   "$ICONSET/icon_16x16.png"
render 32   "$ICONSET/icon_16x16@2x.png"
render 32   "$ICONSET/icon_32x32.png"
render 64   "$ICONSET/icon_32x32@2x.png"
render 128  "$ICONSET/icon_128x128.png"
render 256  "$ICONSET/icon_128x128@2x.png"
render 256  "$ICONSET/icon_256x256.png"
render 512  "$ICONSET/icon_256x256@2x.png"
render 512  "$ICONSET/icon_512x512.png"
render 1024 "$ICONSET/icon_512x512@2x.png"

iconutil -c icns "$ICONSET" -o "$ICNS"
render 512 "$PREVIEW"
echo "Wrote $ICNS and $PREVIEW"
