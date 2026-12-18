# Permisos y privacidad

Qué permisos de macOS puede pedir myDock, para qué sirve cada uno, qué datos salen a la red y qué
guarda en tu Mac.

[← Volver al README](../README.md)

- [En resumen](#en-resumen)
- [Permisos](#permisos)
- [Qué sale a la red](#qué-sale-a-la-red)
- [Qué se guarda en tu Mac](#qué-se-guarda-en-tu-mac)
- [Cosas que conviene saber](#cosas-que-conviene-saber)

## En resumen

- myDock **funciona sin ningún permiso**. Cada uno se pide solo al usar la función que lo necesita.
- **No hay cuentas, claves, telemetría ni analítica.** Tampoco comprobación de actualizaciones.
- Los widgets de datos consultan **servicios públicos gratuitos**. Lo que envían es lo mínimo para
  responder: un símbolo, una ciudad o el nombre de una canción.
- **No usa tu ubicación.** La ciudad del tiempo se deduce de la zona horaria del Mac.
- Puedes comprobarlo todo: el código está en este repositorio.

## Permisos

| Permiso | Función que lo necesita | Sin él |
| --- | --- | --- |
| **Grabación de pantalla** | Vistas previas de ventanas (títulos y miniaturas) | No hay vistas previas. Todo lo demás funciona |
| **Accesibilidad** | Reservar el sitio del Dock · botón de cerrar en las vistas previas · ir a una ventana concreta con precisión | Las ventanas maximizadas quedan detrás del Dock y no hay botón de cerrar |
| **Calendario** | Widget Agenda | El widget invita a conectar el calendario |
| **Automatización** (Spotify, Música) | Botones de reproducción del widget Reproduciendo | El widget enseña lo que suena, pero los botones no actúan |
| **Automatización** (Finder) | **Vaciar papelera…** | La papelera no se vacía desde myDock |

myDock **no pide** permiso de ubicación, micrófono, cámara, contactos ni acceso total al disco.

### Cómo se conceden

- **Grabación de pantalla.** La primera vez que dejas el cursor sobre una app con varias ventanas,
  myDock lo explica en una tarjeta con el botón **Permitir…**. También en Ajustes de myDock →
  Comportamiento → Ventanas. En macOS: Ajustes del Sistema → Privacidad y seguridad → Grabación de
  pantalla y audio del sistema.
- **Accesibilidad.** Ajustes de myDock → Comportamiento → Ventanas → **Permitir…**. En macOS:
  Ajustes del Sistema → Privacidad y seguridad → Accesibilidad.
- **Calendario.** Pulsa el widget Agenda → **Conectar calendario**.
- **Automatización.** macOS pregunta la primera vez que usas los controles de música o vacías la
  papelera.

Tras conceder Grabación de pantalla o Accesibilidad, macOS puede pedirte que vuelvas a abrir
myDock.

### Para qué se usa cada uno, exactamente

- **Grabación de pantalla:** myDock hace capturas de las ventanas de la app sobre la que tienes el
  cursor para pintar las miniaturas. Se quedan en memoria mientras la tarjeta está abierta: no se
  guardan en disco ni salen del Mac.
- **Accesibilidad:** para cambiar el alto de las ventanas que llegan al borde inferior, para pulsar
  el botón de cerrar de una ventana y para traer al frente una ventana concreta. No lee el
  contenido de las ventanas ni lo que escribes.
- **Calendario:** lee los eventos de las próximas dos semanas. No los modifica ni los envía.
- **Automatización:** envía a Spotify y a Música las órdenes de reproducir, pausar, siguiente y
  anterior, y les pregunta qué suena. A Finder, la orden de vaciar la papelera.

### Si un permiso aparece activado pero no funciona

macOS guarda cada permiso ligado a la firma de la app. Si en Ajustes del Sistema myDock sale
activado pero la función no va, el permiso es de una compilación anterior: selecciónalo en la
lista, quítalo con «−» y concédelo otra vez. Con Grabación de pantalla, además, vuelve a abrir
myDock. La app lo avisa en la propia tarjeta de permiso.

Con el `build.sh` de este repositorio no debería pasar: firma la app de modo que el permiso siga
valiendo al recompilar. El detalle está en [Desarrollo](desarrollo.md#firma-y-permisos).

## Qué sale a la red

Todas las conexiones son HTTPS y ninguna lleva clave, cuenta ni identificador tuyo.

| Servicio | Lo usa | Qué se envía | Cada cuánto |
| --- | --- | --- | --- |
| `api.coingecko.com` | Cripto | La moneda, la divisa y lo que escribas en el buscador | Cada minuto |
| `query1.finance.yahoo.com` | Bolsa, Divisas y el precio de Cripto | El símbolo del valor o el par de monedas, y lo que escribas en el buscador | Cada minuto |
| `api.open-meteo.com` | Tiempo | Las coordenadas de la ciudad elegida | Cada 15 minutos |
| `geocoding-api.open-meteo.com` | Tiempo | El nombre de ciudad que busques. Si el widget aún no tiene ciudad, la de la zona horaria del Mac (por ejemplo, «Madrid») | Al buscar |
| `open.spotify.com` | Reproduciendo | El identificador de la canción de Spotify que suena, para pedir su carátula | Al cambiar de canción |
| `itunes.apple.com` | Reproduciendo | Artista y título de la canción, para buscar su carátula | Al cambiar de canción |

La imagen de la carátula se descarga de la dirección que devuelvan Spotify o Apple.

Como en cualquier conexión, esos servicios ven tu dirección IP. myDock no les envía nada más que
lo de la tabla.

### Cuándo se conecta

Un widget solo pide datos mientras está a la vista: en el Dock, en su panel o en la galería. Hay
tres casos que conviene conocer:

- **Recién instalado**, el Dock trae un widget Cripto (Bitcoin en euros), así que consulta
  CoinGecko y Yahoo Finance cada minuto hasta que lo quites.
- **Con Ajustes abierto**, la vista previa de Apariencia incluye un widget Cripto y la galería
  pinta los 22 widgets con sus valores por defecto. Mientras esas pantallas están abiertas se
  consultan Bitcoin, AAPL, EUR/USD y el tiempo de la ciudad de tu zona horaria.
- **Las carátulas** se buscan cada vez que cambia la canción en Spotify o Música mientras myDock
  está abierto, **aunque no tengas el widget Reproduciendo en el Dock**.

Si quieres que myDock no se conecte a nada, quita los widgets Cripto, Bolsa, Divisas y Tiempo. Las
búsquedas de carátulas no se pueden desactivar hoy sin tocar el código.

El widget **Acción rápida** de tipo Web solo le pasa la dirección a tu navegador. **Uso de Claude**
no usa la red.

## Qué se guarda en tu Mac

| Dónde | Qué |
| --- | --- |
| `~/Library/Application Support/myDock/config.json` | Tu Dock: apps, carpetas, widgets con sus opciones y todos los ajustes |
| `~/Library/Application Support/myDock/Photos/` | Las copias de las imágenes del widget Foto |
| Preferencias de `app.mydock.myDock` | Detalles menores: vista y orden de las carpetas, en qué pantalla está el Dock, avisos ya vistos y los valores originales del Dock de macOS mientras está oculto |
| `com.apple.dock` (`autohide` y `autohide-delay`) | Solo mientras «Ocultar el Dock de macOS» está activo. Se restauran al salir |

**Solo en memoria** (se pierde al salir): el historial del Portapapeles, los temporizadores en
marcha, los precios, el tiempo y las miniaturas de ventanas.

El widget **Uso de Claude** lee los registros de Claude Code (`~/.claude/projects` y
`~/.config/claude/projects`) para sumar tokens. No los modifica ni los copia.

`./uninstall.sh` borra todo lo de la tabla y retira los permisos.

## Cosas que conviene saber

- **Las notas se guardan sin cifrar.** El texto del widget Nota está tal cual en `config.json`. No
  lo uses para contraseñas.
- **El Portapapeles** solo guarda texto, hasta 30 entradas, y solo mientras el widget está a la
  vista. Ignora lo que los gestores de contraseñas marcan como confidencial o temporal, y las
  entradas de 1Password.
- **La copia de seguridad** (`myDock.json`) contiene lo mismo que `config.json`, notas incluidas.
  Tenlo en cuenta si la compartes.
- **La firma local.** Por defecto, `build.sh` firma la app declarando como requisito su
  identificador. A cambio de no perder los permisos al recompilar, en tu Mac cualquier programa
  firmado con ese mismo identificador cumpliría el requisito. `MYDOCK_STRICT_SIGN=1 ./build.sh` usa
  la firma local corriente. Ver [Desarrollo](desarrollo.md#firma-y-permisos).
- **Interfaces internas de macOS.** Algunas funciones (el cristal, la pantalla completa, los
  globos de avisos) usan interfaces que Apple no documenta. No envían datos a ningún sitio; el
  riesgo es que dejen de funcionar en una versión futura. Ver
  [Desarrollo](desarrollo.md#interfaces-internas-de-macos).
