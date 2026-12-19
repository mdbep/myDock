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

[Install](#install) · [What it does](#what-it-does) · [Widgets](#widgets) · [Usage](#usage) · [Documentation](#documentation)

<img src="docs/images/hero.png" alt="myDock with apps, clock, weather, crypto and music" width="100%">

</div>

> [!NOTE]
> The app's interface is in **Spanish** for now, so the screenshots are too. Throughout the
> documentation, labels are quoted as they appear in the app, followed by a translation: **Añadir
> widget** (Add widget).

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
- **Windows minimize into their app.** The window pours into its app's icon in myDock with the
  macOS genie effect, not into the hidden macOS Dock, and pours back out of it.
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

- **Update:** `git pull`, then `./install.sh` again. Your configuration and permissions are kept.
- **Uninstall:** `./uninstall.sh`. It puts the macOS Dock back as it was.

Step-by-step guide, options, manual install and common errors: **[docs/installation.md](docs/installation.md)**.

> [!NOTE]
> myDock is distributed as source and built on your Mac. That way macOS does not block it as an
> "app from an unidentified developer", which is what happens with downloaded apps that are not
> notarized.

## Widgets

Add them by right-clicking an empty spot on the Dock → **Añadir widget** (Add widget), or from the
gallery (menu bar icon → **Galería de widgets…**), which has search and a live preview of each one.

**Time and calendar** · Clock (digital or analog), World clock, Calendar, Agenda, Countdown, Timer

<img src="docs/images/widgets-time.png" alt="Time and calendar widgets" width="100%">

**Live data** · Crypto, Stocks, Currencies, Weather, Claude usage

<img src="docs/images/widgets-live.png" alt="Live data widgets" width="100%">

**System** · CPU and memory, Network, Disk, Battery, Sound, Caffeine

<img src="docs/images/widgets-system.png" alt="System widgets" width="78%">

**Tools** · Now playing, Note, Clipboard, Quick action, Photo

<img src="docs/images/widgets-tools.png" alt="Tools widgets" width="50%">

### Every widget, in several sizes

Right-click a widget → **Tamaño** (Size), or use its detail panel. The wider it is, the more it
shows:

<img src="docs/images/sizes-weather.png" alt="The Weather widget in its four sizes" width="72%">

<img src="docs/images/sizes-claude.png" alt="The Claude usage widget in its four sizes" width="72%">

### One click opens the detail

<table>
<tr>
<td width="33%"><img src="docs/images/detail-weather.png" alt="Weather detail: five-day forecast"></td>
<td width="33%"><img src="docs/images/detail-crypto.png" alt="Crypto detail: chart and coin picker"></td>
<td width="33%"><img src="docs/images/detail-music.png" alt="Now playing detail: artwork and controls"></td>
</tr>
<tr>
<td align="center">Weather: five-day forecast</td>
<td align="center">Crypto: chart, coin and currency</td>
<td align="center">Now playing: artwork and controls</td>
</tr>
</table>

Each widget's sizes, options and data sources are in **[docs/widgets.md](docs/widgets.md)**.

## Themes and appearance

Six themes change the background and the widget style in one go. After that you can adjust icon
size, magnification, spacing, position, material, tint, corners and the running indicator.

| | |
| ---: | --- |
| **Nativo** | <img src="docs/images/theme-native.png" alt="Nativo theme" width="100%"> |
| **Noche** | <img src="docs/images/theme-night.png" alt="Noche theme" width="100%"> |
| **Escarcha** | <img src="docs/images/theme-frost.png" alt="Escarcha theme" width="100%"> |
| **Aurora** | <img src="docs/images/theme-aurora.png" alt="Aurora theme" width="100%"> |
| **Atardecer** | <img src="docs/images/theme-sunset.png" alt="Atardecer theme" width="100%"> |
| **Menta** | <img src="docs/images/theme-mint.png" alt="Menta theme" width="100%"> |

<table>
<tr>
<td width="50%"><img src="docs/images/settings-appearance.png" alt="Appearance settings"></td>
<td width="50%"><img src="docs/images/settings-widgets.png" alt="Widget gallery"></td>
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
<td width="50%"><img src="docs/images/folder-grid.png" alt="Folder in grid view"></td>
<td width="50%"><img src="docs/images/folder-list.png" alt="Folder in list view"></td>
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
| **Drop** files on the Trash | Moves them to the Trash |
| **Right-click** an empty spot on the Dock | Add widgets and spacers, open settings |
| **Right-click** a widget | Size, duplicate, configure, remove |
| **Right-click** an app | Show in Finder, hide, quit, force quit, remove from Dock |
| **Rest the pointer** on an app with two or more windows | Window previews |

More detail, with every menu and shortcut, in **[docs/usage.md](docs/usage.md)**.

## Permissions and privacy

myDock works with no permissions at all. It only asks when you use the feature that needs one:

| Permission | What for |
| --- | --- |
| Screen Recording | Thumbnails in window previews, and the minimize animation. They never leave your Mac and are not saved |
| Accessibility | Keeping maximized windows above the Dock, closing windows from the previews, and noticing when you minimize one |
| Calendar | The Agenda widget. Read-only |
| Automation | Controlling Spotify and Music, and emptying the Trash |

There is no telemetry, no account and no key, and myDock does not use your location. The data
widgets query public services (CoinGecko, Yahoo Finance and Open-Meteo, plus Spotify and iTunes
for artwork) and send the minimum needed to answer: a ticker, a city or a song name. What is sent,
to whom and when, with no fine print: **[docs/permissions-and-privacy.md](docs/permissions-and-privacy.md)**.

## Documentation

| Document | Contents |
| --- | --- |
| [Installation](docs/installation.md) | Requirements, install, update, uninstall, manual install |
| [Usage](docs/usage.md) | Gestures, menus, folders, previews, windows, displays, settings, backup |
| [Widgets](docs/widgets.md) | All 22 widgets: sizes, options and data sources |
| [Permissions and privacy](docs/permissions-and-privacy.md) | What each feature needs and what goes over the network |
| [Troubleshooting](docs/troubleshooting.md) | Common problems and how to fix them |
| [Development](docs/development.md) | Code layout, building, signing, testing and private macOS interfaces |
| [Contributing](CONTRIBUTING.md) | How to report bugs and propose changes |

## Known limitations

- **macOS 26 or later only.** It depends on the Liquid Glass introduced in that release.
- **Spanish-only interface**, for now.
- **No downloadable binary.** You build it (one command). Shipping a prebuilt app requires a
  Developer ID signature and Apple notarization.
- **It uses some private macOS interfaces** (the Dock's glass, full-screen detection, badges).
  Each one is checked at launch and has a fallback, but a future macOS release could change them.
  They are listed in [docs/development.md](docs/development.md#private-macos-interfaces).
- **The Dock sits on the bottom edge.** It cannot be placed on the sides.

## Contributing

Bug reports and proposals are welcome in [Issues](https://github.com/mdbep/myDock/issues). Before
sending a change, read [CONTRIBUTING.md](CONTRIBUTING.md).
