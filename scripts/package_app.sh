#!/bin/bash
# Build BlueKeeper.app: compile release, assemble the bundle, embed the icon, ad-hoc sign.
set -euo pipefail

DIR="$(cd "$(dirname "$0")/.." && pwd)"
CONF=release
APP="$DIR/BlueKeeper.app"

echo "==> Building ($CONF)…"
swift build -c "$CONF" --package-path "$DIR"
BIN_DIR="$(swift build -c "$CONF" --package-path "$DIR" --show-bin-path)"

# Ensure the icon exists (needs rsvg-convert; skipped if already generated).
if [ ! -f "$DIR/icon/AppIcon.icns" ]; then
    if command -v rsvg-convert >/dev/null 2>&1; then
        "$DIR/scripts/make_icon.sh"
    else
        echo "!! rsvg-convert not found and icon/AppIcon.icns missing — bundle will have no icon."
    fi
fi

echo "==> Assembling $APP…"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN_DIR/BlueKeeper" "$APP/Contents/MacOS/BlueKeeper"
cp "$DIR/Resources/Info.plist" "$APP/Contents/Info.plist"
[ -f "$DIR/icon/AppIcon.icns" ] && cp "$DIR/icon/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"

echo "==> Ad-hoc signing…"
codesign --force --deep --sign - "$APP"

echo "==> Done: $APP"
echo "    Run it:      open \"$APP\""
echo "    Install:     cp -R \"$APP\" /Applications/"
