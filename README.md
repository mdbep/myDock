<div align="center">

<img src="docs/images/icon.png" width="128" alt="Icono de myDock">

# myDock

**Un Dock para macOS con el cristal líquido del sistema y 22 widgets dentro.**

Reloj, tiempo, bolsa, cripto, música, calendario, CPU, batería, notas… en el mismo Dock donde
están tus apps, y cada uno en varios tamaños.

![macOS 26+](https://img.shields.io/badge/macOS-26%2B-000000?logo=apple&logoColor=white)
![Swift 6.2](https://img.shields.io/badge/Swift-6.2-F05138?logo=swift&logoColor=white)
![Sin dependencias](https://img.shields.io/badge/dependencias-ninguna-2ea44f)
![Interfaz en español](https://img.shields.io/badge/interfaz-español-blue)

[Instalar](#instalación) · [Qué hace](#qué-hace) · [Widgets](#widgets) · [Uso](#uso) · [Documentación](#documentación) · [English](README.en.md)

<img src="docs/images/hero.png" alt="myDock con apps, reloj, tiempo, cripto y música" width="100%">

</div>

## Qué hace

myDock sustituye al Dock de macOS (o convive con él) y le añade lo que al original le falta:

- **Widgets en el propio Dock.** 22 widgets en cuatro familias, cada uno en hasta cuatro anchos.
  Un clic abre su detalle y su configuración.
- **El mismo cristal que el sistema.** Usa el material de cristal líquido de macOS 26, con seis
  temas, tinte, esquinas y tres materiales de fondo.
- **Carpetas con buscador.** Cuadrícula o lista, orden, subcarpetas, miniaturas reales y Vista
  rápida, sin abrir Finder.
- **Vistas previas de ventanas.** Deja el cursor sobre una app y elige a qué ventana ir, también
  las minimizadas y las de otros escritorios.
- **Todo lo que ya hace un Dock.** Magnificación, arrastrar para ordenar, soltar archivos sobre
  apps, indicadores de apps abiertas, globos de avisos, papelera, ocultación automática, varias
  pantallas y pantalla completa.
- **Sin cuentas ni claves.** Los datos en vivo salen de servicios públicos gratuitos. No hay
  registro, ni telemetría, ni dependencias externas.

<div align="center">
<img src="docs/images/magnify.gif" alt="Magnificación al pasar el cursor por el Dock" width="100%">
</div>

## Instalación

Necesitas **macOS 26 o posterior** y las herramientas de desarrollo de Apple (Xcode 26 o sus
herramientas de línea de comandos, que se instalan con `xcode-select --install`).

Abre Terminal y ejecuta:

```bash
git clone https://github.com/mdbep/myDock.git
```

```bash
cd myDock
```

```bash
./install.sh
```

El instalador compila myDock (menos de un minuto), lo copia a `/Applications` y lo abre. La
primera vez importa las apps de tu Dock de macOS y te ofrece ocultarlo. myDock vive en la **barra
de menús** (icono de Dock): desde ahí se abren los ajustes y se sale.

- **Actualizar:** `git pull` y de nuevo `./install.sh`. Conserva tu configuración y tus permisos.
- **Desinstalar:** `./uninstall.sh`. Devuelve el Dock de macOS a como estaba.

Guía paso a paso, opciones, instalación manual y errores frecuentes: **[docs/instalacion.md](docs/instalacion.md)**.

> [!NOTE]
> myDock se distribuye como código fuente y se compila en tu Mac. Así macOS no lo bloquea como
> «app de un desarrollador no identificado», que es lo que pasa al descargar apps sin notarizar.

## Widgets

Añádelos con clic derecho en un hueco del Dock → **Añadir widget**, o desde la galería (icono de la barra de
menús → **Galería de widgets…**), que tiene buscador y vista previa de cada uno.

**Tiempo y agenda** · Reloj (digital o analógico), Reloj mundial, Calendario, Agenda, Cuenta atrás, Temporizador

<img src="docs/images/widgets-tiempo.png" alt="Widgets de tiempo y agenda" width="100%">

**Datos en vivo** · Cripto, Bolsa, Divisas, Tiempo, Uso de Claude

<img src="docs/images/widgets-datos.png" alt="Widgets de datos en vivo" width="100%">

**Sistema** · Sistema (CPU y memoria), Red, Disco, Batería, Sonido, Cafeína

<img src="docs/images/widgets-sistema.png" alt="Widgets de sistema" width="78%">

**Herramientas** · Reproduciendo, Nota, Portapapeles, Acción rápida, Foto

<img src="docs/images/widgets-herramientas.png" alt="Widgets de herramientas" width="50%">

### Cada widget, en varios tamaños

Clic derecho en un widget → **Tamaño**, o desde su panel de detalle. Cuanto más ancho, más
información enseña:

<img src="docs/images/tamanos-tiempo.png" alt="El widget Tiempo en sus cuatro tamaños" width="72%">

<img src="docs/images/tamanos-claude.png" alt="El widget Uso de Claude en sus cuatro tamaños" width="72%">

### Un clic abre el detalle

<table>
<tr>
<td width="33%"><img src="docs/images/detalle-tiempo.png" alt="Detalle del widget Tiempo: previsión de cinco días"></td>
<td width="33%"><img src="docs/images/detalle-cripto.png" alt="Detalle del widget Cripto: gráfica y selector de moneda"></td>
<td width="33%"><img src="docs/images/detalle-musica.png" alt="Detalle del widget Reproduciendo: carátula y controles"></td>
</tr>
<tr>
<td align="center">Tiempo: previsión de cinco días</td>
<td align="center">Cripto: gráfica, moneda y divisa</td>
<td align="center">Reproduciendo: carátula y controles</td>
</tr>
</table>

La ficha de cada widget (tamaños, opciones, de dónde salen los datos) está en **[docs/widgets.md](docs/widgets.md)**.

## Temas y apariencia

Seis temas cambian de una vez el fondo y el estilo de los widgets. Después puedes retocar cada
ajuste: tamaño de los iconos, magnificación, separación, posición, material, tinte, esquinas e
indicador de apps abiertas.

| | |
| ---: | --- |
| **Nativo** | <img src="docs/images/tema-native.png" alt="Tema Nativo" width="100%"> |
| **Noche** | <img src="docs/images/tema-night.png" alt="Tema Noche" width="100%"> |
| **Escarcha** | <img src="docs/images/tema-frost.png" alt="Tema Escarcha" width="100%"> |
| **Aurora** | <img src="docs/images/tema-aurora.png" alt="Tema Aurora" width="100%"> |
| **Atardecer** | <img src="docs/images/tema-sunset.png" alt="Tema Atardecer" width="100%"> |
| **Menta** | <img src="docs/images/tema-mint.png" alt="Tema Menta" width="100%"> |

<table>
<tr>
<td width="50%"><img src="docs/images/ajustes-apariencia.png" alt="Ajustes de apariencia"></td>
<td width="50%"><img src="docs/images/ajustes-widgets.png" alt="Galería de widgets"></td>
</tr>
<tr>
<td align="center">Ajustes → Apariencia</td>
<td align="center">Ajustes → Widgets</td>
</tr>
</table>

## Carpetas

Al pulsar una carpeta del Dock se abre un contenedor con buscador (busca también dentro de las
subcarpetas), vista de cuadrícula o lista, orden por nombre, fecha, clase o tamaño, navegación por
subcarpetas, miniaturas reales de imágenes, PDF y vídeos, Vista rápida con la barra espaciadora y
menú contextual. Los elementos se pueden arrastrar fuera.

<table>
<tr>
<td width="50%"><img src="docs/images/carpeta.png" alt="Carpeta en vista de cuadrícula"></td>
<td width="50%"><img src="docs/images/carpeta-lista.png" alt="Carpeta en vista de lista"></td>
</tr>
<tr>
<td align="center">Cuadrícula</td>
<td align="center">Lista</td>
</tr>
</table>

## Uso

| Acción | Resultado |
| --- | --- |
| **Clic** en una app | La abre o la trae al frente |
| **Clic** en un widget | Abre su detalle y su configuración (Cafeína y Acción rápida actúan directamente) |
| **Clic** en una carpeta | Abre su contenido |
| **Arrastrar** un elemento | Lo reordena |
| **Arrastrar hacia arriba** y soltar | Lo quita del Dock |
| **Soltar** apps, carpetas o archivos en el Dock | Los fija |
| **Soltar** archivos sobre una app | Los abre con ella |
| **Soltar** archivos sobre la papelera | Los traslada a la papelera |
| **Clic derecho** en un hueco del Dock | Añadir widgets y espaciadores, abrir los ajustes |
| **Clic derecho** en un widget | Tamaño, duplicar, configurar, quitar |
| **Clic derecho** en una app | Mostrar en Finder, ocultar, salir, forzar salida, quitar del Dock |
| **Cursor quieto** sobre una app con dos o más ventanas | Vistas previas de sus ventanas |

Más detalle, con todos los menús y atajos, en **[docs/uso.md](docs/uso.md)**.

## Permisos y privacidad

myDock funciona sin ningún permiso. Solo los pide cuando usas la función que los necesita:

| Permiso | Para qué |
| --- | --- |
| Grabación de pantalla | Miniaturas en las vistas previas de ventanas. No salen del Mac ni se guardan |
| Accesibilidad | Reservar el sitio del Dock bajo las ventanas maximizadas y cerrar ventanas desde las vistas previas |
| Calendario | Widget Agenda. Solo lectura |
| Automatización | Controlar Spotify y Música, y vaciar la papelera |

No hay telemetría, cuentas ni claves, y myDock no usa tu ubicación. Los widgets de datos consultan
servicios públicos (CoinGecko, Yahoo Finance y Open-Meteo, más Spotify e iTunes para las
carátulas) y envían lo mínimo para responder: un símbolo, una ciudad o el nombre de una canción.
Qué se envía, a quién y cuándo, sin letra pequeña: **[docs/permisos-y-privacidad.md](docs/permisos-y-privacidad.md)**.

## Documentación

| Documento | Contenido |
| --- | --- |
| [Instalación](docs/instalacion.md) | Requisitos, instalar, actualizar, desinstalar, instalación manual |
| [Uso](docs/uso.md) | Gestos, menús, carpetas, vistas previas, ventanas, varias pantallas, ajustes, copia de seguridad |
| [Widgets](docs/widgets.md) | Los 22 widgets: tamaños, opciones y origen de los datos |
| [Permisos y privacidad](docs/permisos-y-privacidad.md) | Qué permiso pide cada función y qué sale a la red |
| [Solución de problemas](docs/solucion-de-problemas.md) | Los fallos más frecuentes y cómo arreglarlos |
| [Desarrollo](docs/desarrollo.md) | Estructura del código, compilación, firma, pruebas e interfaces internas de macOS |
| [Contribuir](CONTRIBUTING.md) | Cómo proponer cambios y avisar de errores |

## Limitaciones conocidas

- **Solo macOS 26 o posterior.** Depende del cristal líquido que llegó con esa versión.
- **Interfaz solo en español**, por ahora.
- **Sin binario descargable.** Hay que compilarlo (una orden). Repartir la app ya compilada exige
  firma Developer ID y notarización de Apple.
- **Usa algunas interfaces internas de macOS** (el cristal del Dock, la detección de pantalla
  completa, los globos de avisos). Todas se comprueban al arrancar y tienen alternativa, pero una
  versión futura de macOS podría cambiarlas. Están listadas en [docs/desarrollo.md](docs/desarrollo.md#interfaces-internas-de-macos).
- **El Dock va en el borde inferior.** No se coloca en los laterales.

## Contribuir

Los avisos de errores y las propuestas son bienvenidos en [Issues](https://github.com/mdbep/myDock/issues).
Antes de enviar un cambio, lee [CONTRIBUTING.md](CONTRIBUTING.md).
