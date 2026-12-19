# Development

How myDock is built, how to compile it and how to try changes without touching your own Dock.

[← Back to the README](../README.md)

## Requirements

- macOS 26 or later.
- Swift 6.2 or later: Xcode 26 or its Command Line Tools.

myDock is a Swift package with no external dependencies. There is no Xcode project: it is compiled
with `swift build`, and `build.sh` assembles the `.app`.

## Building

```bash
./build.sh --run
```

`build.sh` does four things:

1. `swift build -c release`.
2. Assembles `build/myDock.app` from the binary and `Resources/Info.plist`.
3. Generates the icon (`AppIcon.icns`) from `Resources/AppIcon.png` if it exists; otherwise it
   draws it with `Scripts/make_icon.swift`.
4. Signs the app locally (see [Signing and permissions](#signing-and-permissions)).

To install what you built into Applications, run `./install.sh` (it builds, replaces the installed
app and opens it).

You can also open the folder in Xcode (`xed .`) to edit with autocompletion, but the app you run
is the one `build.sh` assembles: running the bare binary from Xcode has no `Info.plist`, and
without it the bundle identifier, the permission texts and the no-Dock-icon mode are missing.

## Layout

| Folder | Contents |
| --- | --- |
| `Sources/myDock/App` | Startup, models (`Models.swift`), configuration (`DockStore.swift`), reading and hiding the macOS Dock (`SystemDock.swift`), test utilities (`Debug.swift`) |
| `Sources/myDock/Dock` | Floating panel, layout and magnification, tiles, drag and drop, folders, window previews, glass |
| `Sources/myDock/Widgets` | The 22 widgets and their detail panels |
| `Sources/myDock/Services` | Data: prices, weather, music, system, calendar, sound, windows, desktops, Claude usage |
| `Sources/myDock/Settings` | Settings window, widget gallery and welcome |
| `Resources` | `Info.plist` (and `AppIcon.png`, if you add one) |
| `Scripts` | `make_icon.swift`, which draws the icon in code |

The user's configuration lives in `~/Library/Application Support/myDock/config.json`.

The interface strings and the code comments are in Spanish.

## Trying changes without touching your Dock

`myDock --snapshot out.png` opens a throwaway Dock, takes a screenshot and exits. In that mode no
configuration change is saved and the macOS Dock is not touched.

```bash
BIN=build/myDock.app/Contents/MacOS/myDock

# The Dock as it is, raised 110 pt so it does not overlap the myDock you already have open
$BIN --snapshot /tmp/dock.png --lift 110

# Only a few widgets, with the pointer at 30% of the width
$BIN --snapshot /tmp/widgets.png --lift 110 --only --add clock:2,weather:3,crypto:4 --hover 0.3

# A theme, with a simulated song
$BIN --snapshot /tmp/theme.png --lift 110 --theme aurora --fake-music

# The settings window, on the Widgets tab
$BIN --snapshot /tmp/settings.png --show settings:widgets
```

Most used options:

| Option | Effect |
| --- | --- |
| `--only` | Empties the throwaway Dock (no apps, no Finder, no Trash) |
| `--add kind:size,…` | Adds widgets. The kind is the one in `WidgetKind` (`clock`, `weather`, `crypto`…) and the size is 1 to 4 |
| `--folder path` | Adds a folder |
| `--theme native\|night\|frost\|aurora\|sunset\|mint` | Applies a theme |
| `--style vivid\|glass`, `--tint blue`, `--clear`, `--regular`, `--native` | Widget style, tint and material |
| `--size 60`, `--spacing 4`, `--align left`, `--round 0.5` | Size, spacing, position and corners |
| `--hover 0.4` | Simulates the pointer at 40% of the Dock's width |
| `--show tile:3` | Clicks tile 3 (opens its panel or its folder) |
| `--show settings:appearance\|widgets\|behavior\|about`, `--show onboarding` | Opens a window and captures only that window |
| `--click 10`, `--drag 3:7`, `--dragout 4` | Synthetic click, drag and drag-out |
| `--fake-music` | Simulates a song playing |
| `--lift 80` | Raises the throwaway Dock |
| `--wait 4` | Seconds before capturing |
| `--frames 5` | Several captures one second apart |

The full list is at the top of [`Sources/myDock/App/Debug.swift`](../Sources/myDock/App/Debug.swift).
`MYDOCK_LOG=/path/file.log` turns on a diagnostic log.

To exercise the minimize animation without touching the mouse, launch the **installed** app (it is
the one that holds the permissions) with `MYDOCK_MINIMIZE_TEST="window title"`: when a window with
that title appears, myDock presses its yellow button through Accessibility and follows the same
path as a real click. `MYDOCK_MINIMIZE_HOLD=10` sets how long the simulated click lasts, in
milliseconds, `MYDOCK_MINIMIZE_KEY=1` takes the ⌘M path instead, and `MYDOCK_MINIMIZE_RESTORE=1`
brings the window back two seconds later as a click on the app's icon would. The log lines start
with `minimize-` and `restore-`.

> [!NOTE]
> The capture needs the **Screen Recording** permission for the program you launch the binary from
> (Terminal, your editor…), not for myDock.

> [!WARNING]
> Let a `--snapshot` run finish by itself. Stopping it with `kill` makes it quit like the real
> app, and if your own myDock is hiding the macOS Dock, that brings the macOS Dock back.

## Signing and permissions

macOS stores each permission together with the app's signing requirement. With a plain local
("ad hoc") signature that requirement is the hash of the build, so after rebuilding the permission
stops applying even though System Settings still shows it as on.

That is why `build.sh` signs locally declaring the identifier `app.mydock.myDock` as the
requirement: the permission is granted once and still applies after rebuilding. The trade-off is
that, on that Mac, any program signed with the same identifier would meet the requirement.

| Variable | Effect |
| --- | --- |
| *(none)* | Local signature with an identifier requirement. Permissions survive rebuilds |
| `MYDOCK_STRICT_SIGN=1 ./build.sh` | Plain local signature: one permission per build |
| `MYDOCK_SIGN_ID="Apple Development: Your Name (XXXXXXXXXX)" ./build.sh` | Signs with your certificate |

A locally signed app does not pass Gatekeeper on another Mac if it is downloaded prebuilt: to hand
out binaries you need to sign with a Developer ID certificate and notarize. Building it on the Mac
itself (which is what `install.sh` does) does not have that problem.

## Private macOS interfaces

Several features depend on interfaces Apple does not document, which could change in a future
release. All of them are checked at launch and have a fallback:

| Feature | Interface | If it is missing |
| --- | --- | --- |
| The "Nativo" background material | The Dock glass variant of `NSGlassEffectView` | The public clear glass is used |
| Glass pinned to light or dark | `_adaptiveAppearance` | The glass adapts to what is behind it |
| Glass background always up to date | `windowServerAware` on the layer that captures the background, plus a periodic refresh (`LiveGlass.swift`) | The background can keep an old image until the window changes |
| Knowing whether the active desktop is full screen | `SLSCopyManagedDisplaySpaces` | myDock does not hide in full screen |
| Jumping to a specific window | `_AXUIElementGetWindow` and, without Accessibility, `_SLPSSetFrontProcessWithOptions` | The app is activated without choosing a window |
| Notification badges | `_LSCopyApplicationInformationItem` from LaunchServices | They are not shown |
| Minimizing into the app icon | `CGWindowListCreateImage` and `CGWindowListCreateImageFromArray`, which the SDK no longer declares, plus `_AXUIElementGetWindow` | The effect turns itself off and the macOS animation is shown |
| Genie shape of that effect | `CAMeshTransform` and the `meshTransform` property of `CALayer` | The window copy shrinks in a straight line instead |
| Trash icon (full or empty) | The images that ship inside `Dock.app` | The standard AppKit icon is used |

About the glass: since macOS 26.2, the glass of a Dock-level window stays on screen with an old
image of what is behind it until the window changes. Screenshots do not show this, because they
recomposite the image. `LiveGlass.swift` fixes it, and the option **Actualizar el fondo en tiempo
real** (Update the background in real time) controls the refresh.

## Changing the icon

Save a 1024×1024 PNG as `Resources/AppIcon.png` and run `./build.sh` again. If that file does not
exist, the icon is drawn by `Scripts/make_icon.swift`.

## The screenshots in the README

The images in `docs/images` were made with `--snapshot` on a demo Dock (Apple's apps, sample data
and a gradient background), so nothing personal shows up. If you change the interface, redo the
ones affected with the commands in
[Trying changes without touching your Dock](#trying-changes-without-touching-your-dock).
