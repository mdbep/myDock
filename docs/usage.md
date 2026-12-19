# Usage

Everything you can do with myDock: gestures, menus, folders, previews, windows, multiple displays,
settings and backup.

[← Back to the README](../README.md)

The app's interface is in Spanish. Labels in **bold** are quoted as they appear on screen, with a
translation in parentheses the first time.

- [Where everything is](#where-everything-is)
- [Clicks and drags](#clicks-and-drags)
- [Right-click menus](#right-click-menus)
- [Folders](#folders)
- [Window previews](#window-previews)
- [Maximized windows and full screen](#maximized-windows-and-full-screen)
- [Hiding the macOS Dock](#hiding-the-macos-dock)
- [Auto-hide](#auto-hide)
- [Multiple displays](#multiple-displays)
- [Settings](#settings)
- [Backup](#backup)

## Where everything is

myDock has no Dock icon and no main window. You control it from two places:

- **The menu bar icon** (a Dock): **Ajustes de myDock…** (Settings), **Galería de widgets…**
  (Widget gallery), **Acerca de myDock** (About) and **Salir de myDock** (Quit).
- **Right-click an empty spot on the Dock** (or a divider): **Añadir widget** (Add widget),
  **Añadir espaciador** (Add spacer), **Galería de widgets…**, **Ajustes de myDock…** and **Salir
  de myDock**.

Opening myDock again from Finder or Spotlight while it is running opens its settings.

The Dock is laid out like this, from left to right: Finder, your pinned items (apps, folders,
files, widgets and spacers), the running apps that are not pinned, and the Trash.

## Clicks and drags

| Action | Result |
| --- | --- |
| Click an app | Opens it or brings it to the front. It bounces until it opens |
| Click a folder | Opens its contents in a [container](#folders) |
| Click a file | Opens it with its app |
| Click a widget | Opens its panel. Cafeína and Acción rápida act directly |
| Click the Trash | Opens it in Finder |
| Drag an item | Reorders it. The others make room |
| Drag it upward | The **Quitar** (Remove) label appears; on release, it is removed from the Dock |
| Drag an unpinned running app into the pinned area | Pins it there |
| Drop apps, folders or files from Finder on the Dock | Pins them where you drop them |
| Drop files on an app | Opens them with it (the icon darkens to show it) |
| Drop files on the Trash | Moves them to the Trash |
| Drag a card from the gallery to the Dock | Adds the widget at that spot |
| Move the pointer over the Dock | Magnification and the item's name |
| Rest the pointer on an app with two or more windows | [Window previews](#window-previews) |

Finder, the Trash and the dividers cannot be moved or removed by dragging: show or hide them in
Settings → Comportamiento (Behavior) → Contenido (Content).

> [!WARNING]
> Dropping files on the Trash moves them without asking. They stay in the Trash until you empty
> it.

<img src="images/magnify.gif" alt="Magnification as the pointer moves along the Dock" width="100%">

## Right-click menus

| On | Options |
| --- | --- |
| Finder | **Nueva ventana de Finder** (New Finder window) |
| A pinned app | **Abrir** (Open; or **Mostrar**, Show, if it is running), **Mostrar en Finder** (Show in Finder); if it is running, **Ocultar** (Hide), **Salir** (Quit) and **Forzar salida** (Force quit); **Quitar del Dock** (Remove from Dock) |
| An unpinned running app | **Mantener en el Dock** (Keep in Dock) and the same app options |
| A folder or file | **Abrir**, **Mostrar en Finder**, **Quitar del Dock** |
| A widget | Its quick actions, **Configurar…** (Configure), **Duplicar** (Duplicate), **Tamaño** (Size), **Quitar widget** (Remove widget) |
| A spacer | **Quitar espaciador** (Remove spacer) |
| The Trash | **Abrir papelera** (Open Trash), **Vaciar papelera…** (Empty Trash) |
| An empty spot or a divider | **Añadir widget**, **Añadir espaciador**, **Galería de widgets…**, **Ajustes de myDock…**, **Salir de myDock** |

**Spacers** are empty gaps for grouping icons. You move them by dragging, like any other item.

## Folders

Clicking a folder on the Dock opens a container with its contents.

<table>
<tr>
<td width="50%"><img src="images/folder-grid.png" alt="Folder in grid view"></td>
<td width="50%"><img src="images/folder-list.png" alt="Folder in list view"></td>
</tr>
</table>

**Search.** The cursor is already in the search field: type to filter. It also searches inside
subfolders (up to three levels deep), ignoring case and accents.

**View and sort.** At the top right: sorting (**Automático**, **Nombre** (Name), **Fecha de
modificación** (Date modified), **Fecha de adición** (Date added), **Clase** (Kind), **Tamaño**
(Size) and **Carpetas primero** (Folders first)), grid or list, and **Abrir en Finder** (Open in
Finder). "Automático" sorts Downloads by date added and everything else by name. The view and the
sorting are remembered for all folders.

**Navigate.** Clicking a subfolder goes into it; the path and a back button appear at the top.

**Thumbnails.** Images, PDFs and videos show their real contents.

| Key or gesture | Effect |
| --- | --- |
| Arrow keys | Move the selection |
| ↩ | Opens the selected item (or the first one) |
| Space | Quick Look, with the search field empty |
| ⌫ | Goes back to the previous folder, with the search field empty |
| Esc | Clears the search |
| Click | Opens the file or goes into the folder |
| ⌘-click | Shows it in Finder |
| Drag | Takes the item out to another app or to Finder |

**Right-click an item:** **Abrir** or **Entrar en la carpeta** (Go into the folder), **Vista
rápida** (Quick Look) or **Abrir en Finder**, **Mostrar en Finder**, **Añadir al Dock** (Add to
Dock), **Copiar ruta** (Copy path), **Copiar** (Copy) and **Trasladar a la papelera** (Move to
Trash).

Limits: up to 1500 items are shown per folder, and hidden files are not listed.

## Window previews

Rest the pointer for half a second on an app with **two or more windows**: a card appears with all
of them, including minimized windows and windows on other desktops (dimmed), with thumbnails that
refresh every second. With a single window it does not appear, because clicking the icon already
takes you to it.

- **Click a thumbnail:** goes to that window.
- **× button on a thumbnail:** closes that window. It only appears with the Accessibility
  permission.

It needs the **Screen Recording** permission. The first time, myDock explains it in a card with
the buttons **Permitir…** (Allow) and **Ahora no** (Not now). The captures do not leave the Mac
and are not saved.

Turn it on and off in Settings → Comportamiento → Ventanas (Windows) → **Vistas previas de
ventanas** (Window previews). The same screen shows the state of both permissions.

## Maximized windows and full screen

macOS only moves windows out of the way for its own Dock. With the system Dock hidden, a maximized
or tiled window reaches the bottom edge and ends up behind myDock. That is what this is for:

**Reservar el sitio del Dock** (Reserve the Dock's space; Settings → Comportamiento → Ventanas).
Windows that reach the bottom edge are shortened so they end just above myDock.

- It needs the **Accessibility** permission.
- Windows you place behind the Dock by hand are left alone.
- It acts on the display where myDock is.
- It does not act while myDock's auto-hide is on.

**Full screen** (green button). myDock hides and comes back when you rest the pointer for a moment
at the bottom edge, like the macOS Dock. It needs no permissions.

## Minimizing into the app icon

macOS always animates a minimized window towards its own Dock, and offers no way to change where
it goes. With the system Dock hidden, the window would just slide off the bottom edge. With
**Minimizar hacia el icono de la app** (Minimize into the app icon; Settings → Comportamiento →
Ventanas) on, the window pours into its app's icon in myDock instead, with the same genie effect
macOS uses, and the icon gives a small hop when it lands. It comes back the same way: click the
app's icon (with all its windows minimized) or pick the window in the previews card, and it pours
out of the icon to where it was. If you chose the Scale effect in System Settings > Desktop &
Dock, the window shrinks in a straight line instead.

- It works when you click the yellow button or press ⌘M. Minimizing from the Window menu, by
  double-clicking the title bar or from a script still shows the macOS animation.
- It needs the **Screen Recording** and **Accessibility** permissions, and the macOS Dock hidden.
- It works with several displays, also when the window and myDock are on different ones.
- ⌥-click (minimize all the windows of the app) and ⇧-click (slow motion) are left to macOS.
- The app needs an icon in myDock: pinned, or shown as an open app.

- A window comes back out of the icon only if it left with this effect while myDock was open. Windows minimized
  another way, or restored from the app's own Window menu, come back with the macOS animation.

How it works: myDock cannot stop the macOS animation, so it covers it. For the half second it
lasts, the screen shows a still picture of itself without the window, and a copy of the window
moves over it. If anything is not ready in time, you simply see the macOS animation. A minimized
window cannot be pictured, so myDock keeps the picture it took when the window left and uses it
for the way back.

## Hiding the macOS Dock

Settings → Comportamiento → **Ocultar el Dock de macOS** (Hide the macOS Dock). myDock then takes
its place.

- macOS does not allow removing its Dock, so myDock turns on its auto-hide with a very long delay:
  in practice it never shows up again.
- Before doing so it saves your values. **When you quit myDock they are restored by themselves**,
  including on logout or shutdown.
- If you turn the option off, the macOS Dock comes back right away.
- Turning the option on or off restarts the macOS Dock (a brief flicker).

If you leave it visible, myDock sits just above the macOS Dock.

If myDock was killed abruptly and the macOS Dock does not come back, see
[Troubleshooting](troubleshooting.md#the-macos-dock-does-not-come-back).

## Auto-hide

Settings → Comportamiento → **Ocultar myDock automáticamente** (Hide myDock automatically). The
Dock slides down when the pointer moves away and comes back when it touches the bottom edge, or
when you bring a file you are dragging close. **Espera antes de ocultarse** (Delay before hiding)
sets the time (0.1 to 3 seconds).

## Multiple displays

myDock is on one display at a time. In Settings → Comportamiento → **Pantalla** (Display; it only
appears with two or more displays):

- **Automática (sigue al cursor)** (Automatic, follows the pointer): the Dock moves to the display
  on whose bottom edge you rest the pointer for a moment, like the macOS Dock.
- **A specific display:** it always stays on it.

## Settings

Open them from the menu bar icon → **Ajustes de myDock…**

### Apariencia (Appearance)

<img src="images/settings-appearance.png" width="560" alt="Appearance settings">

There is a live preview at the top.

| Setting | What it does |
| --- | --- |
| **Temas** (Themes) | Nativo, Noche, Escarcha, Aurora, Atardecer and Menta. They change the background and the widget style in one go; they do not touch size or shape |
| **Iconos** (Icons) | Icon size |
| **Magnificación al pasar el cursor** and **Intensidad** | The magnifying effect and how much it enlarges |
| **Separación entre iconos** (Spacing between icons) | Space between items |
| **Posición** (Position) | Left, center or right of the bottom edge |
| **Material** | **Nativo** (the same glass as the macOS Dock), **Transparente** (clear) or **Esmerilado** (frosted) |
| **Apariencia** (Appearance) | Automatic, light or dark |
| **Oscurecer** (Darken) | Darkens the background for more contrast |
| **Tinte** (Tint) and **Intensidad del tinte** | None, graphite, blue, purple, pink, amber or mint |
| **Esquinas** (Corners) | From square to capsule |
| **Separación del borde** (Edge gap) | Distance to the bottom edge. It applies when the macOS Dock is hidden |
| **Actualizar el fondo en tiempo real** (Update the background in real time) | Keeps the glass up to date. See the note below |
| **Estilo de los widgets** (Widget style) | **Vívido** (each in its own color) or **Cristal** (blended into the Dock) |
| **Mostrar el nombre al pasar el cursor** (Show the name on hover) | The label above each icon |
| **Indicador en las apps abiertas** and **Forma del indicador** | Running indicator: dot, line or glow |
| **Globos de avisos en las apps** (Notification badges) | Unread counts, as on the macOS Dock |

**Restablecer** (Reset), next to "Fondo" (Background), returns the background to its initial
values.

| | |
| ---: | --- |
| **Nativo** | <img src="images/theme-native.png" alt="Nativo theme" width="100%"> |
| **Noche** | <img src="images/theme-night.png" alt="Noche theme" width="100%"> |
| **Escarcha** | <img src="images/theme-frost.png" alt="Escarcha theme" width="100%"> |
| **Aurora** | <img src="images/theme-aurora.png" alt="Aurora theme" width="100%"> |
| **Atardecer** | <img src="images/theme-sunset.png" alt="Atardecer theme" width="100%"> |
| **Menta** | <img src="images/theme-mint.png" alt="Menta theme" width="100%"> |

> [!NOTE]
> Since macOS 26.2, the glass of a still window keeps an old image of what is behind it. "Update
> the background in real time" refreshes it while you use the Mac. If you would rather use less
> power, turn it off: the background catches up when the Dock changes, for example when you move
> the pointer over it.

### Widgets

The gallery, with search and a family filter. See [Widgets](widgets.md).

### Comportamiento (Behavior)

<img src="images/settings-behavior.png" width="560" alt="Behavior settings">

| Section | Settings |
| --- | --- |
| **General** | Hide the macOS Dock · Hide myDock automatically · Display · Open myDock at login |
| **Ventanas** (Windows) | Window previews · Reserve the Dock's space · state of the permissions |
| **Contenido** (Content) | Show Finder · Show Trash · Show running apps that are not pinned · Bounce when opening an app |
| **Datos** (Data) | Import the macOS Dock's apps again · Backup · Quit |

**Volver a importar** (Import again) replaces the pinned apps and folders with those of the macOS
Dock. Your widgets are kept; spacers are not.

**Abrir myDock al iniciar sesión** (Open myDock at login) needs myDock to be in the Applications
folder.

### Acerca de (About)

The version and a few tips.

## Backup

Settings → Comportamiento → Datos → **Exportar…** (Export) saves your whole Dock (apps, widgets and
settings) to a `myDock.json` file. **Importar…** (Import) loads it, on this Mac or another one.

On import:

- Your whole Dock is replaced with the one in the backup.
- Apps and files that do not exist on that Mac are dropped.
- "Hide the macOS Dock" stays as it was on that Mac.
- The images of the Foto widget, the login setting and the folder view preferences do not travel.

The configuration lives in `~/Library/Application Support/myDock/config.json`, in the same format
as the backup.

> [!TIP]
> Export a backup before updating. If myDock cannot read `config.json` (for example, a damaged or
> hand-edited file), it starts with the initial Dock and overwrites the file.
