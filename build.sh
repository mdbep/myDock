#!/bin/bash
# Builds myDock and assembles build/myDock.app.
#   ./build.sh          builds and packages
#   ./build.sh --run    also opens it
#   MYDOCK_SIGN_ID="…" ./build.sh   signs with your certificate (keeps permissions across builds)
#
# Icon: if Resources/AppIcon.png (1024×1024) exists, it is used;
# otherwise it is drawn with Scripts/make_icon.swift.
set -euo pipefail
cd "$(dirname "$0")"

APP="build/myDock.app"
ICON_PNG="Resources/AppIcon.png"

echo "▸ Building…"
swift build -c release 2>&1 | grep -E "error|warning: unre|Compiling|Build" || true
BIN="$(swift build -c release --show-bin-path)/myDock"

echo "▸ Assembling $APP"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/myDock"
cp Resources/Info.plist "$APP/Contents/Info.plist"

echo "▸ Icon"
WORK="$(mktemp -d)"
if [ -f "$ICON_PNG" ]; then
    cp "$ICON_PNG" "$WORK/icon.png"
else
    swift Scripts/make_icon.swift "$WORK/icon.png" >/dev/null
fi
SET="$WORK/AppIcon.iconset"
mkdir -p "$SET"
for size in 16 32 128 256 512; do
    sips -z $size $size "$WORK/icon.png" --out "$SET/icon_${size}x${size}.png" >/dev/null
    sips -z $((size * 2)) $((size * 2)) "$WORK/icon.png" --out "$SET/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$SET" -o "$APP/Contents/Resources/AppIcon.icns"
rm -rf "$WORK"

# With a plain local (ad hoc) signature macOS treats every build as a different app and forgets
# the permissions granted (Screen Recording, Accessibility, Calendar). To keep them:
#   MYDOCK_SIGN_ID="Apple Development: Your Name (XXXXXXXXXX)" ./build.sh
#
# Without a certificate, the local signature declares the app's identifier as its requirement
# instead of the hash of each build, which is what macOS stores next to each permission: a
# permission granted once still applies after rebuilding. The trade-off is that, on this Mac, any
# program signed with that same identifier would meet the requirement. MYDOCK_STRICT_SIGN=1 goes
# back to the plain local signature (one permission per build). Builds meant for distribution are
# signed with Developer ID.
SIGN_ID="${MYDOCK_SIGN_ID:--}"
if [ "$SIGN_ID" != "-" ]; then
  echo "▸ Signing with $SIGN_ID"
  codesign --force --sign "$SIGN_ID" "$APP" >/dev/null 2>&1
elif [ "${MYDOCK_STRICT_SIGN:-0}" = "1" ]; then
  echo "▸ Signing (local signature, one permission per build)"
  codesign --force --sign - "$APP" >/dev/null 2>&1
else
  echo "▸ Signing (local signature, permissions tied to app.mydock.myDock)"
  codesign --force --sign - -r='designated => identifier "app.mydock.myDock"' "$APP" >/dev/null 2>&1
fi

echo "✓ Done: $APP"
if [ "${1:-}" = "--run" ]; then
    open "$APP"
fi
