# Installation

The full guide to installing, updating and uninstalling myDock.

[← Back to the README](../README.md)

- [Requirements](#requirements)
- [Install](#install)
- [First launch](#first-launch)
- [Update](#update)
- [Uninstall](#uninstall)
- [Manual install](#manual-install)
- [If something goes wrong](#if-something-goes-wrong)

## Requirements

| What | Version | How to check |
| --- | --- | --- |
| macOS | 26 or later |  menu → About This Mac, or `sw_vers -productVersion` |
| Apple's developer tools | Swift 6.2 or later (Xcode 26) | `swift --version` |
| Git | Any (it ships with Apple's tools) | `git --version` |

myDock is distributed as source: it is built on your Mac with a single command and takes under a
minute. There is nothing else to install: it uses no Homebrew and no external dependencies.

If you do not have Apple's tools, install them with:

```bash
xcode-select --install
```

A macOS window opens and downloads them (a few minutes). If you already have Xcode 26, you can skip
this.

## Install

Open the **Terminal** app and run these three commands, one after another:

```bash
git clone https://github.com/mdbep/myDock.git
```

```bash
cd myDock
```

```bash
./install.sh
```

`install.sh` checks the requirements, builds myDock, copies it to `/Applications/myDock.app` and
opens it. When it finishes you will see:

```
✓ myDock installed at /Applications/myDock.app
```

Options:

| Command | Effect |
| --- | --- |
| `./install.sh` | Builds, installs to `/Applications` and opens myDock |
| `./install.sh --no-open` | Same, without opening it |
| `MYDOCK_DEST="$HOME/Applications" ./install.sh` | Installs to another folder (for example, if you cannot write to `/Applications`) |

Because the app is built on your own Mac, macOS does not block it with the "unidentified
developer" warning that appears for downloaded apps that are not notarized.

## First launch

1. **Welcome.** myDock imports the apps and folders you have in the macOS Dock and adds three
   sample widgets (Clock, Now playing and Crypto). Your macOS Dock is not modified.

   <img src="images/welcome.png" width="300" alt="myDock welcome window">

2. **Hide the macOS Dock** (optional). You can turn it on in the welcome window or later in
   Settings → Comportamiento (Behavior). myDock then takes its place, and the macOS Dock comes
   back by itself when you quit myDock.

3. **Where it is.** myDock has no Dock icon and no main window: it lives in the **menu bar**, with
   a Dock icon. Open the settings and quit from there.

4. **Permissions** (optional; myDock only asks when you use the feature that needs one):

   | Permission | What for | Where to grant it |
   | --- | --- | --- |
   | Screen Recording | Thumbnails in window previews, and minimizing into the app icon | System Settings → Privacy & Security → Screen & System Audio Recording |
   | Accessibility | Keeping maximized windows above the Dock, closing windows from the previews, and minimizing into the app icon | System Settings → Privacy & Security → Accessibility |
   | Calendar | The Agenda widget | macOS asks when you connect the widget |
   | Automation | Controlling Spotify and Music from the widget, and emptying the Trash | macOS asks the first time |

   After you grant Screen Recording or Accessibility, macOS may ask you to quit and reopen myDock.
   There is more detail in [Permissions and privacy](permissions-and-privacy.md).

5. **Open at login.** Turn it on in Settings → Comportamiento → **Abrir myDock al iniciar sesión**
   (Open myDock at login).

## Update

From the folder where you cloned the repository:

```bash
git pull
```

```bash
./install.sh
```

The installer quits the running myDock, replaces the app and opens it again. Your configuration
(`~/Library/Application Support/myDock`) and the permissions you granted are kept: you do not have
to grant them again.

## Uninstall

From the repository folder:

```bash
./uninstall.sh
```

It shows what it is going to remove and asks for confirmation. It does this, in order:

1. Quits myDock (on quit, myDock puts the macOS Dock back as it was).
2. If the macOS Dock is still hidden, restores the values myDock saved before touching them.
3. Revokes the permissions granted to myDock.
4. Deletes `myDock.app`.
5. Deletes your configuration and the app's preferences.

| Command | Effect |
| --- | --- |
| `./uninstall.sh` | Removes everything, asking first |
| `./uninstall.sh --keep-config` | Keeps your configuration, in case you install it again |
| `./uninstall.sh --yes` | Does not ask |

If you had "open at login" turned on, macOS may still list myDock in System Settings → General →
Login Items & Extensions: remove it there with "−".

<details>
<summary>Uninstalling by hand, without the script</summary>

1. Quit myDock from its menu bar icon → **Salir de myDock** (Quit myDock). This puts the macOS
   Dock back as it was.
2. Delete the app:

   ```bash
   rm -rf /Applications/myDock.app
   ```

3. Delete the configuration and the preferences:

   ```bash
   rm -rf ~/Library/Application\ Support/myDock
   ```

   ```bash
   defaults delete app.mydock.myDock
   ```

4. Revoke the permissions:

   ```bash
   tccutil reset All app.mydock.myDock
   ```

</details>

### If the macOS Dock does not come back

myDock hides the macOS Dock by turning on its auto-hide with a very long delay, and undoes that
when it quits. If myDock was killed abruptly (a crash, a power cut) and the macOS Dock does not
show up, open myDock again and quit it from its menu, or restore it by hand:

```bash
defaults delete com.apple.dock autohide-delay
```

```bash
defaults write com.apple.dock autohide -bool false
```

```bash
killall Dock
```

(If you used auto-hide on the macOS Dock yourself, change `false` to `true`.)

## Manual install

If you would rather not use `install.sh`:

```bash
git clone https://github.com/mdbep/myDock.git
```

```bash
cd myDock
```

```bash
./build.sh
```

This leaves the app at `build/myDock.app`. Drag it to the Applications folder and open it.
`./build.sh --run` builds it and opens it straight from `build/`, without installing.

## If something goes wrong

| Symptom | Cause and fix |
| --- | --- |
| `xcode-select: error: tool 'swift' requires Xcode` or `swift: command not found` | Apple's tools are missing: `xcode-select --install` |
| `myDock needs macOS 26 or later` | myDock uses the Liquid Glass of macOS 26 and does not work on earlier versions |
| `myDock needs Swift 6.2 or later` | Update Xcode or the Command Line Tools (System Settings → General → Software Update) |
| `error: … no such module` or SDK errors when building with only the Command Line Tools | Install Xcode 26 from the App Store, open it once and run `sudo xcode-select -s /Applications/Xcode.app` |
| `Cannot write to /Applications` | `MYDOCK_DEST="$HOME/Applications" ./install.sh` |
| `permission denied: ./install.sh` | `chmod +x install.sh build.sh uninstall.sh` |
| The app opens but I see nothing | Look at the bottom edge of the screen and at the Dock icon in the menu bar. If myDock's auto-hide is on, move the pointer to the bottom edge |
| I see two Docks | Turn on Settings → Comportamiento → **Ocultar el Dock de macOS** (Hide the macOS Dock) |

More cases in [Troubleshooting](troubleshooting.md).
