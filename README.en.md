<div align="center">

<img src="docs/images/icon.png" width="128" alt="myDock icon">

# myDock

**A Dock for macOS with the system's Liquid Glass and 22 widgets built in.**

Clock, weather, stocks, crypto, music, calendar, CPU, battery, notes… in the same Dock as your
apps, each in several sizes.

![macOS 26+](https://img.shields.io/badge/macOS-26%2B-000000?logo=apple&logoColor=white)
![Swift 6.2](https://img.shields.io/badge/Swift-6.2-F05138?logo=swift&logoColor=white)
![No dependencies](https://img.shields.io/badge/dependencies-none-2ea44f)
![Spanish UI](https://img.shields.io/badge/UI-Spanish-blue)

[Install](#install) · [What it does](#what-it-does) · [Widgets](#widgets) · [Usage](#usage) · [Docs](#documentation) · [Español](README.md)

<img src="docs/images/hero.png" alt="myDock with apps, clock, weather, crypto and music" width="100%">

</div>

> [!NOTE]
> The app's interface is in **Spanish** only for now, and so is the detailed documentation in
> [`docs/`](docs). This page covers everything you need to install and use it. Labels are quoted
> as they appear in the app, with a translation.

## What it does

myDock replaces the macOS Dock (or lives alongside it) and adds what the original lacks:

- **Widgets in the Dock itself.** 22 widgets in four families, each up to four slots wide. One
  click opens its detail and settings.
- **The same glass as the system.** It uses the macOS 26 Liquid Glass material, with six themes,
  tint, corner radius and three background materials.
- **Folders with search.** Grid or list, sorting, subfolders, real thumbnails and Quick Look,
  without opening Finder.
- **Window previews.** Rest the pointer on an app and pick the window to jump to, including
  minimized windows and windows on other desktops.
- **Everything a Dock already does.** Magnification, drag to reorder, drop files onto apps,
  running indicators, notification badges, Trash, auto-hide, multiple displays and full screen.
- **No accounts, no keys.** Live data comes from free public services. No sign-up, no telemetry,
  no external dependencies.

<div align="center">
<img src="docs/images/magnify.gif" alt="Magnification as the pointer moves along the Dock" width="100%">
</div>

## Install

You need **macOS 26 or later** and Apple's developer tools (Xcode 26 or its Command Line Tools,
installed with `xcode-select --install`).

Open Terminal and run:

```bash
git clone https://github.com/mdbep/myDock.git
```

```bash
cd myDock
```

```bash
./install.sh
```

The installer builds myDock (under a minute), copies it to `/Applications` and opens it. On first
launch it imports the apps from your macOS Dock and offers to hide it. myDock lives in the **menu
bar** (a Dock icon): open the settings and quit from there.

| Command | Effect |
| --- | --- |
| `./install.sh` | Build, install to `/Applications` and open |
| `./install.sh --no-open` | Same, without opening it |
| `MYDOCK_DEST="$HOME/Applications" ./install.sh` | Install somewhere else |
| `git pull` then `./install.sh` | Update. Your configuration and permissions are kept |
| `./uninstall.sh` | Uninstall and put the macOS Dock back as it was |
| `./uninstall.sh --keep-config` | Uninstall but keep your configuration |

> [!NOTE]
> myDock is distributed as source and built on your Mac. That way macOS does not block it as an
> "app from an unidentified developer", which is what happens with downloaded apps that are not
> notarized.

**If the build fails:** `swift --version` must report 6.2 or later. With only the Command Line
Tools, if you get SDK or module errors, install Xcode 26, open it once and run
`sudo xcode-select -s /Applications/Xcode.app`.

**If the macOS Dock does not come back** after a crash or force quit, open myDock and quit it from
its menu, or run `./uninstall.sh`. The manual commands are in
[docs/solucion-de-problemas.md](docs/solucion-de-problemas.md#el-dock-de-macos-no-vuelve).

## Widgets

Add them by right-clicking an empty spot on the Dock → **Añadir widget** (Add widget), or from the
gallery (menu bar icon → **Galería de widgets…**), which has search and a live preview of each one.

**Time and calendar** · Clock (digital or analog), World clock, Calendar, Agenda, Countdown, Timer

<img src="docs/images/widgets-tiempo.png" alt="Time and calendar widgets" width="100%">

**Live data** · Crypto, Stocks, Currencies, Weather, Claude usage

<img src="docs/images/widgets-datos.png" alt="Live data widgets" width="100%">

**System** · CPU and memory, Network, Disk, Battery, Sound, Caffeine

<img src="docs/images/widgets-sistema.png" alt="System widgets" width="78%">

**Tools** · Now playing, Note, Clipboard, Quick action, Photo

<img src="docs/images/widgets-herramientas.png" alt="Tools widgets" width="50%">

### Every widget, in several sizes

Right-click a widget → **Tamaño** (Size), or use its detail panel. The wider it is, the more it
shows:

<img src="docs/images/tamanos-tiempo.png" alt="The Weather widget in its four sizes" width="72%">

<img src="docs/images/tamanos-claude.png" alt="The Claude usage widget in its four sizes" width="72%">

### One click opens the detail

<table>
<tr>
<td width="33%"><img src="docs/images/detalle-tiempo.png" alt="Weather detail: five-day forecast"></td>
<td width="33%"><img src="docs/images/detalle-cripto.png" alt="Crypto detail: chart and coin picker"></td>
<td width="33%"><img src="docs/images/detalle-musica.png" alt="Now playing detail: artwork and controls"></td>
</tr>
<tr>
<td align="center">Weather: five-day forecast</td>
<td align="center">Crypto: chart, coin and currency</td>
<td align="center">Now playing: artwork and controls</td>
</tr>
</table>

| Widget | Sizes | Data source | Permission |
| --- | :---: | --- | --- |
| Reloj (Clock) | 1–4 | System clock | — |
| Reloj mundial (World clock) | 1–4 | System time zones | — |
| Calendario (Calendar) | 1–3 | System date | — |
| Agenda | 2–4 | Your calendars, read-only | Calendar |
| Cuenta atrás (Countdown) | 1–3 | — | — |
| Temporizador (Timer) | 1–3 | — | — |
| Cripto (Crypto) | 1–4 | CoinGecko, Yahoo Finance | — |
| Bolsa (Stocks) | 1–4 | Yahoo Finance | — |
| Divisas (Currencies) | 1–3 | Yahoo Finance | — |
| Tiempo (Weather) | 1–4 | Open-Meteo | — |
| Uso de Claude (Claude usage) | 1–4 | Local Claude Code logs, no network | — |
| Sistema (CPU and memory) | 1–3 | System statistics | — |
| Red (Network) | 1–3 | System statistics | — |
| Disco (Disk) | 1–2 | Startup disk | — |
| Batería (Battery) | 1–3 | Power sources | — |
| Sonido (Sound) | 1–3 | Default audio output | — |
| Cafeína (Caffeine) | 1–2 | Keeps the display awake | — |
| Reproduciendo (Now playing) | 1–4 | Spotify and Apple Music; artwork from Spotify and iTunes | Automation |
| Nota (Note) | 1–4 | — | — |
| Portapapeles (Clipboard) | 1–3 | Text you copy, in memory only | — |
| Acción rápida (Quick action) | 1–2 | A shortcut, a web address or a file | — |
| Foto (Photo) | 1–3 | An image you choose | — |

## Themes and appearance

Six themes change the background and the widget style in one go. After that you can adjust icon
size, magnification, spacing, position, material, tint, corners and the running indicator.

| | |
| ---: | --- |
| **Nativo** | <img src="docs/images/tema-native.png" alt="Nativo theme" width="100%"> |
| **Noche** | <img src="docs/images/tema-night.png" alt="Noche theme" width="100%"> |
| **Escarcha** | <img src="docs/images/tema-frost.png" alt="Escarcha theme" width="100%"> |
| **Aurora** | <img src="docs/images/tema-aurora.png" alt="Aurora theme" width="100%"> |
| **Atardecer** | <img src="docs/images/tema-sunset.png" alt="Atardecer theme" width="100%"> |
| **Menta** | <img src="docs/images/tema-mint.png" alt="Menta theme" width="100%"> |

<table>
<tr>
<td width="50%"><img src="docs/images/ajustes-apariencia.png" alt="Appearance settings"></td>
<td width="50%"><img src="docs/images/ajustes-widgets.png" alt="Widget gallery"></td>
</tr>
<tr>
<td align="center">Settings → Apariencia (Appearance)</td>
<td align="center">Settings → Widgets</td>
</tr>
</table>

## Folders

Click a folder on the Dock to open a container with search (it also searches subfolders), grid or
list view, sorting by name, date, kind or size, subfolder navigation, real thumbnails for images,
PDFs and videos, Quick Look with the space bar and a context menu. Items can be dragged out.

<table>
<tr>
<td width="50%"><img src="docs/images/carpeta.png" alt="Folder in grid view"></td>
<td width="50%"><img src="docs/images/carpeta-lista.png" alt="Folder in list view"></td>
</tr>
<tr>
<td align="center">Grid</td>
<td align="center">List</td>
</tr>
</table>

## Usage

| Action | Result |
| --- | --- |
| **Click** an app | Opens it or brings it to the front |
| **Click** a widget | Opens its detail and settings (Caffeine and Quick action act directly) |
| **Click** a folder | Opens its contents |
| **Drag** an item | Reorders it |
| **Drag up** and release | Removes it from the Dock |
| **Drop** apps, folders or files on the Dock | Pins them |
| **Drop** files on an app | Opens them with it |
| **Drop** files on the Trash | Moves them to the Trash, without asking |
| **Right-click** an empty spot | Add widgets and spacers, open settings |
| **Right-click** a widget | Size, duplicate, configure, remove |
| **Right-click** an app | Show in Finder, hide, quit, force quit, remove from Dock |
| **Rest the pointer** on an app with two or more windows | Window previews |

Useful settings, under the menu bar icon → **Ajustes de myDock…** → **Comportamiento** (Behavior):

| Setting | What it does |
| --- | --- |
| **Ocultar el Dock de macOS** | Hides the macOS Dock. It comes back by itself when you quit myDock |
| **Ocultar myDock automáticamente** | Auto-hide |
| **Pantalla** | Which display the Dock lives on; by default it follows the pointer |
| **Abrir myDock al iniciar sesión** | Launch at login |
| **Vistas previas de ventanas** | Window previews on hover |
| **Reservar el sitio del Dock** | Keeps maximized windows above the Dock instead of behind it |
| **Exportar…** / **Importar…** | Back up and restore your whole Dock as a JSON file |

## Permissions and privacy

myDock works with no permissions at all. It only asks when you use the feature that needs one:

| Permission | What for |
| --- | --- |
| Screen Recording | Thumbnails in window previews. They never leave your Mac and are not saved |
| Accessibility | Keeping maximized windows above the Dock and closing windows from the previews |
| Calendar | The Agenda widget. Read-only |
| Automation | Controlling Spotify and Music, and emptying the Trash |

There is no telemetry, no account and no key, and myDock does not use your location (the weather
city is guessed from the Mac's time zone). The data widgets query public services and send the
minimum needed: a ticker, a city or a song name.

| Service | Used by | What is sent |
| --- | --- | --- |
| `api.coingecko.com` | Crypto | Coin, currency, search text |
| `query1.finance.yahoo.com` | Stocks, Currencies, Crypto price | Ticker or currency pair, search text |
| `api.open-meteo.com`, `geocoding-api.open-meteo.com` | Weather | City name and its coordinates |
| `open.spotify.com`, `itunes.apple.com` | Now playing | Track ID, or artist and title, to fetch the artwork |

Two things worth knowing: a fresh install includes a Crypto widget, so it contacts CoinGecko and
Yahoo Finance until you remove it; and artwork is looked up whenever the track changes in Spotify
or Music while myDock is running, even without the Now playing widget on the Dock. Full detail (in
Spanish): [docs/permisos-y-privacidad.md](docs/permisos-y-privacidad.md).

## Documentation

The detailed guides are in Spanish:

| Document | Contents |
| --- | --- |
| [Instalación](docs/instalacion.md) | Requirements, install, update, uninstall, manual install |
| [Uso](docs/uso.md) | Gestures, menus, folders, previews, windows, displays, settings, backup |
| [Widgets](docs/widgets.md) | All 22 widgets: sizes, options and data sources |
| [Permisos y privacidad](docs/permisos-y-privacidad.md) | What each feature needs and what goes over the network |
| [Solución de problemas](docs/solucion-de-problemas.md) | Common problems and fixes |
| [Desarrollo](docs/desarrollo.md) | Code layout, building, signing, testing and private macOS interfaces |
| [Contribuir](CONTRIBUTING.md) | How to report bugs and propose changes |

## Building from source

```bash
./build.sh --run
```

This builds `build/myDock.app` and opens it without installing. It is a Swift package with no
external dependencies and no Xcode project. To try changes without touching your own Dock:

```bash
build/myDock.app/Contents/MacOS/myDock --snapshot /tmp/dock.png --lift 110
```

That opens a throwaway Dock, takes a screenshot and exits; nothing is saved. The options are
listed in [docs/desarrollo.md](docs/desarrollo.md#probar-sin-tocar-tu-dock).

## Known limitations

- **macOS 26 or later only.** It depends on the Liquid Glass introduced in that release.
- **Spanish-only interface**, for now.
- **No downloadable binary.** You build it (one command). Shipping a prebuilt app requires a
  Developer ID signature and Apple notarization.
- **It uses some private macOS interfaces** (the Dock's glass, full-screen detection, badges).
  Each one is checked at launch and has a fallback, but a future macOS release could change them.
  They are listed in [docs/desarrollo.md](docs/desarrollo.md#interfaces-internas-de-macos).
- **The Dock sits on the bottom edge.** It cannot be placed on the sides.

## Contributing

Bug reports and proposals are welcome in [Issues](https://github.com/mdbep/myDock/issues). Before
sending a change, read [CONTRIBUTING.md](CONTRIBUTING.md).
