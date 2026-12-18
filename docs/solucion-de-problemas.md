# Solución de problemas

Los fallos más frecuentes y cómo arreglarlos. Si el tuyo no está, abre un aviso en
[Issues](https://github.com/mdbep/myDock/issues).

[← Volver al README](../README.md)

- [Instalación](#instalación)
- [El Dock](#el-dock)
- [El Dock de macOS no vuelve](#el-dock-de-macos-no-vuelve)
- [Permisos](#permisos)
- [Ventanas](#ventanas)
- [Widgets](#widgets)
- [Empezar de cero](#empezar-de-cero)
- [Sacar un registro](#sacar-un-registro)

## Instalación

Los errores de `install.sh` y de compilación están en
[Instalación → Si algo falla](instalacion.md#si-algo-falla).

## El Dock

### No veo myDock

- Comprueba que está abierto: busca su icono (un Dock) en la barra de menús. Si no está, ábrelo
  desde la carpeta Aplicaciones.
- Si tienes activada la ocultación automática, lleva el cursor al borde inferior de la pantalla.
- Con una app a pantalla completa, myDock se esconde: deja el cursor un momento en el borde
  inferior.
- Con varias pantallas, puede estar en otra. Deja el cursor un momento en el borde inferior de la
  pantalla donde lo quieres, o fíjalo en Ajustes → Comportamiento → Pantalla.

### Veo dos Docks

El de macOS sigue visible. Actívalo en Ajustes → Comportamiento → **Ocultar el Dock de macOS**.

### El fondo de cristal se queda con una imagen antigua

Desde macOS 26.2, el cristal de una ventana quieta no se actualiza solo. Activa Ajustes →
Apariencia → Fondo → **Actualizar el fondo en tiempo real**. Si ya está activado y sigue pasando,
abre un aviso describiendo lo que ves: las capturas de pantalla no muestran este fallo, porque
recomponen la imagen.

### El Dock no cabe y los iconos se encogen

Cuando el Dock no cabe en la pantalla, myDock reduce el tamaño de los iconos. Quita elementos,
reduce el ancho de algún widget (clic derecho → **Tamaño**) o baja la separación en Ajustes →
Apariencia.

### myDock gasta más de lo que esperaba

El refresco del cristal es lo que más pesa. Desactiva **Actualizar el fondo en tiempo real** y
quita los widgets que se redibujan cada segundo (Reloj con segundos o analógico) o cada dos
(Sistema, Red, Batería).

### No se abre al iniciar sesión

La opción **Abrir myDock al iniciar sesión** necesita que la app esté en la carpeta Aplicaciones.
Si la moviste, desactívala y vuelve a activarla. Comprueba también Ajustes del Sistema → General →
Ítems de inicio y extensiones.

## El Dock de macOS no vuelve

myDock oculta el Dock de macOS activando su ocultación automática con una espera muy larga, y lo
deshace al salir. Si myDock se cerró de golpe (un cuelgue, un apagón, «Forzar salida»), puede
quedarse oculto.

**Lo más fácil:** abre myDock y sal desde su menú (**Salir de myDock**), o desactiva Ajustes →
Comportamiento → **Ocultar el Dock de macOS**.

**A mano**, desde Terminal:

```bash
defaults delete com.apple.dock autohide-delay
```

```bash
defaults write com.apple.dock autohide -bool false
```

```bash
killall Dock
```

```bash
defaults delete app.mydock.myDock systemDockBackup
```

Si tú usabas la ocultación automática del Dock de macOS, cambia `false` por `true` en la segunda
orden. La última borra la nota que myDock guarda para saber que fue él quien ocultó el Dock.

`./uninstall.sh` hace todo esto por ti.

## Permisos

### El permiso está activado en Ajustes del Sistema pero la función no va

El permiso quedó ligado a una compilación anterior. En Ajustes del Sistema → Privacidad y
seguridad, entra en el permiso (Grabación de pantalla o Accesibilidad), selecciona myDock, quítalo
con «−» y vuelve a concederlo desde myDock (Ajustes → Comportamiento → Ventanas → **Permitir…**).
Con Grabación de pantalla, además, cierra y vuelve a abrir myDock.

Si quieres empezar de cero con todos los permisos:

```bash
tccutil reset All app.mydock.myDock
```

### macOS me pide permisos otra vez después de actualizar

No debería: `build.sh` firma la app para que los permisos sigan valiendo al recompilar. Pasa si
compilaste con `MYDOCK_STRICT_SIGN=1` o cambiaste de certificado. Ver
[Desarrollo](desarrollo.md#firma-y-permisos).

## Ventanas

### No salen las vistas previas

- La app necesita **dos o más ventanas**. Con una sola no sale: el clic ya lleva a ella.
- Comprueba que está activado Ajustes → Comportamiento → Ventanas → **Vistas previas de ventanas**
  y que el permiso **Grabación de pantalla** aparece como concedido en esa misma pantalla.
- Si pulsaste **Ahora no** en la tarjeta de permiso, desactiva y vuelve a activar la opción para
  que la tarjeta salga otra vez.

### Las ventanas maximizadas quedan detrás del Dock

Activa Ajustes → Comportamiento → Ventanas → **Reservar el sitio del Dock** y concede
**Accesibilidad**. Ten en cuenta que no actúa con la ocultación automática de myDock, solo en la
pantalla donde está el Dock, y que no toca las ventanas que colocas a mano.

### myDock no se esconde a pantalla completa

La detección usa una interfaz interna de macOS. Si falla en tu versión, myDock se queda visible:
abre un aviso indicando tu versión de macOS.

### No aparece el botón × en las vistas previas

Necesita el permiso **Accesibilidad**.

## Widgets

### Cripto, Bolsa o Divisas muestran «···» o no se actualizan

Comprueba la conexión y pulsa el widget para forzar la actualización. Los servicios gratuitos
limitan las peticiones: si CoinGecko no responde, los precios de las criptomonedas se piden a
Yahoo Finance y pueden tardar un momento en aparecer.

### El Tiempo muestra una ciudad que no es la mía

Sin ciudad elegida, myDock la deduce de la zona horaria del Mac, que suele ser la capital. Pulsa
el widget → **Cambiar de ciudad…**

### Reproduciendo no muestra nada o los botones no hacen nada

- Solo es compatible con **Spotify** y **Música** de Apple.
- Los botones necesitan el permiso de **Automatización**. Compruébalo en Ajustes del Sistema →
  Privacidad y seguridad → Automatización → myDock.

### La Agenda dice «Sin acceso al calendario»

Pulsa el widget → **Abrir Ajustes del Sistema** y activa myDock en Privacidad y seguridad →
Calendarios.

### Uso de Claude dice «Sin uso» o no encuentra Claude Code

Lee los registros de Claude Code de los últimos ocho días en `~/.claude/projects`. Si no has usado
Claude Code en ese Mac, no hay nada que sumar. Solo cuenta Claude Code, no la app ni la web de
Claude.

### El Portapapeles está vacío

Solo registra lo que copias mientras el widget está en el Dock, solo texto, y el historial se
borra al salir de myDock.

### La Acción rápida no lanza mi atajo

Comprueba que el atajo existe en la app Atajos y pruébalo con el botón **Probar** del panel (clic
derecho → **Configurar…**).

### El Sonido no deja cambiar el volumen

Algunas salidas de audio (ciertos monitores y dispositivos HDMI) no permiten ajustar el volumen
desde el Mac.

## Empezar de cero

Para volver al Dock inicial, sal de myDock y borra su configuración:

```bash
rm ~/Library/Application\ Support/myDock/config.json
```

Al abrirlo de nuevo, importa otra vez las apps del Dock de macOS y enseña la bienvenida. Si quieres
conservar tu Dock actual, antes exporta una copia en Ajustes → Comportamiento → Datos →
**Exportar…**

## Sacar un registro

Para adjuntar a un aviso. Sal de myDock y ábrelo así desde Terminal:

```bash
MYDOCK_LOG=/tmp/mydock.log /Applications/myDock.app/Contents/MacOS/myDock
```

Repite el fallo, sal de myDock y adjunta `/tmp/mydock.log`. Revísalo antes: puede incluir nombres
de tus apps.

> [!NOTE]
> Abierto desde Terminal, myDock usa los permisos de Terminal, no los suyos. Para probar funciones
> que dependen de permisos, ábrelo desde la carpeta Aplicaciones.
