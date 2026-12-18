# Desarrollo

Cómo está hecho myDock, cómo compilarlo y cómo probar cambios sin tocar tu Dock.

[← Volver al README](../README.md)

## Requisitos

- macOS 26 o posterior.
- Swift 6.2 o posterior: Xcode 26 o sus herramientas de línea de comandos.

myDock es un paquete de Swift sin dependencias externas. No hay proyecto de Xcode: se compila con
`swift build` y `build.sh` monta el `.app`.

## Compilar

```bash
./build.sh --run
```

`build.sh` hace cuatro cosas:

1. `swift build -c release`.
2. Monta `build/myDock.app` con el binario y `Resources/Info.plist`.
3. Genera el icono (`AppIcon.icns`) a partir de `Resources/AppIcon.png` si existe o, si no, lo dibuja
   con `Scripts/make_icon.swift`.
4. Firma la app en local (ver [Firma y permisos](#firma-y-permisos)).

Para instalar lo compilado en Aplicaciones, `./install.sh` (compila, sustituye la app instalada y la
abre).

También puedes abrir la carpeta en Xcode (`xed .`) para editar con autocompletado, pero la app que
se usa es la que monta `build.sh`: ejecutar el binario suelto desde Xcode no tiene `Info.plist`, y
sin él faltan el identificador, los textos de permisos y el modo sin icono en el Dock.

## Estructura

| Carpeta | Contenido |
| --- | --- |
| `Sources/myDock/App` | Arranque, modelos (`Models.swift`), configuración (`DockStore.swift`), lectura y ocultación del Dock de macOS (`SystemDock.swift`), utilidades de prueba (`Debug.swift`) |
| `Sources/myDock/Dock` | Panel flotante, disposición y magnificación, teselas, arrastrar y soltar, carpetas, vistas previas de ventanas, cristal |
| `Sources/myDock/Widgets` | Los 22 widgets y sus paneles de detalle |
| `Sources/myDock/Services` | Datos: precios, tiempo, música, sistema, calendario, sonido, ventanas, escritorios, uso de Claude |
| `Sources/myDock/Settings` | Ventana de ajustes, galería de widgets y bienvenida |
| `Resources` | `Info.plist` (y, si lo añades, `AppIcon.png`) |
| `Scripts` | `make_icon.swift`, que dibuja el icono por código |

La configuración del usuario vive en `~/Library/Application Support/myDock/config.json`.

## Probar sin tocar tu Dock

`myDock --snapshot salida.png` abre un Dock de pruebas, hace una captura y sale. En ese modo no se
guarda ningún cambio de configuración ni se toca el Dock de macOS.

```bash
BIN=build/myDock.app/Contents/MacOS/myDock

# El Dock tal cual, subido 110 pt para no taparse con el myDock que ya tengas abierto
$BIN --snapshot /tmp/dock.png --lift 110

# Solo unos widgets, con el cursor al 30 % del ancho
$BIN --snapshot /tmp/widgets.png --lift 110 --only --add clock:2,weather:3,crypto:4 --hover 0.3

# Un tema, con una canción simulada
$BIN --snapshot /tmp/tema.png --lift 110 --theme aurora --fake-music

# La ventana de ajustes, en la pestaña Widgets
$BIN --snapshot /tmp/ajustes.png --show settings:widgets
```

Opciones más usadas:

| Opción | Efecto |
| --- | --- |
| `--only` | Vacía el Dock de pruebas (sin apps, Finder ni papelera) |
| `--add tipo:tamaño,…` | Añade widgets. El tipo es el de `WidgetKind` (`clock`, `weather`, `crypto`…) y el tamaño, de 1 a 4 |
| `--folder ruta` | Añade una carpeta |
| `--theme native\|night\|frost\|aurora\|sunset\|mint` | Aplica un tema |
| `--style vivid\|glass`, `--tint blue`, `--clear`, `--regular`, `--native` | Estilo de widgets, tinte y material |
| `--size 60`, `--spacing 4`, `--align left`, `--round 0.5` | Tamaño, separación, posición y esquinas |
| `--hover 0.4` | Simula el cursor al 40 % del ancho del Dock |
| `--show tile:3` | Hace clic en la tesela 3 (abre su panel o su carpeta) |
| `--show settings:appearance\|widgets\|behavior\|about`, `--show onboarding` | Abre una ventana y captura solo esa ventana |
| `--click 10`, `--drag 3:7`, `--dragout 4` | Clic, arrastre y arrastre hacia fuera sintéticos |
| `--fake-music` | Simula una canción sonando |
| `--lift 80` | Sube el Dock de pruebas |
| `--wait 4` | Segundos antes de capturar |
| `--frames 5` | Varias capturas separadas un segundo |

La lista completa está al principio de [`Sources/myDock/App/Debug.swift`](../Sources/myDock/App/Debug.swift).
`MYDOCK_LOG=/ruta/archivo.log` activa un registro de diagnóstico.

> [!NOTE]
> La captura necesita el permiso **Grabación de pantalla** para el programa desde el que lanzas el
> binario (Terminal, tu editor…), no para myDock.

## Firma y permisos

macOS guarda cada permiso junto al requisito de firma de la app. Con una firma local corriente
(«ad hoc») ese requisito es el hash de la compilación, así que al recompilar el permiso deja de
valer aunque en Ajustes del Sistema siga apareciendo activado.

Por eso `build.sh` firma en local declarando como requisito el identificador `app.mydock.myDock`:
el permiso se concede una vez y sigue valiendo al recompilar. A cambio, en ese Mac cualquier
programa firmado con el mismo identificador cumpliría el requisito.

| Variable | Efecto |
| --- | --- |
| *(ninguna)* | Firma local con requisito por identificador. Los permisos sobreviven a las recompilaciones |
| `MYDOCK_STRICT_SIGN=1 ./build.sh` | Firma local corriente: un permiso por compilación |
| `MYDOCK_SIGN_ID="Apple Development: Tu Nombre (XXXXXXXXXX)" ./build.sh` | Firma con tu certificado |

Una app firmada en local no pasa Gatekeeper en otro Mac si se descarga ya compilada: para repartir
binarios hace falta firmar con un certificado Developer ID y notarizar. Compilarla en el propio Mac
(lo que hace `install.sh`) no tiene ese problema.

## Interfaces internas de macOS

Varias funciones dependen de interfaces que Apple no documenta y que podrían cambiar en una versión
futura. Todas se comprueban al arrancar y tienen alternativa:

| Función | Interfaz | Si falta |
| --- | --- | --- |
| Material «Nativo» del fondo | Variante de cristal del Dock de `NSGlassEffectView` | Se usa el cristal transparente público |
| Cristal fijo en claro u oscuro | `_adaptiveAppearance` | El cristal se adapta a lo que tiene detrás |
| Fondo del cristal siempre al día | `windowServerAware` en la capa que captura el fondo, más un refresco periódico (`LiveGlass.swift`) | El fondo puede quedarse con una imagen antigua hasta que la ventana cambia |
| Saber si el escritorio activo está a pantalla completa | `SLSCopyManagedDisplaySpaces` | myDock no se esconde a pantalla completa |
| Saltar a una ventana concreta | `_AXUIElementGetWindow` y, sin Accesibilidad, `_SLPSSetFrontProcessWithOptions` | Se activa la app sin elegir ventana |
| Globos de avisos | `_LSCopyApplicationInformationItem` de LaunchServices | No se muestran |
| Icono de la papelera (llena o vacía) | Las imágenes que trae `Dock.app` | Se usa el icono estándar de AppKit |

Sobre el cristal: desde macOS 26.2, el de una ventana a nivel de Dock se queda en pantalla con una
imagen antigua de lo que tiene detrás hasta que la ventana cambia. Las capturas de pantalla no lo
muestran, porque recomponen la imagen. `LiveGlass.swift` lo corrige y la opción «Actualizar el
fondo en tiempo real» controla el refresco.

## Cambiar el icono

Guarda una imagen PNG de 1024×1024 como `Resources/AppIcon.png` y vuelve a ejecutar `./build.sh`.
Si ese archivo no existe, el icono se dibuja con `Scripts/make_icon.swift`.

## Las capturas del README

Las imágenes de `docs/images` se hicieron con `--snapshot` sobre un Dock de demostración (apps de
Apple y un fondo degradado), para que no aparezca nada personal. Si cambias la interfaz, repite las
que toquen con las órdenes de [Probar sin tocar tu Dock](#probar-sin-tocar-tu-dock).
