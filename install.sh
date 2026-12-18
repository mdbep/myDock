#!/bin/bash
# Builds myDock and installs it in the Applications folder.
#
#   ./install.sh              builds, installs to /Applications and opens myDock
#   ./install.sh --no-open    same, without opening it
#   MYDOCK_DEST="$HOME/Applications" ./install.sh   installs to another folder
#
# It also updates: run it again after `git pull`.
# Your configuration and the permissions you granted are kept.
set -euo pipefail
cd "$(dirname "$0")"

DEST="${MYDOCK_DEST:-/Applications}"
OPEN=1
for arg in "$@"; do
    case "$arg" in
        --no-open) OPEN=0 ;;
        -h|--help) sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "Unknown option: $arg" >&2; exit 2 ;;
    esac
done

fail() { echo "✗ $1" >&2; exit 1; }

# ── Requirements ─────────────────────────────────────────────────────────────
[ "$(uname -s)" = "Darwin" ] || fail "myDock only runs on macOS."

MACOS="$(sw_vers -productVersion)"
if [ "${MACOS%%.*}" -lt 26 ]; then
    fail "myDock needs macOS 26 or later (this Mac has macOS $MACOS)."
fi

if ! xcode-select -p >/dev/null 2>&1 || ! command -v swift >/dev/null 2>&1; then
    echo "✗ Apple's developer tools are missing." >&2
    echo "  Install them with:  xcode-select --install" >&2
    echo "  (or install Xcode 26 from the App Store) and run ./install.sh again" >&2
    exit 1
fi

SWIFT="$(swift --version 2>&1 | sed -n 's/.*Swift version \([0-9]*\.[0-9]*\).*/\1/p' | head -1)"
SWIFT_MAJOR="${SWIFT%%.*}"
SWIFT_MINOR="${SWIFT##*.}"
if [ -z "$SWIFT" ] || [ "$SWIFT_MAJOR" -lt 6 ] || { [ "$SWIFT_MAJOR" -eq 6 ] && [ "$SWIFT_MINOR" -lt 2 ]; }; then
    fail "myDock needs Swift 6.2 or later (Xcode 26). Version found: ${SWIFT:-unknown}."
fi

# ── Build ────────────────────────────────────────────────────────────────────
./build.sh
[ -x "build/myDock.app/Contents/MacOS/myDock" ] || fail "The build failed. Run 'swift build -c release' to see the errors."

# ── Install ──────────────────────────────────────────────────────────────────
mkdir -p "$DEST" 2>/dev/null || true
[ -w "$DEST" ] || fail "Cannot write to $DEST. Try: MYDOCK_DEST=\"\$HOME/Applications\" ./install.sh"

TARGET="$DEST/myDock.app"
if pgrep -f "$TARGET/Contents/MacOS/myDock" >/dev/null 2>&1; then
    echo "▸ Quitting the running myDock"
    pkill -f "$TARGET/Contents/MacOS/myDock" || true
    for _ in 1 2 3 4 5 6 7 8 9 10; do
        pgrep -f "$TARGET/Contents/MacOS/myDock" >/dev/null 2>&1 || break
        sleep 0.3
    done
fi

echo "▸ Installing to $TARGET"
rm -rf "$TARGET"
ditto "build/myDock.app" "$TARGET"

echo "✓ myDock installed at $TARGET"
if [ "$OPEN" = "1" ]; then
    open "$TARGET"
    echo "  Look for it in the menu bar (a Dock icon) to open the settings or quit."
fi
