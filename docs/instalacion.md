# Instalación

Guía completa para instalar, actualizar y desinstalar myDock.

[← Volver al README](../README.md)

- [Requisitos](#requisitos)
- [Instalar](#instalar)
- [Primer arranque](#primer-arranque)
- [Actualizar](#actualizar)
- [Desinstalar](#desinstalar)
- [Instalación manual](#instalación-manual)
- [Si algo falla](#si-algo-falla)

## Requisitos

| Qué | Versión | Cómo comprobarlo |
| --- | --- | --- |
| macOS | 26 o posterior | Menú  → Acerca de este Mac, o `sw_vers -productVersion` |
| Herramientas de desarrollo de Apple | Swift 6.2 o posterior (Xcode 26) | `swift --version` |
| Git | Cualquiera (viene con las herramientas de Apple) | `git --version` |

myDock se distribuye como código fuente: se compila en tu Mac con una sola orden y tarda menos de un
minuto. No hay nada más que instalar: no usa Homebrew ni dependencias externas.

Si no tienes las herramientas de Apple, instálalas con:

```bash
xcode-select --install
```

Se abre una ventana de macOS que las descarga (unos minutos). Si ya tienes Xcode 26, no hace falta.

## Instalar

Abre la app **Terminal** y ejecuta estas tres órdenes, una detrás de otra:

```bash
git clone https://github.com/mdbep/myDock.git
```

```bash
cd myDock
```

```bash
./install.sh
```

`install.sh` comprueba los requisitos, compila myDock, lo copia a `/Applications/myDock.app` y lo
abre. Cuando termina verás:

```
✓ myDock instalado en /Applications/myDock.app
```

Opciones:

| Orden | Efecto |
| --- | --- |
| `./install.sh` | Compila, instala en `/Applications` y abre myDock |
| `./install.sh --no-open` | Lo mismo, sin abrirlo |
| `MYDOCK_DEST="$HOME/Applications" ./install.sh` | Instala en otra carpeta (por ejemplo, si no puedes escribir en `/Applications`) |

Como la app se compila en tu propio Mac, macOS no la bloquea con el aviso de «desarrollador no
identificado» que sale al descargar apps sin notarizar.

## Primer arranque

1. **Bienvenida.** myDock importa las apps y carpetas que tienes en el Dock de macOS y añade tres
   widgets de ejemplo (Reloj, Reproduciendo y Cripto). Tu Dock de macOS no se modifica.

   <img src="images/bienvenida.png" width="300" alt="Ventana de bienvenida de myDock">

2. **Ocultar el Dock de macOS** (opcional). Puedes activarlo en la bienvenida o más tarde en
   Ajustes → Comportamiento. myDock ocupa entonces su sitio, y el Dock de macOS vuelve solo al
   salir de myDock.

3. **Dónde está.** myDock no tiene icono en el Dock ni ventana principal: vive en la **barra de
   menús**, con un icono de Dock. Desde ahí se abren los ajustes y se sale.

4. **Permisos** (opcionales; myDock los pide solo cuando usas la función que los necesita):

   | Permiso | Para qué | Dónde se concede |
   | --- | --- | --- |
   | Grabación de pantalla | Miniaturas en las vistas previas de ventanas | Ajustes del Sistema → Privacidad y seguridad → Grabación de pantalla y audio del sistema |
   | Accesibilidad | Reservar el sitio del Dock y cerrar ventanas desde las vistas previas | Ajustes del Sistema → Privacidad y seguridad → Accesibilidad |
   | Calendario | Widget Agenda | macOS lo pregunta al conectar el widget |
   | Automatización | Controlar Spotify y Música desde el widget, y vaciar la papelera | macOS lo pregunta la primera vez |

   Tras conceder Grabación de pantalla o Accesibilidad, macOS puede pedirte que cierres y vuelvas a
   abrir myDock. Hay más detalle en [Permisos y privacidad](permisos-y-privacidad.md).

5. **Abrir al iniciar sesión.** Actívalo en Ajustes → Comportamiento → «Abrir myDock al iniciar
   sesión».

## Actualizar

Desde la carpeta donde clonaste el repositorio:

```bash
git pull
```

```bash
./install.sh
```

El instalador cierra el myDock abierto, sustituye la app y la vuelve a abrir. Se conservan tu
configuración (`~/Library/Application Support/myDock`) y los permisos concedidos: no hay que
volver a darlos.

## Desinstalar

Desde la carpeta del repositorio:

```bash
./uninstall.sh
```

Enseña lo que va a quitar y pide confirmación. Hace esto, por orden:

1. Cierra myDock (al salir, myDock devuelve el Dock de macOS a como estaba).
2. Si el Dock de macOS siguiera oculto, restaura los valores que myDock guardó antes de tocarlos.
3. Retira los permisos concedidos a myDock.
4. Borra `myDock.app`.
5. Borra tu configuración y las preferencias de la app.

| Orden | Efecto |
| --- | --- |
| `./uninstall.sh` | Lo quita todo, preguntando antes |
| `./uninstall.sh --keep-config` | Conserva tu configuración, por si vuelves a instalarlo |
| `./uninstall.sh --yes` | No pregunta |

Si tenías activado «Abrir myDock al iniciar sesión», macOS puede seguir listándolo en Ajustes del
Sistema → General → Ítems de inicio y extensiones: quítalo ahí con «−».

<details>
<summary>Desinstalar a mano, sin el script</summary>

1. Sal de myDock desde su icono de la barra de menús → **Salir de myDock**. Esto devuelve el Dock
   de macOS a como estaba.
2. Borra la app:

   ```bash
   rm -rf /Applications/myDock.app
   ```

3. Borra la configuración y las preferencias:

   ```bash
   rm -rf ~/Library/Application\ Support/myDock
   ```

   ```bash
   defaults delete app.mydock.myDock
   ```

4. Retira los permisos:

   ```bash
   tccutil reset All app.mydock.myDock
   ```

</details>

### Si el Dock de macOS no vuelve

myDock oculta el Dock de macOS activando su ocultación automática con una espera muy larga, y lo
deshace al salir. Si myDock se cerró de golpe (un cuelgue, un apagón) y el Dock de macOS no
aparece, vuelve a abrir myDock y sal desde su menú, o restáuralo a mano:

```bash
defaults delete com.apple.dock autohide-delay
```

```bash
defaults write com.apple.dock autohide -bool false
```

```bash
killall Dock
```

(Si tú usabas la ocultación automática del Dock de macOS, cambia `false` por `true`.)

## Instalación manual

Si prefieres no usar `install.sh`:

```bash
git clone https://github.com/mdbep/myDock.git
```

```bash
cd myDock
```

```bash
./build.sh
```

Esto deja la app en `build/myDock.app`. Arrástrala a la carpeta Aplicaciones y ábrela.
`./build.sh --run` la compila y la abre directamente desde `build/`, sin instalarla.

## Si algo falla

| Síntoma | Causa y solución |
| --- | --- |
| `xcode-select: error: tool 'swift' requires Xcode` o `swift: command not found` | Faltan las herramientas de Apple: `xcode-select --install` |
| `myDock necesita macOS 26 o posterior` | myDock usa el cristal líquido de macOS 26 y no funciona en versiones anteriores |
| `myDock necesita Swift 6.2 o posterior` | Actualiza Xcode o las herramientas de línea de comandos (Ajustes del Sistema → General → Actualización de software) |
| `error: … no such module` o errores del SDK al compilar con solo las herramientas de línea de comandos | Instala Xcode 26 desde el App Store, ábrelo una vez y ejecuta `sudo xcode-select -s /Applications/Xcode.app` |
| `No se puede escribir en /Applications` | `MYDOCK_DEST="$HOME/Applications" ./install.sh` |
| `permission denied: ./install.sh` | `chmod +x install.sh build.sh uninstall.sh` |
| La app se abre pero no veo nada | Mira el borde inferior de la pantalla y el icono de Dock de la barra de menús. Si tienes la ocultación automática de myDock activada, lleva el cursor al borde inferior |
| Veo dos Docks | Activa Ajustes → Comportamiento → «Ocultar el Dock de macOS» |

Más casos en [Solución de problemas](solucion-de-problemas.md).
