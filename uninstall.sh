#!/bin/bash
# Desinstala myDock y devuelve el Dock de macOS a como estaba.
#
#   ./uninstall.sh                quita la app, su configuración y sus permisos
#   ./uninstall.sh --keep-config  conserva tu configuración (por si vuelves a instalarlo)
#
# Antes de borrar nada enseña la lista y pide confirmación. Con --yes no pregunta.
set -euo pipefail

BUNDLE_ID="app.mydock.myDock"
KEEP_CONFIG=0
ASSUME_YES=0
for arg in "$@"; do
    case "$arg" in
        --keep-config) KEEP_CONFIG=1 ;;
        -y|--yes) ASSUME_YES=1 ;;
        -h|--help) sed -n '2,7p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "Opción desconocida: $arg" >&2; exit 2 ;;
    esac
done

APPS=()
for candidate in "${MYDOCK_DEST:-/Applications}/myDock.app" "/Applications/myDock.app" "$HOME/Applications/myDock.app"; do
    if [ -d "$candidate" ]; then
        case " ${APPS[*]-} " in *" $candidate "*) ;; *) APPS+=("$candidate") ;; esac
    fi
done
CONFIG_DIR="$HOME/Library/Application Support/myDock"

echo "Se va a quitar:"
for app in "${APPS[@]-}"; do [ -n "$app" ] && echo "  • $app"; done
if [ "$KEEP_CONFIG" = "0" ]; then
    [ -d "$CONFIG_DIR" ] && echo "  • $CONFIG_DIR (tu Dock: apps, widgets y ajustes)"
    echo "  • Las preferencias de $BUNDLE_ID"
fi
echo "  • Los permisos concedidos a myDock (Grabación de pantalla, Accesibilidad, Calendario, Automatización)"
echo "Y el Dock de macOS vuelve a mostrarse como antes."

if [ "$ASSUME_YES" = "0" ]; then
    printf "¿Continuar? [s/N] "
    read -r answer
    case "$answer" in s|S|si|sí|Si|Sí|y|Y|yes) ;; *) echo "Cancelado."; exit 0 ;; esac
fi

# 1. Cerrar myDock. Al salir ordenadamente, él mismo restaura el Dock de macOS.
if pgrep -x myDock >/dev/null 2>&1; then
    echo "▸ Cerrando myDock"
    pkill -x myDock || true
    for _ in 1 2 3 4 5 6 7 8 9 10; do
        pgrep -x myDock >/dev/null 2>&1 || break
        sleep 0.3
    done
fi

# 2. Si aun así el Dock de macOS sigue escondido por myDock (por ejemplo, tras un cierre forzoso),
#    se restauran los valores que myDock guardó antes de tocarlos.
PREFS="$(defaults export "$BUNDLE_ID" - 2>/dev/null || true)"
if [ -n "$PREFS" ] && printf '%s' "$PREFS" | plutil -extract systemDockBackup xml1 -o /dev/null - 2>/dev/null; then
    echo "▸ Restaurando el Dock de macOS"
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

# 3. Permisos.
tccutil reset All "$BUNDLE_ID" >/dev/null 2>&1 || true

# 4. La app.
for app in "${APPS[@]-}"; do
    [ -n "$app" ] || continue
    echo "▸ Quitando $app"
    rm -rf "$app"
done

# 5. Configuración y preferencias.
if [ "$KEEP_CONFIG" = "0" ]; then
    rm -rf "$CONFIG_DIR"
    defaults delete "$BUNDLE_ID" >/dev/null 2>&1 || true
fi

echo "✓ myDock desinstalado."
echo "  Si lo tenías en «Abrir al iniciar sesión», macOS puede seguir listándolo en"
echo "  Ajustes del Sistema → General → Ítems de inicio y extensiones: quítalo ahí con «−»."
