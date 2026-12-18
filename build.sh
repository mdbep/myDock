#!/bin/bash
# Compila myDock y monta build/myDock.app.
#   ./build.sh          compila y empaqueta
#   ./build.sh --run    además lo abre
#   MYDOCK_SIGN_ID="…" ./build.sh   firma con tu certificado (conserva los permisos entre compilaciones)
#
# Icono: si existe Resources/AppIcon.png (1024×1024) se usa ese;
# si no, se dibuja con Scripts/make_icon.swift.
set -euo pipefail
cd "$(dirname "$0")"

APP="build/myDock.app"
ICON_PNG="Resources/AppIcon.png"

echo "▸ Compilando…"
swift build -c release 2>&1 | grep -E "error|warning: unre|Compiling|Build" || true
BIN="$(swift build -c release --show-bin-path)/myDock"

echo "▸ Montando $APP"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/myDock"
cp Resources/Info.plist "$APP/Contents/Info.plist"

echo "▸ Icono"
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

# Con la firma local (ad hoc) macOS trata cada compilación como una app distinta y olvida los
# permisos concedidos (Grabación de pantalla, Accesibilidad, Calendario). Para conservarlos:
#   MYDOCK_SIGN_ID="Apple Development: Tu Nombre (XXXXXXXXXX)" ./build.sh
#
# Sin certificado, la firma local declara como requisito el identificador de la app en vez del
# hash de cada compilación, que es lo que macOS guarda junto a cada permiso: así un permiso
# concedido sigue valiendo al recompilar. A cambio, en este Mac cualquier programa firmado con
# ese mismo identificador cumpliría el requisito. MYDOCK_STRICT_SIGN=1 vuelve a la firma local
# normal (un permiso por compilación). Las versiones que se distribuyan van con Developer ID.
SIGN_ID="${MYDOCK_SIGN_ID:--}"
if [ "$SIGN_ID" != "-" ]; then
  echo "▸ Firmando con $SIGN_ID"
  codesign --force --sign "$SIGN_ID" "$APP" >/dev/null 2>&1
elif [ "${MYDOCK_STRICT_SIGN:-0}" = "1" ]; then
  echo "▸ Firmando (firma local, un permiso por compilación)"
  codesign --force --sign - "$APP" >/dev/null 2>&1
else
  echo "▸ Firmando (firma local, permisos ligados a app.mydock.myDock)"
  codesign --force --sign - -r='designated => identifier "app.mydock.myDock"' "$APP" >/dev/null 2>&1
fi

echo "✓ Listo: $APP"
if [ "${1:-}" = "--run" ]; then
    open "$APP"
fi
