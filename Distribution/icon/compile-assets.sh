#!/bin/bash
# Compile AppIcon.icns into an asset catalog (Assets.car) in the given Resources folder.
#
#   Distribution/icon/compile-assets.sh <app>/Contents/Resources
#
# Recent macOS draws notification icons (and other system UI) from the asset
# catalog named by CFBundleIconName. With only CFBundleIconFile it shows a blank
# placeholder in notifications, even though Finder shows the .icns fine.
# Needs Xcode's actool; without it this prints a warning and the app keeps the
# .icns alone. Prints "ok" when Assets.car was written.
set -euo pipefail

RES_DIR="$1"
ICON_DIR="$(cd "$(dirname "$0")" && pwd)"

if ! xcrun --find actool >/dev/null 2>&1; then
    echo "  ! actool not found (needs Xcode): notifications will show a blank icon" >&2
    exit 0
fi

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

iconutil -c iconset -o "$WORK/AppIcon.iconset" "$ICON_DIR/AppIcon.icns"
SET="$WORK/Assets.xcassets/AppIcon.appiconset"
mkdir -p "$SET"
cp "$WORK/AppIcon.iconset/"*.png "$SET/"
echo '{"info":{"version":1,"author":"xcode"}}' > "$WORK/Assets.xcassets/Contents.json"

entries=""
for size in 16 32 128 256 512; do
    for scale in 1 2; do
        if [ "$scale" = 1 ]; then f="icon_${size}x${size}.png"; else f="icon_${size}x${size}@2x.png"; fi
        entries+="{\"idiom\":\"mac\",\"size\":\"${size}x${size}\",\"scale\":\"${scale}x\",\"filename\":\"$f\"},"
    done
done
echo "{\"images\":[${entries%,}],\"info\":{\"version\":1,\"author\":\"xcode\"}}" > "$SET/Contents.json"

xcrun actool "$WORK/Assets.xcassets" --compile "$RES_DIR" --platform macosx \
    --minimum-deployment-target 13.0 --app-icon AppIcon \
    --output-partial-info-plist "$WORK/partial.plist" >/dev/null
[ -f "$RES_DIR/Assets.car" ] && echo ok
