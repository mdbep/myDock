# Permissions and privacy

Which macOS permissions myDock can ask for, what each one is for, what data goes over the network
and what it stores on your Mac.

[← Back to the README](../README.md)

- [In short](#in-short)
- [Permissions](#permissions)
- [What goes over the network](#what-goes-over-the-network)
- [What is stored on your Mac](#what-is-stored-on-your-mac)
- [Things worth knowing](#things-worth-knowing)

## In short

- myDock **works with no permissions at all**. Each one is requested only when you use the feature
  that needs it.
- **No accounts, no keys, no telemetry, no analytics.** No update checks either.
- The data widgets query **free public services**. What they send is the minimum needed to answer:
  a ticker, a city or a song name.
- **It does not use your location.** The weather city is guessed from the Mac's time zone.
- You can verify all of this: the code is in this repository.

## Permissions

| Permission | Feature that needs it | Without it |
| --- | --- | --- |
| **Screen Recording** | Window previews (titles and thumbnails) · minimizing into the app icon | No previews, and minimizing shows the macOS animation. Everything else works |
| **Accessibility** | Reserving the Dock's space · close button in the previews · jumping precisely to a specific window · minimizing into the app icon | Maximized windows end up behind the Dock, there is no close button, and minimizing shows the macOS animation |
| **Calendar** | The Agenda widget | The widget invites you to connect the calendar |
| **Automation** (Spotify, Music) | Playback buttons in the Reproduciendo (Now playing) widget | The widget shows what is playing, but the buttons do nothing |
| **Automation** (Finder) | **Vaciar papelera…** (Empty Trash) | The Trash is not emptied from myDock |

myDock **does not ask** for location, microphone, camera, contacts or Full Disk Access.

### How to grant them

- **Screen Recording.** The first time you rest the pointer on an app with several windows, myDock
  explains it in a card with the **Permitir…** (Allow) button. Also in myDock's Settings →
  Comportamiento (Behavior) → Ventanas (Windows). In macOS: System Settings → Privacy & Security →
  Screen & System Audio Recording.
- **Accessibility.** myDock's Settings → Comportamiento → Ventanas → **Permitir…**. In macOS:
  System Settings → Privacy & Security → Accessibility.
- **Calendar.** Click the Agenda widget → **Conectar calendario** (Connect calendar).
- **Automation.** macOS asks the first time you use the music controls or empty the Trash.

After you grant Screen Recording or Accessibility, macOS may ask you to reopen myDock.

### What each one is used for, exactly

- **Screen Recording:** myDock captures the windows of the app under the pointer to draw the
  thumbnails. They stay in memory while the card is open: they are not saved to disk and do not
  leave the Mac. When you minimize a window with **Minimizar hacia el icono de la app** on, it
  takes one picture of that window and one of each display and shows them for about half a second
  to draw the animation. The display pictures are discarded right away; the window's picture
  stays in memory while the window is minimized, to draw the way back, and is never saved to
  disk.
- **Accessibility:** to change the height of windows that reach the bottom edge, to press a
  window's close button and to bring a specific window to the front. To minimize into the app
  icon, it checks whether a click landed on a window's yellow button and watches for ⌘M; no other
  key is looked at. It does not read the contents of windows or what you type.
- **Calendar:** it reads the events of the next two weeks. It does not modify or send them.
- **Automation:** it sends Spotify and Music the play, pause, next and previous commands, and asks
  them what is playing. It sends Finder the command to empty the Trash.

### If a permission shows as on but does not work

macOS stores each permission tied to the app's signature. If System Settings shows myDock as
enabled but the feature does not work, the permission belongs to an earlier build: select it in
the list, remove it with "−" and grant it again. With Screen Recording, also reopen myDock. The
app warns about this in the permission card itself.

With this repository's `build.sh` it should not happen: it signs the app so that the permission
still applies after rebuilding. The details are in
[Development](development.md#signing-and-permissions).

## What goes over the network

All connections are HTTPS, and none carries a key, an account or an identifier of yours.

| Service | Used by | What is sent | How often |
| --- | --- | --- | --- |
| `api.coingecko.com` | Cripto (Crypto) | The coin, the currency and what you type in the search field | Every minute |
| `query1.finance.yahoo.com` | Bolsa (Stocks), Divisas (Currencies) and the Cripto price | The ticker or the currency pair, and what you type in the search field | Every minute |
| `api.open-meteo.com` | Tiempo (Weather) | The coordinates of the chosen city | Every 15 minutes |
| `geocoding-api.open-meteo.com` | Tiempo (Weather) | The city name you search for. If the widget has no city yet, the one from the Mac's time zone (for example, "Madrid") | On search |
| `open.spotify.com` | Reproduciendo (Now playing) | The ID of the Spotify track that is playing, to request its artwork | When the track changes |
| `itunes.apple.com` | Reproduciendo (Now playing) | The track's artist and title, to look up its artwork | When the track changes |

The artwork image is downloaded from the address Spotify or Apple return.

As with any connection, those services see your IP address. myDock sends them nothing beyond what
is in the table.

### When it connects

A widget only requests data while it is visible: on the Dock, in its panel or in the gallery.
There are three cases worth knowing about:

- **Freshly installed**, the Dock comes with a Cripto widget (Bitcoin in euros), so it queries
  CoinGecko and Yahoo Finance every minute until you remove it.
- **With Settings open**, the Appearance preview includes a Cripto widget, and the gallery draws
  all 22 widgets with their default values. While those screens are open, Bitcoin, AAPL, EUR/USD
  and the weather for your time zone's city are queried.
- **Artwork** is looked up every time the track changes in Spotify or Music while myDock is
  running, **even if the Reproduciendo widget is not on the Dock**.

If you want myDock not to connect to anything, remove the Cripto, Bolsa, Divisas and Tiempo
widgets. The artwork lookups cannot be turned off today without changing the code.

The **Acción rápida** (Quick action) widget of the Web kind just hands the address to your
browser. **Uso de Claude** (Claude usage) does not use the network.

## What is stored on your Mac

| Where | What |
| --- | --- |
| `~/Library/Application Support/myDock/config.json` | Your Dock: apps, folders, widgets with their options and all the settings |
| `~/Library/Application Support/myDock/Photos/` | The copies of the images in the Foto (Photo) widget |
| Preferences of `app.mydock.myDock` | Minor details: folder view and sorting, which display the Dock is on, hints already seen and the macOS Dock's original values while it is hidden |
| `com.apple.dock` (`autohide` and `autohide-delay`) | Only while "Hide the macOS Dock" is on. They are restored on quit |

**In memory only** (lost on quit): the Clipboard history, running timers, prices, weather and
window thumbnails.

The **Uso de Claude** widget reads the Claude Code logs (`~/.claude/projects` and
`~/.config/claude/projects`) to add up tokens. It does not modify or copy them.

`./uninstall.sh` deletes everything in the table and revokes the permissions.

## Things worth knowing

- **Notes are stored unencrypted.** The text of the Nota (Note) widget sits as-is in
  `config.json`. Do not use it for passwords.
- **The Clipboard** widget only keeps text, up to 30 entries, and only while the widget is
  visible. It ignores what password managers mark as confidential or transient, and 1Password
  entries.
- **The backup** (`myDock.json`) contains the same as `config.json`, notes included. Keep that in
  mind if you share it.
- **Local signing.** By default, `build.sh` signs the app declaring its identifier as the
  requirement. In exchange for not losing permissions on rebuild, on your Mac any program signed
  with that same identifier would meet the requirement. `MYDOCK_STRICT_SIGN=1 ./build.sh` uses the
  plain local signature. See [Development](development.md#signing-and-permissions).
- **Private macOS interfaces.** Some features (the glass, full screen, notification badges) use
  interfaces Apple does not document. They send no data anywhere; the risk is that they stop
  working in a future release. See [Development](development.md#private-macos-interfaces).
