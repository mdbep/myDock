#!/bin/bash
# Uninstalls myDock and puts the macOS Dock back as it was.
#
#   ./uninstall.sh                removes the app, its configuration and its permissions
#   ./uninstall.sh --keep-config  keeps your configuration (in case you install it again)
#
# Before deleting anything it shows the list and asks for confirmation. With --yes it does not ask.
set -euo pipefail

BUNDLE_ID="app.mydock.myDock"
KEEP_CONFIG=0
ASSUME_YES=0
for arg in "$@"; do
    case "$arg" in
        --keep-config) KEEP_CONFIG=1 ;;
        -y|--yes) ASSUME_YES=1 ;;
        -h|--help) sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "Unknown option: $arg" >&2; exit 2 ;;
    esac
done

APPS=()
for candidate in "${MYDOCK_DEST:-/Applications}/myDock.app" "/Applications/myDock.app" "$HOME/Applications/myDock.app"; do
    if [ -d "$candidate" ]; then
        case " ${APPS[*]-} " in *" $candidate "*) ;; *) APPS+=("$candidate") ;; esac
    fi
done
CONFIG_DIR="$HOME/Library/Application Support/myDock"

echo "This will remove:"
for app in "${APPS[@]-}"; do [ -n "$app" ] && echo "  • $app"; done
if [ "$KEEP_CONFIG" = "0" ]; then
    [ -d "$CONFIG_DIR" ] && echo "  • $CONFIG_DIR (your Dock: apps, widgets and settings)"
    echo "  • The preferences of $BUNDLE_ID"
fi
echo "  • The permissions granted to myDock (Screen Recording, Accessibility, Calendar, Automation)"
echo "And the macOS Dock will show again as before."

if [ "$ASSUME_YES" = "0" ]; then
    printf "Continue? [y/N] "
    read -r answer
    case "$answer" in y|Y|yes|Yes|YES) ;; *) echo "Cancelled."; exit 0 ;; esac
fi

# 1. Quit myDock. On a clean quit it restores the macOS Dock itself.
if pgrep -x myDock >/dev/null 2>&1; then
    echo "▸ Quitting myDock"
    pkill -x myDock || true
    for _ in 1 2 3 4 5 6 7 8 9 10; do
        pgrep -x myDock >/dev/null 2>&1 || break
        sleep 0.3
    done
fi

# 2. If the macOS Dock is still hidden by myDock (for example, after a force quit), restore the
#    values myDock saved before touching them.
PREFS="$(defaults export "$BUNDLE_ID" - 2>/dev/null || true)"
if [ -n "$PREFS" ] && printf '%s' "$PREFS" | plutil -extract systemDockBackup xml1 -o /dev/null - 2>/dev/null; then
    echo "▸ Restoring the macOS Dock"
    OLD_HIDE="$(printf '%s' "$PREFS" | plutil -extract systemDockBackup.autohide raw -o - - 2>/dev/null || true)"
    OLD_DELAY="$(printf '%s' "$PREFS" | plutil -extract systemDockBackup.autohide-delay raw -o - - 2>/dev/null || true)"
    case "$OLD_HIDE" in
        true|1) defaults write com.apple.dock autohide -bool true ;;
        *) defaults write com.apple.dock autohide -bool false ;;
    esac
    if [ -n "$OLD_DELAY" ]; then
        defaults write com.apple.dock autohide-delay -float "$OLD_DELAY"
    else
        defaults delete com.apple.dock autohide-delay 2>/dev/null || true
    fi
    defaults delete "$BUNDLE_ID" systemDockBackup 2>/dev/null || true
    killall Dock 2>/dev/null || true
fi

# 3. Permissions.
tccutil reset All "$BUNDLE_ID" >/dev/null 2>&1 || true

# 4. The app.
for app in "${APPS[@]-}"; do
    [ -n "$app" ] || continue
    echo "▸ Removing $app"
    rm -rf "$app"
done

# 5. Configuration and preferences.
if [ "$KEEP_CONFIG" = "0" ]; then
    rm -rf "$CONFIG_DIR"
    defaults delete "$BUNDLE_ID" >/dev/null 2>&1 || true
fi

echo "✓ myDock uninstalled."
echo "  If you had \"open at login\" turned on, macOS may still list it in"
echo "  System Settings → General → Login Items & Extensions: remove it there with \"−\"."
