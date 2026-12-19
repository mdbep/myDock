# Troubleshooting

The most common problems and how to fix them. If yours is not here, open an issue in
[Issues](https://github.com/mdbep/myDock/issues).

[← Back to the README](../README.md)

The app's interface is in Spanish. Labels in **bold** are quoted as they appear on screen.

- [Installation](#installation)
- [The Dock](#the-dock)
- [The macOS Dock does not come back](#the-macos-dock-does-not-come-back)
- [Permissions](#permissions)
- [Windows](#windows)
- [Widgets](#widgets)
- [Starting from scratch](#starting-from-scratch)
- [Getting a log](#getting-a-log)

## Installation

Errors from `install.sh` and from building are in
[Installation → If something goes wrong](installation.md#if-something-goes-wrong).

## The Dock

### I cannot see myDock

- Check that it is running: look for its icon (a Dock) in the menu bar. If it is not there, open
  it from the Applications folder.
- If auto-hide is on, move the pointer to the bottom edge of the screen.
- With an app in full screen, myDock hides: rest the pointer for a moment at the bottom edge.
- With several displays, it may be on another one. Rest the pointer for a moment at the bottom
  edge of the display where you want it, or pin it in Settings → Comportamiento (Behavior) →
  **Pantalla** (Display).

### I see two Docks

The macOS one is still visible. Turn on Settings → Comportamiento → **Ocultar el Dock de macOS**
(Hide the macOS Dock).

### The glass background keeps an old image

Since macOS 26.2, the glass of a still window does not update by itself. Turn on Settings →
Apariencia (Appearance) → Fondo (Background) → **Actualizar el fondo en tiempo real** (Update the
background in real time). If it is already on and still happens, open an issue describing what you
see: screenshots do not show this bug, because they recomposite the image.

### The Dock does not fit and the icons shrink

When the Dock does not fit on the screen, myDock reduces the icon size. Remove items, make a
widget narrower (right-click → **Tamaño**, Size) or lower the spacing in Settings → Apariencia.

### myDock uses more power than I expected

Refreshing the glass is the heaviest part. Turn off **Actualizar el fondo en tiempo real** and
remove the widgets that redraw every second (Reloj with seconds or analog) or every two seconds
(Sistema, Red, Batería).

### It does not open at login

The option **Abrir myDock al iniciar sesión** (Open myDock at login) needs the app to be in the
Applications folder. If you moved it, turn the option off and on again. Also check System Settings
→ General → Login Items & Extensions.

## The macOS Dock does not come back

myDock hides the macOS Dock by turning on its auto-hide with a very long delay, and undoes that
when it quits. If myDock was killed abruptly (a crash, a power cut, Force Quit), it can stay
hidden.

**The easy way:** open myDock and quit it from its menu (**Salir de myDock**, Quit myDock), or
turn off Settings → Comportamiento → **Ocultar el Dock de macOS**.

**By hand**, from Terminal:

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

If you used auto-hide on the macOS Dock yourself, change `false` to `true` in the second command.
The last one deletes the note myDock keeps to remember that it was the one that hid the Dock.

`./uninstall.sh` does all of this for you.

## Permissions

### The permission is on in System Settings but the feature does not work

The permission stayed tied to an earlier build. In System Settings → Privacy & Security, open the
permission (Screen Recording or Accessibility), select myDock, remove it with "−" and grant it
again from myDock (Settings → Comportamiento → Ventanas (Windows) → **Permitir…**, Allow). With
Screen Recording, also quit and reopen myDock.

To start over with all the permissions:

```bash
tccutil reset All app.mydock.myDock
```

### macOS asks me for permissions again after updating

It should not: `build.sh` signs the app so the permissions still apply after rebuilding. It
happens if you built with `MYDOCK_STRICT_SIGN=1` or changed certificates. See
[Development](development.md#signing-and-permissions).

## Windows

### Window previews do not appear

- The app needs **two or more windows**. With a single one nothing appears: the click already
  takes you to it.
- Check that Settings → Comportamiento → Ventanas → **Vistas previas de ventanas** (Window
  previews) is on, and that the **Screen Recording** permission shows as granted on that same
  screen.
- If you pressed **Ahora no** (Not now) on the permission card, turn the option off and on again
  so the card shows up once more.

### Maximized windows end up behind the Dock

Turn on Settings → Comportamiento → Ventanas → **Reservar el sitio del Dock** (Reserve the Dock's
space) and grant **Accessibility**. Keep in mind that it does not act while myDock's auto-hide is
on, that it only acts on the display where the Dock is, and that it leaves alone the windows you
place by hand.

### Minimized windows do not go into the app icon

- Check that Settings → Comportamiento → Ventanas → **Minimizar hacia el icono de la app**
  (Minimize into the app icon) is on, and that **Screen Recording** and **Accessibility** both
  show as granted on that same screen.
- The macOS Dock has to be hidden (Settings → Comportamiento → General). If it is visible, windows
  go to it as usual.
- It acts on the yellow button and on ⌘M. From the Window menu, by double-clicking the title bar,
  with ⌥ or ⇧ held, or in an app that has no icon in myDock, you see the macOS animation.
- If the Mac is very busy and the pictures are not ready in time, myDock lets the macOS animation
  play instead of showing a late one.
- On the way back, a window comes out of the icon only if it was minimized with this effect since
  myDock was opened, and you bring it back from myDock (the app's icon or the previews card).

### myDock does not hide in full screen

Detection uses a private macOS interface. If it fails on your version, myDock stays visible: open
an issue stating your macOS version.

### The × button does not appear in the previews

It needs the **Accessibility** permission.

## Widgets

### Cripto, Bolsa or Divisas show "···" or do not update

Check your connection and click the widget to force a refresh. The free services rate-limit
requests: if CoinGecko does not answer, crypto prices are requested from Yahoo Finance and may
take a moment to appear.

### Tiempo (Weather) shows a city that is not mine

With no city chosen, myDock guesses it from the Mac's time zone, which is usually the capital.
Click the widget → **Cambiar de ciudad…** (Change city).

### Reproduciendo (Now playing) shows nothing, or the buttons do nothing

- It only works with **Spotify** and Apple **Music**.
- The buttons need the **Automation** permission. Check it in System Settings → Privacy & Security
  → Automation → myDock.

### Agenda says "Sin acceso al calendario" (No calendar access)

Click the widget → **Abrir Ajustes del Sistema** (Open System Settings) and enable myDock under
Privacy & Security → Calendars.

### Uso de Claude says "Sin uso" (No usage) or cannot find Claude Code

It reads the Claude Code logs of the last eight days in `~/.claude/projects`. If you have not used
Claude Code on that Mac, there is nothing to add up. It only counts Claude Code, not the Claude
app or website.

### Portapapeles (Clipboard) is empty

It only records what you copy while the widget is on the Dock, text only, and the history is
cleared when you quit myDock.

### Acción rápida (Quick action) does not run my shortcut

Check that the shortcut exists in the Shortcuts app and try it with the **Probar** (Test) button
in the panel (right-click → **Configurar…**).

### Sonido (Sound) will not let me change the volume

Some audio outputs (certain displays and HDMI devices) do not let the Mac adjust the volume.

## Starting from scratch

To go back to the initial Dock, quit myDock and delete its configuration:

```bash
rm ~/Library/Application\ Support/myDock/config.json
```

When you open it again, it imports the macOS Dock's apps once more and shows the welcome window.
If you want to keep your current Dock, export a backup first in Settings → Comportamiento → Datos
(Data) → **Exportar…** (Export).

## Getting a log

To attach to an issue. Quit myDock and open it like this from Terminal:

```bash
MYDOCK_LOG=/tmp/mydock.log /Applications/myDock.app/Contents/MacOS/myDock
```

Reproduce the problem, quit myDock and attach `/tmp/mydock.log`. Read it first: it can include the
names of your apps.

> [!NOTE]
> Opened from Terminal, myDock uses Terminal's permissions, not its own. To test features that
> depend on permissions, open it from the Applications folder.
