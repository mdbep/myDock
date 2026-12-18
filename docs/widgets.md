# Widgets

The 22 widgets in myDock: what each one shows, in which sizes, what you can configure and where
the data comes from.

[← Back to the README](../README.md)

The app's interface is in Spanish. Each widget is listed with its name in the app first and the
translation after it; labels in **bold** are quoted as they appear on screen.

- [How they work](#how-they-work)
- [Time and calendar](#time-and-calendar): [Reloj](#reloj-clock) · [Reloj mundial](#reloj-mundial-world-clock) · [Calendario](#calendario-calendar) · [Agenda](#agenda) · [Cuenta atrás](#cuenta-atrás-countdown) · [Temporizador](#temporizador-timer)
- [Live data](#live-data): [Cripto](#cripto-crypto) · [Bolsa](#bolsa-stocks) · [Divisas](#divisas-currencies) · [Tiempo](#tiempo-weather) · [Uso de Claude](#uso-de-claude-claude-usage)
- [System](#system): [Sistema](#sistema-cpu-and-memory) · [Red](#red-network) · [Disco](#disco-disk) · [Batería](#batería-battery) · [Sonido](#sonido-sound) · [Cafeína](#cafeína-caffeine)
- [Tools](#tools): [Reproduciendo](#reproduciendo-now-playing) · [Nota](#nota-note) · [Portapapeles](#portapapeles-clipboard) · [Acción rápida](#acción-rápida-quick-action) · [Foto](#foto-photo)
- [Summary](#summary)

## How they work

**Adding.** Right-click an empty spot on the Dock → **Añadir widget** (Add widget), or use the
gallery (myDock's menu bar icon → **Galería de widgets…**). In the gallery you can search, filter
by family, press **Añadir** (Add) or drag the card to the spot on the Dock where you want it.

<img src="images/settings-widgets.png" width="560" alt="Widget gallery">

**Sizes.** Each widget takes one to four slots: **Compacto** (Compact), **Mediano** (Medium),
**Ancho** (Wide) and **Extra ancho** (Extra wide). Not all of them have all four. Change it with
right-click → **Tamaño** (Size), or from the widget's panel (**Tamaño en el Dock**).

<img src="images/sizes-weather.png" width="640" alt="The Weather widget in its four sizes">

**One click opens the panel.** That is where the detail, the options and the trash button to
remove it are. There are three exceptions: **Cafeína** toggles on click, **Acción rápida** runs its
action (if you have not configured it yet, it opens the panel), and **Cripto**, **Bolsa** and
**Divisas** fetch the price right then as well as opening the panel.

**Right-click.** All of them have **Configurar…** (Configure), **Duplicar** (Duplicate), **Tamaño**
(Size) and **Quitar widget** (Remove widget). Some add quick actions on top (for example,
**Empezar**, Start, on the Timer).

**Style.** In Settings → Apariencia → **Estilo de los widgets** (Widget style) you choose between
**Vívido** (each widget in its own color, like one more icon) and **Cristal** (they blend into the
Dock).

**Refreshing.** A widget only refreshes while it is visible: on the Dock, in its panel or in the
gallery.

## Time and calendar

<img src="images/widgets-time.png" alt="Digital clock, analog clock, World clock, Calendar, Countdown and Timer" width="100%">

### Reloj (Clock)

The time in large type, digital or analog.

| | |
| --- | --- |
| Sizes | Compact, Medium (default), Wide, Extra wide |
| Shows | Compact: hours and minutes. Medium: time and short date. Wide: weekday and full date. Extra wide: also the week number and the day of the year |
| Options | **Formato de 24 horas** (24-hour format), **Mostrar segundos** (Show seconds), **Esfera analógica** (Analog face) |
| Data | The Mac's clock |

### Reloj mundial (World clock)

The time in several cities at once.

| | |
| --- | --- |
| Sizes | Compact, Medium, Wide (default), Extra wide |
| Shows | As many cities as slots it takes: one in Compact, four in Extra wide. Each with a sun or a moon depending on whether it is day or night there |
| Options | **Añadir ciudad** (Add city; 38 cities, up to four), remove cities, **24 h**. The panel shows each city's time difference |
| Default | New York, London and Tokyo |
| Data | The system's time zones |

### Calendario (Calendar)

Today and the week, at a glance.

| | |
| --- | --- |
| Sizes | Compact (default), Medium, Wide |
| Shows | Compact: weekday and day number. Medium: also the month and a strip of the week with today marked. Wide: the week with its letters and numbers |
| Panel | The whole month and the **Abrir Calendario** (Open Calendar) button |
| Data | The system date. It does not read your events, so it asks for no permission |

### Agenda

Your upcoming calendar events.

| | |
| --- | --- |
| Sizes | Medium, Wide (default), Extra wide |
| Shows | Medium: the next event. Wide and Extra wide: the next two |
| Panel | Up to seven events from the next two weeks, with time and location, and **Abrir Calendario** |
| Data | The system's calendars (all of them). It refreshes every two minutes and when an event changes |
| Permission | **Calendar.** Click the widget → **Conectar calendario** (Connect calendar). It only reads the events and they do not leave the Mac |

### Cuenta atrás (Countdown)

The days left until a date.

| | |
| --- | --- |
| Sizes | Compact, Medium (default), Wide |
| Shows | The number and the unit (days, hours or minutes). Medium adds the title and Wide adds the full date. If the date has passed, it counts the time since |
| Options | Title, **Fecha** (date and time) and the presets **Año nuevo** (New Year), **Navidad** (Christmas) and **En 30 días** (In 30 days) |
| Default | New Year |

### Temporizador (Timer)

Pomodoro and countdowns in one click.

| | |
| --- | --- |
| Sizes | Compact, Medium (default), Wide |
| Shows | Compact: progress ring and time. Medium: time, bar and a start or pause button. Wide: also a reset button |
| Options | **Duración** (Duration): 5, 10, 15, 25, 45 or 60 minutes, or any value from 1 to 600 |
| Right-click | **Empezar** / **Pausar** (Start / Pause), **Reiniciar** (Reset) |
| When it ends | A sound plays |
| Keep in mind | A running timer is lost when you quit myDock |

## Live data

<img src="images/widgets-live.png" alt="Crypto, Stocks, Currencies, Weather and Claude usage" width="100%">

Cripto, Bolsa and Divisas refresh by themselves every minute, and right away when you click the
widget or press **Actualizar** (Refresh) in the panel, which says how long ago they were updated.

### Cripto (Crypto)

Live price of Bitcoin or any other crypto.

| | |
| --- | --- |
| Sizes | Compact, Medium (default), Wide, Extra wide |
| Shows | Compact: symbol, abbreviated price and change. Medium and Wide: full price and chart. Extra wide: also the high and the low |
| Options | Shortcuts to BTC, ETH, SOL, XRP, ADA and DOGE; **Buscar otra moneda…** (Search another coin; any coin on CoinGecko); **Divisa** (Currency): EUR, USD or GBP |
| Default | Bitcoin in euros |
| Data | CoinGecko supplies the name, the 24-hour change and the chart of the last 36 hours. Its free price runs a minute or two behind, so the price shown comes from Yahoo Finance. If CoinGecko rate-limits the requests, everything comes from Yahoo Finance |

<img src="images/detail-crypto.png" width="420" alt="Crypto widget panel">

### Bolsa (Stocks)

Quote for a stock or an index.

| | |
| --- | --- |
| Sizes | Compact, Medium (default), Wide, Extra wide |
| Shows | The same as Cripto: symbol, price, change and the session's chart |
| Options | Shortcuts to AAPL, NVDA, TSLA, MSFT, S&P 500 and IBEX 35; **Buscar empresa o símbolo…** (Search company or symbol) |
| Default | AAPL |
| Data | Yahoo Finance, today's session. The change is measured against the previous close, and the currency is that of the stock's market |

### Divisas (Currencies)

Exchange rate between two currencies.

| | |
| --- | --- |
| Sizes | Compact, Medium (default), Wide |
| Shows | The pair (for example, EUR/USD), the rate, the change and the chart |
| Options | Two currencies chosen from 16, a button to swap them and a calculator (**Cantidad**, Amount) |
| Default | Euro to US dollar |
| Data | Yahoo Finance. It is the market rate: your bank may apply a different one |

### Tiempo (Weather)

Temperature and forecast for your city.

| | |
| --- | --- |
| Sizes | Compact, Medium (default), Wide, Extra wide |
| Shows | Compact: icon and temperature. Medium: high, low and city. Wide: also the conditions. Extra wide: also the next three days |
| Panel | Five-day forecast |
| Options | **Unidades** (Units; °C or °F) and **Cambiar de ciudad…** (Change city) |
| Default | The city is guessed from the Mac's time zone (for example, Madrid for "Europe/Madrid"). It does not use your location and does not ask for that permission |
| Data | Open-Meteo, every 15 minutes |

<img src="images/detail-weather.png" width="420" alt="Weather widget panel">

### Uso de Claude (Claude usage)

Tokens spent in Claude Code and when your five-hour window resets.

| | |
| --- | --- |
| Sizes | Compact, Medium, Wide (default), Extra wide |
| Shows | Compact: a ring with the time left or the percentage free. Medium: the window's tokens and when it resets. Wide: also today's tokens and cost. Extra wide: also the 24-hour chart |
| Panel | Replies in the window, usage today and over the last seven days, most used model and 24-hour chart |
| Options | **Tope por ventana** (Cap per window), in millions of tokens. With a cap, the widget shows the percentage free; without one, the time |
| Data | It adds up, on your Mac, the tokens in the Claude Code logs (`~/.claude/projects` and `~/.config/claude/projects`, last eight days). It uses neither the network nor credentials. Every minute |

> [!NOTE]
> Anthropic does not publish the remaining quota of a subscription, so the percentage free is
> worked out against the cap you choose. The cost is the equivalent at API prices, calculated with
> an approximate table built into the app: it is not your bill.

<img src="images/sizes-claude.png" width="640" alt="The Claude usage widget in its four sizes">

<img src="images/detail-claude.png" width="380" alt="Claude usage widget panel">

The figures in these two images are sample data.

## System

<img src="images/widgets-system.png" alt="System, Network, Disk, Battery, Sound and Caffeine" width="80%">

### Sistema (CPU and memory)

CPU and memory usage in real time.

| | |
| --- | --- |
| Sizes | Compact, Medium (default), Wide |
| Shows | Compact: CPU ring. Medium: CPU and RAM bars. Wide: also the CPU chart for the last minute |
| Panel | Processor, memory in use and **Abrir Monitor de Actividad** (Open Activity Monitor) |
| Data | System statistics, every two seconds |

### Red (Network)

Download and upload speed right now.

| | |
| --- | --- |
| Sizes | Compact, Medium (default), Wide |
| Shows | Download and upload. Wide adds the download chart |
| Panel | Download, upload, chart of the last minute and **Ajustes de red** (Network settings) |
| Data | Wi-Fi and Ethernet added together, every two seconds. It does not count VPN or internal traffic |

### Disco (Disk)

Free space on your Mac.

| | |
| --- | --- |
| Sizes | Compact (default), Medium |
| Shows | A ring with the free GB; Medium adds the total capacity. The ring turns yellow above 75% used and red above 90% |
| Panel | Free, used, capacity and **Gestionar almacenamiento** (Manage storage) |
| Data | The startup disk, at most once a minute |

### Batería (Battery)

Level, charging state and time remaining.

| | |
| --- | --- |
| Sizes | Compact (default), Medium, Wide |
| Shows | Compact: a ring with the percentage. Medium: also the state (charging, plugged in, on battery). Wide: also the time remaining |
| Panel | Percentage, state, time remaining and **Ajustes de batería** (Battery settings) |
| No battery | On a desktop Mac it shows a plug |

### Sonido (Sound)

Volume and mute without leaving the Dock.

| | |
| --- | --- |
| Sizes | Compact, Medium (default), Wide |
| Shows | Compact: a ring with the volume. Medium and Wide: a mute button and a bar you drag to change the volume without opening anything |
| Panel | Mute, volume control, name of the audio output and **Ajustes de sonido** (Sound settings) |
| Right-click | **Silenciar** / **Activar sonido** (Mute / Unmute) |
| Keep in mind | Some outputs (certain displays and HDMI devices) do not let the Mac adjust the volume |

### Cafeína (Caffeine)

Keeps the Mac awake in one click.

| | |
| --- | --- |
| Sizes | Compact (default), Medium |
| Click | Turns it on or off directly |
| Shows | A cup, full and orange when it is on. Medium adds how long it has been on |
| Effect | While it is on, the display does not turn off by itself |
| Keep in mind | It turns off when you quit myDock. If you have several Cafeína widgets, they share the same state |

## Tools

<img src="images/widgets-tools.png" alt="Now playing, Note and Quick action" width="50%">

### Reproduciendo (Now playing)

Artwork and controls for Spotify and Music.

| | |
| --- | --- |
| Sizes | Compact, Medium, Wide (default), Extra wide |
| Shows | Compact: artwork. Medium: also pause and next. Wide: also title and artist. Extra wide: also previous. The background takes the color of the artwork |
| Panel | Artwork, title, artist, album, controls and **Abrir Spotify** or **Abrir Música** (Open Spotify / Open Music) |
| Right-click | **Reproducir / Pausar** (Play / Pause), **Siguiente** (Next) |
| Works with | Spotify and Apple Music. macOS no longer lets other apps read what is playing elsewhere |
| Permission | **Automation**, the first time you use the controls. Without it, the widget still shows what is playing, but the buttons do nothing |
| Data | The song arrives through system notifications. The artwork is looked up on Spotify (oEmbed) or iTunes Search |

<img src="images/detail-music.png" width="420" alt="Now playing widget panel">

### Nota (Note)

A sticky note always in view.

| | |
| --- | --- |
| Sizes | Compact, Medium (default), Wide, Extra wide |
| Options | The text and six colors: yellow, pink, blue, green, purple and dark. A button copies the note |
| Right-click | **Copiar nota** (Copy note) |
| Keep in mind | The text is stored unencrypted in the configuration file. Do not write passwords in it |

### Portapapeles (Clipboard)

History of what you copied last.

| | |
| --- | --- |
| Sizes | Compact, Medium (default), Wide |
| Shows | Compact: how many items there are. Medium and Wide: the last text copied |
| Panel | The history. Clicking an entry copies it again; you can also delete one or all of them |
| Right-click | **Borrar historial** (Clear history) |
| What it keeps | Text only, up to 30 entries, and only in memory: it is cleared when you quit myDock. It ignores what password managers mark as confidential |
| Keep in mind | It only records what you copy while the widget is on the Dock |

### Acción rápida (Quick action)

Runs a shortcut from Shortcuts, a web address or a folder.

| | |
| --- | --- |
| Sizes | Compact (default), Medium |
| Click | Runs the action. If it is not configured yet, it opens the panel |
| Kinds | **Atajo** (a shortcut from the Shortcuts app), **Web** (an address; `mailto:` works too) or **Archivo o app** (any file, folder or app) |
| Options | Name, icon (24 to choose from), color (8) and a **Probar** (Test) button |
| Right-click | **Ejecutar** (Run). To get back to the panel: **Configurar…** |

### Foto (Photo)

Your favorite picture, framed on the Dock.

| | |
| --- | --- |
| Sizes | Compact (default), Medium, Wide |
| Options | **Elegir foto…** (Choose photo) and **Quitar** (Remove) |
| Keep in mind | myDock keeps its own copy of the image, so you can move or delete the original. myDock's backup does not include the photos |

## Summary

| Widget | Family | Sizes | Default | Network | Permission |
| --- | --- | :---: | --- | --- | --- |
| Reloj (Clock) | Time and calendar | 1–4 | Medium | — | — |
| Reloj mundial (World clock) | Time and calendar | 1–4 | Wide | — | — |
| Calendario (Calendar) | Time and calendar | 1–3 | Compact | — | — |
| Agenda | Time and calendar | 2–4 | Wide | — | Calendar |
| Cuenta atrás (Countdown) | Time and calendar | 1–3 | Medium | — | — |
| Temporizador (Timer) | Time and calendar | 1–3 | Medium | — | — |
| Cripto (Crypto) | Live data | 1–4 | Medium | CoinGecko, Yahoo Finance | — |
| Bolsa (Stocks) | Live data | 1–4 | Medium | Yahoo Finance | — |
| Divisas (Currencies) | Live data | 1–3 | Medium | Yahoo Finance | — |
| Tiempo (Weather) | Live data | 1–4 | Medium | Open-Meteo | — |
| Uso de Claude (Claude usage) | Live data | 1–4 | Wide | — | — |
| Sistema (CPU and memory) | System | 1–3 | Medium | — | — |
| Red (Network) | System | 1–3 | Medium | — | — |
| Disco (Disk) | System | 1–2 | Compact | — | — |
| Batería (Battery) | System | 1–3 | Compact | — | — |
| Sonido (Sound) | System | 1–3 | Medium | — | — |
| Cafeína (Caffeine) | System | 1–2 | Compact | — | — |
| Reproduciendo (Now playing) | Tools | 1–4 | Wide | Spotify, iTunes (artwork) | Automation |
| Nota (Note) | Tools | 1–4 | Medium | — | — |
| Portapapeles (Clipboard) | Tools | 1–3 | Medium | — | — |
| Acción rápida (Quick action) | Tools | 1–2 | Compact | — | — |
| Foto (Photo) | Tools | 1–3 | Compact | — | — |

Exactly what is sent to each service is in
[Permissions and privacy](permissions-and-privacy.md#what-goes-over-the-network).
