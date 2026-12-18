#!/bin/bash
# Compila myDock y lo instala en la carpeta Aplicaciones.
#
#   ./install.sh              compila, instala en /Applications y abre myDock
#   ./install.sh --no-open    lo mismo, sin abrirlo
#   MYDOCK_DEST="$HOME/Applications" ./install.sh   instala en otra carpeta
#
# También sirve para actualizar: vuelve a ejecutarlo después de `git pull`.
# Tu configuración y los permisos concedidos se conservan.
set -euo pipefail
cd "$(dirname "$0")"

DEST="${MYDOCK_DEST:-/Applications}"
OPEN=1
for arg in "$@"; do
    case "$arg" in
        --no-open) OPEN=0 ;;
        -h|--help) sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "Opción desconocida: $arg" >&2; exit 2 ;;
    esac
done

fail() { echo "✗ $1" >&2; exit 1; }

# ── Requisitos ───────────────────────────────────────────────────────────────
[ "$(uname -s)" = "Darwin" ] || fail "myDock solo funciona en macOS."

MACOS="$(sw_vers -productVersion)"
if [ "${MACOS%%.*}" -lt 26 ]; then
    fail "myDock necesita macOS 26 o posterior (este Mac tiene macOS $MACOS)."
fi

if ! xcode-select -p >/dev/null 2>&1 || ! command -v swift >/dev/null 2>&1; then
    echo "✗ Faltan las herramientas de desarrollo de Apple." >&2
    echo "  Instálalas con:  xcode-select --install" >&2
    echo "  (o instala Xcode 26 desde el App Store) y vuelve a ejecutar ./install.sh" >&2
    exit 1
fi

SWIFT="$(swift --version 2>&1 | sed -n 's/.*Swift version \([0-9]*\.[0-9]*\).*/\1/p' | head -1)"
SWIFT_MAJOR="${SWIFT%%.*}"
SWIFT_MINOR="${SWIFT##*.}"
if [ -z "$SWIFT" ] || [ "$SWIFT_MAJOR" -lt 6 ] || { [ "$SWIFT_MAJOR" -eq 6 ] && [ "$SWIFT_MINOR" -lt 2 ]; }; then
    fail "myDock necesita Swift 6.2 o posterior (Xcode 26). Versión encontrada: ${SWIFT:-desconocida}."
fi

# ── Compilar ─────────────────────────────────────────────────────────────────
./build.sh
[ -x "build/myDock.app/Contents/MacOS/myDock" ] || fail "La compilación ha fallado. Ejecuta 'swift build -c release' para ver los errores."

# ── Instalar ─────────────────────────────────────────────────────────────────
mkdir -p "$DEST" 2>/dev/null || true
[ -w "$DEST" ] || fail "No se puede escribir en $DEST. Prueba con: MYDOCK_DEST=\"\$HOME/Applications\" ./install.sh"

TARGET="$DEST/myDock.app"
if pgrep -f "$TARGET/Contents/MacOS/myDock" >/dev/null 2>&1; then
    echo "▸ Cerrando el myDock que está abierto"
    pkill -f "$TARGET/Contents/MacOS/myDock" || true
    for _ in 1 2 3 4 5 6 7 8 9 10; do
        pgrep -f "$TARGET/Contents/MacOS/myDock" >/dev/null 2>&1 || break
        sleep 0.3
    done
fi

echo "▸ Instalando en $TARGET"
rm -rf "$TARGET"
ditto "build/myDock.app" "$TARGET"

echo "✓ myDock instalado en $TARGET"
if [ "$OPEN" = "1" ]; then
    open "$TARGET"
    echo "  Búscalo en la barra de menús (icono de Dock) para abrir los ajustes o salir."
fi
