import SwiftUI

// MARK: - Widgets

enum WidgetCategory: String, CaseIterable, Identifiable {
    case time, live, system, tools
    var id: String { rawValue }
    var title: String {
        switch self {
        case .time: "Tiempo y agenda"
        case .live: "Datos en vivo"
        case .system: "Sistema"
        case .tools: "Herramientas"
        }
    }
    var symbol: String {
        switch self {
        case .time: "clock"
        case .live: "chart.line.uptrend.xyaxis"
        case .system: "cpu"
        case .tools: "wand.and.stars"
        }
    }
}

struct WidgetMeta {
    var title: String
    var blurb: String
    var symbol: String
    var tint: Color
    /// Anchos permitidos, medidos en "iconos".
    var spans: [Int]
    var defaultSpan: Int
    var category: WidgetCategory
    /// Palabras extra para el buscador de la galería.
    var keywords: String = ""
}

enum WidgetKind: String, Codable, CaseIterable, Identifiable {
    case clock, worldClock, calendar, events, countdown, timer
    case crypto, stock, fx, weather, claude
    case system, network, disk, battery, volume, caffeine
    case nowPlaying, note, clipboard, shortcut, photo

    var id: String { rawValue }

    var meta: WidgetMeta {
        switch self {
        case .clock:
            WidgetMeta(title: "Reloj", blurb: "La hora en grande, digital o analógica.", symbol: "clock.fill",
                       tint: .orange, spans: [1, 2, 3, 4], defaultSpan: 2, category: .time, keywords: "hora fecha")
        case .worldClock:
            WidgetMeta(title: "Reloj mundial", blurb: "La hora en varias ciudades a la vez.", symbol: "globe.europe.africa.fill",
                       tint: .blue, spans: [1, 2, 3, 4], defaultSpan: 3, category: .time, keywords: "zona horaria ciudades")
        case .calendar:
            WidgetMeta(title: "Calendario", blurb: "El día de hoy y la semana, de un vistazo.", symbol: "calendar",
                       tint: .red, spans: [1, 2, 3], defaultSpan: 1, category: .time, keywords: "fecha mes semana")
        case .events:
            WidgetMeta(title: "Agenda", blurb: "Tus próximos eventos del calendario.", symbol: "calendar.badge.clock",
                       tint: Color(red: 1.0, green: 0.35, blue: 0.3), spans: [2, 3, 4], defaultSpan: 3, category: .time, keywords: "eventos reuniones citas")
        case .countdown:
            WidgetMeta(title: "Cuenta atrás", blurb: "Los días que faltan para una fecha.", symbol: "hourglass",
                       tint: .purple, spans: [1, 2, 3], defaultSpan: 2, category: .time, keywords: "dias faltan vacaciones evento")
        case .timer:
            WidgetMeta(title: "Temporizador", blurb: "Pomodoro y cuentas regresivas con un clic.", symbol: "timer",
                       tint: Color(red: 1.0, green: 0.42, blue: 0.21), spans: [1, 2, 3], defaultSpan: 2, category: .time, keywords: "pomodoro cronometro concentracion")
        case .crypto:
            WidgetMeta(title: "Cripto", blurb: "Precio en vivo de Bitcoin o cualquier cripto.", symbol: "bitcoinsign.circle.fill",
                       tint: Color(red: 0.97, green: 0.58, blue: 0.10), spans: [1, 2, 3, 4], defaultSpan: 2, category: .live, keywords: "bitcoin btc ethereum precio")
        case .stock:
            WidgetMeta(title: "Bolsa", blurb: "Cotización de una acción o índice.", symbol: "chart.line.uptrend.xyaxis",
                       tint: .green, spans: [1, 2, 3, 4], defaultSpan: 2, category: .live, keywords: "acciones stock indice")
        case .fx:
            WidgetMeta(title: "Divisas", blurb: "Tipo de cambio entre dos monedas.", symbol: "eurosign.arrow.circlepath",
                       tint: .teal, spans: [1, 2, 3], defaultSpan: 2, category: .live, keywords: "euro dolar cambio moneda")
        case .weather:
            WidgetMeta(title: "Tiempo", blurb: "Temperatura y previsión de tu ciudad.", symbol: "cloud.sun.fill",
                       tint: .cyan, spans: [1, 2, 3, 4], defaultSpan: 2, category: .live, keywords: "clima lluvia temperatura prevision")
        case .claude:
            WidgetMeta(title: "Uso de Claude", blurb: "Tokens gastados en Claude Code y cuándo se reinicia tu ventana.", symbol: "sparkle",
                       tint: Color(red: 0.85, green: 0.47, blue: 0.34), spans: [1, 2, 3, 4], defaultSpan: 3, category: .live, keywords: "claude code tokens limite ia anthropic")
        case .system:
            WidgetMeta(title: "Sistema", blurb: "Uso de CPU y memoria en tiempo real.", symbol: "cpu.fill",
                       tint: .indigo, spans: [1, 2, 3], defaultSpan: 2, category: .system, keywords: "cpu ram memoria procesador")
        case .network:
            WidgetMeta(title: "Red", blurb: "Velocidad de bajada y subida ahora mismo.", symbol: "arrow.up.arrow.down.circle.fill",
                       tint: Color(red: 0.2, green: 0.6, blue: 1.0), spans: [1, 2, 3], defaultSpan: 2, category: .system, keywords: "internet wifi velocidad descarga")
        case .disk:
            WidgetMeta(title: "Disco", blurb: "Espacio libre en tu Mac.", symbol: "internaldrive.fill",
                       tint: .gray, spans: [1, 2], defaultSpan: 1, category: .system, keywords: "almacenamiento espacio ssd")
        case .battery:
            WidgetMeta(title: "Batería", blurb: "Nivel, estado de carga y tiempo restante.", symbol: "battery.75percent",
                       tint: .mint, spans: [1, 2, 3], defaultSpan: 1, category: .system, keywords: "carga energia")
        case .volume:
            WidgetMeta(title: "Sonido", blurb: "Volumen y silencio sin salir del Dock.", symbol: "speaker.wave.2.fill",
                       tint: Color(red: 0.55, green: 0.45, blue: 0.95), spans: [1, 2, 3], defaultSpan: 2, category: .system, keywords: "volumen audio silenciar altavoz")
        case .caffeine:
            WidgetMeta(title: "Cafeína", blurb: "Evita que el Mac se duerma con un clic.", symbol: "cup.and.saucer.fill",
                       tint: .brown, spans: [1, 2], defaultSpan: 1, category: .system, keywords: "reposo despierto pantalla amphetamine")
        case .nowPlaying:
            WidgetMeta(title: "Reproduciendo", blurb: "Carátula y controles de Spotify y Música.", symbol: "music.note",
                       tint: .pink, spans: [1, 2, 3, 4], defaultSpan: 3, category: .tools, keywords: "musica spotify cancion play")
        case .note:
            WidgetMeta(title: "Nota", blurb: "Un pósit siempre a la vista.", symbol: "note.text",
                       tint: .yellow, spans: [1, 2, 3, 4], defaultSpan: 2, category: .tools, keywords: "postit texto recordatorio apunte")
        case .clipboard:
            WidgetMeta(title: "Portapapeles", blurb: "Historial de lo último que has copiado.", symbol: "doc.on.clipboard.fill",
                       tint: Color(red: 0.3, green: 0.75, blue: 0.55), spans: [1, 2, 3], defaultSpan: 2, category: .tools, keywords: "copiar pegar historial clipboard")
        case .shortcut:
            WidgetMeta(title: "Acción rápida", blurb: "Lanza un atajo de Atajos, una web o una carpeta.", symbol: "bolt.fill",
                       tint: Color(red: 0.25, green: 0.5, blue: 1.0), spans: [1, 2], defaultSpan: 1, category: .tools, keywords: "atajos shortcuts url enlace boton lanzador")
        case .photo:
            WidgetMeta(title: "Foto", blurb: "Tu imagen favorita, enmarcada en el Dock.", symbol: "photo.fill",
                       tint: Color(red: 0.95, green: 0.4, blue: 0.6), spans: [1, 2, 3], defaultSpan: 1, category: .tools, keywords: "imagen marco fotografia")
        }
    }

    var title: String { meta.title }
    var blurb: String { meta.blurb }
    var symbol: String { meta.symbol }
    var tint: Color { meta.tint }
    var spans: [Int] { meta.spans }
    var defaultSpan: Int { meta.defaultSpan }
    var category: WidgetCategory { meta.category }

    /// Un clic actúa directamente (sin abrir el panel); el panel sigue en el menú contextual.
    var actsOnClick: Bool { self == .caffeine || self == .shortcut }
}

struct WidgetConfig: Codable, Equatable {
    var kind: WidgetKind
    var span: Int

    // Reloj
    var use24h = true
    var showSeconds = false
    var analog = false

    // Reloj mundial (identificadores de zona horaria)
    var zones = ["America/New_York", "Europe/London", "Asia/Tokyo"]

    // Cripto
    var coinID = "bitcoin"
    var coinSymbol = "BTC"
    var currency = "eur"

    // Bolsa
    var stockSymbol = "AAPL"

    // Divisas
    var fxBase = "EUR"
    var fxQuote = "USD"

    // Tiempo
    var city = ""
    var latitude = 0.0
    var longitude = 0.0
    var fahrenheit = false

    // Cuenta atrás
    var countdownTitle = "Año nuevo"
    var countdownDate = WidgetConfig.nextNewYear

    // Temporizador
    var timerMinutes = 25

    // Nota
    var noteText = ""
    var noteColor = "yellow"

    // Uso de Claude: tope orientativo de la ventana de 5 h, en millones de tokens (0 = sin tope).
    var claudeLimit = 0.0

    // Acción rápida
    var actionKind = "url"
    var actionValue = ""
    var actionLabel = ""
    var actionSymbol = "bolt.fill"
    var actionColor = "blue"

    // Foto
    var photoPath = ""

    static var nextNewYear: Double {
        let calendar = Calendar.current
        let year = calendar.component(.year, from: Date()) + 1
        return (calendar.date(from: DateComponents(year: year, month: 1, day: 1)) ?? Date()).timeIntervalSince1970
    }

    init(kind: WidgetKind, span: Int? = nil) {
        self.kind = kind
        self.span = span ?? kind.defaultSpan
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        kind = try c.decode(WidgetKind.self, forKey: .kind)
        let d = WidgetConfig(kind: kind)
        span = c.value(.span, kind.defaultSpan)
        if !kind.spans.contains(span) { span = kind.defaultSpan }
        use24h = c.value(.use24h, d.use24h)
        showSeconds = c.value(.showSeconds, d.showSeconds)
        analog = c.value(.analog, d.analog)
        zones = c.value(.zones, d.zones)
        coinID = c.value(.coinID, d.coinID)
        coinSymbol = c.value(.coinSymbol, d.coinSymbol)
        currency = c.value(.currency, d.currency)
        stockSymbol = c.value(.stockSymbol, d.stockSymbol)
        fxBase = c.value(.fxBase, d.fxBase)
        fxQuote = c.value(.fxQuote, d.fxQuote)
        city = c.value(.city, d.city)
        latitude = c.value(.latitude, d.latitude)
        longitude = c.value(.longitude, d.longitude)
        fahrenheit = c.value(.fahrenheit, d.fahrenheit)
        countdownTitle = c.value(.countdownTitle, d.countdownTitle)
        countdownDate = c.value(.countdownDate, d.countdownDate)
        timerMinutes = c.value(.timerMinutes, d.timerMinutes)
        noteText = c.value(.noteText, d.noteText)
        noteColor = c.value(.noteColor, d.noteColor)
        claudeLimit = c.value(.claudeLimit, d.claudeLimit)
        actionKind = c.value(.actionKind, d.actionKind)
        actionValue = c.value(.actionValue, d.actionValue)
        actionLabel = c.value(.actionLabel, d.actionLabel)
        actionSymbol = c.value(.actionSymbol, d.actionSymbol)
        actionColor = c.value(.actionColor, d.actionColor)
        photoPath = c.value(.photoPath, d.photoPath)
    }
}

extension KeyedDecodingContainer {
    /// Decodifica con valor por defecto, para que la configuración sobreviva a versiones nuevas.
    func value<T: Decodable>(_ key: Key, _ fallback: T) -> T {
        ((try? decodeIfPresent(T.self, forKey: key)) ?? nil) ?? fallback
    }
}

// MARK: - Elementos del Dock

struct DockItem: Identifiable, Codable, Equatable {
    enum Kind: Codable, Equatable {
        case app(URL)
        case file(URL)
        case widget(WidgetConfig)
        case spacer
    }

    var id = UUID()
    var kind: Kind

    var widget: WidgetConfig? {
        if case .widget(let c) = kind { return c }
        return nil
    }
}

// MARK: - Ajustes

enum GlassStyle: String, Codable, CaseIterable, Identifiable {
    case native, clear, regular
    var id: String { rawValue }
    var title: String {
        switch self {
        case .native: "Nativo"
        case .clear: "Transparente"
        case .regular: "Esmerilado"
        }
    }
}

enum GlassAppearance: String, Codable, CaseIterable, Identifiable {
    case auto, light, dark
    var id: String { rawValue }
    var title: String {
        switch self {
        case .auto: "Automático"
        case .light: "Claro"
        case .dark: "Oscuro"
        }
    }
}

enum DockAlignment: String, Codable, CaseIterable, Identifiable {
    case left, center, right
    var id: String { rawValue }
    var title: String {
        switch self {
        case .left: "Izquierda"
        case .center: "Centro"
        case .right: "Derecha"
        }
    }
}

enum IndicatorStyle: String, Codable, CaseIterable, Identifiable {
    case dot, line, glow
    var id: String { rawValue }
    var title: String {
        switch self {
        case .dot: "Punto"
        case .line: "Raya"
        case .glow: "Brillo"
        }
    }
}

/// Combinaciones de aspecto listas para usar.
enum DockTheme: String, CaseIterable, Identifiable {
    case native, night, frost, aurora, sunset, mint
    var id: String { rawValue }

    var title: String {
        switch self {
        case .native: "Nativo"
        case .night: "Noche"
        case .frost: "Escarcha"
        case .aurora: "Aurora"
        case .sunset: "Atardecer"
        case .mint: "Menta"
        }
    }

    var swatch: [Color] {
        switch self {
        case .native: [Color(white: 0.75), Color(white: 0.5)]
        case .night: [Color(white: 0.22), Color(white: 0.05)]
        case .frost: [Color.white, Color(white: 0.85)]
        case .aurora: [Color(red: 0.45, green: 0.3, blue: 0.95), Color(red: 0.15, green: 0.5, blue: 1.0)]
        case .sunset: [Color(red: 1.0, green: 0.6, blue: 0.2), Color(red: 1.0, green: 0.3, blue: 0.5)]
        case .mint: [Color(red: 0.2, green: 0.85, blue: 0.65), Color(red: 0.1, green: 0.6, blue: 0.7)]
        }
    }

    /// Un tema cambia material, color y estilo; la geometría (esquinas, separación) es del usuario.
    func apply(to s: inout DockSettings) {
        let d = DockSettings()
        s.glass = d.glass; s.tint = d.tint; s.tintStrength = d.tintStrength
        s.glassAppearance = d.glassAppearance; s.dim = d.dim
        switch self {
        case .native: s.widgetStyle = .vivid
        case .night: s.glassAppearance = .dark; s.dim = 0.5; s.widgetStyle = .vivid
        case .frost: s.glass = .regular; s.glassAppearance = .light; s.widgetStyle = .glass
        case .aurora: s.glass = .clear; s.tint = .purple; s.tintStrength = 0.55; s.widgetStyle = .vivid
        case .sunset: s.glass = .clear; s.tint = .orange; s.tintStrength = 0.5; s.widgetStyle = .vivid
        case .mint: s.glass = .clear; s.tint = .green; s.tintStrength = 0.45; s.widgetStyle = .glass
        }
    }

    func matches(_ s: DockSettings) -> Bool {
        var copy = s
        apply(to: &copy)
        return copy == s
    }
}

enum WidgetStyle: String, Codable, CaseIterable, Identifiable {
    case vivid, glass
    var id: String { rawValue }
    var title: String { self == .vivid ? "Vívido" : "Cristal" }
}

enum TintChoice: String, Codable, CaseIterable, Identifiable {
    case none, graphite, blue, purple, pink, orange, green
    var id: String { rawValue }

    var title: String {
        switch self {
        case .none: "Sin tinte"
        case .graphite: "Grafito"
        case .blue: "Azul"
        case .purple: "Violeta"
        case .pink: "Rosa"
        case .orange: "Ámbar"
        case .green: "Menta"
        }
    }

    var color: Color? {
        switch self {
        case .none: nil
        case .graphite: Color(red: 0.12, green: 0.13, blue: 0.16)
        case .blue: Color(red: 0.10, green: 0.42, blue: 1.0)
        case .purple: Color(red: 0.52, green: 0.30, blue: 0.98)
        case .pink: Color(red: 1.0, green: 0.27, blue: 0.55)
        case .orange: Color(red: 1.0, green: 0.60, blue: 0.12)
        case .green: Color(red: 0.16, green: 0.80, blue: 0.62)
        }
    }
}

struct DockSettings: Codable, Equatable {
    /// Devuelve el fondo (material, tinte, forma…) a sus valores de fábrica.
    mutating func resetBackground() {
        let d = DockSettings()
        glass = d.glass; tint = d.tint; tintStrength = d.tintStrength
        glassAppearance = d.glassAppearance; dim = d.dim
        cornerRoundness = d.cornerRoundness; edgeGap = d.edgeGap
    }

    var hasDefaultBackground: Bool {
        var copy = self
        copy.resetBackground()
        return copy == self
    }

    var iconSize = 58.0
    var magnify = true
    var magnification = 1.5
    var glass = GlassStyle.native
    var tint = TintChoice.none
    var tintStrength = 0.35
    var glassAppearance = GlassAppearance.auto
    var dim = 0.0
    /// 0 = esquinas rectas, 1 = cápsula.
    var cornerRoundness = 0.72
    /// Separación entre el Dock y el borde inferior de la pantalla.
    var edgeGap = 6.0
    /// Versión del aspecto guardado: permite migrar ajustes antiguos.
    var styleVersion = 2
    var alignment = DockAlignment.center
    /// Multiplicador de la separación entre iconos.
    var spacing = 1.0
    /// Nombre de la pantalla donde vive el Dock ("" = la principal).
    var screenName = ""
    var indicatorStyle = IndicatorStyle.dot
    var showBadges = true
    /// Refresca el cristal aunque el Dock esté quieto (macOS 26.2+ lo deja con una imagen antigua).
    var liveBackground = true
    /// Miniaturas de las ventanas abiertas al dejar el cursor sobre una app.
    var windowPreviews = true
    /// Acorta las ventanas maximizadas para que no queden detrás del Dock (pide Accesibilidad).
    var reserveSpace = true
    /// Al minimizar, la ventana se cuela en el icono de su app en vez de al Dock escondido de macOS.
    var minimizeToIcon = true
    /// Segundos que tarda en esconderse al apartar el cursor.
    var autoHideDelay = 0.6
    var widgetStyle = WidgetStyle.vivid
    var showLabels = true
    var showIndicators = true
    var showRunning = true
    var showFinder = true
    var showTrash = true
    var bounce = true
    var autoHide = false
    var hideSystemDock = false

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = DockSettings()
        iconSize = c.value(.iconSize, d.iconSize)
        magnify = c.value(.magnify, d.magnify)
        magnification = c.value(.magnification, d.magnification)
        glass = c.value(.glass, d.glass)
        tint = c.value(.tint, d.tint)
        tintStrength = c.value(.tintStrength, d.tintStrength)
        glassAppearance = c.value(.glassAppearance, d.glassAppearance)
        dim = c.value(.dim, d.dim)
        cornerRoundness = c.value(.cornerRoundness, d.cornerRoundness)
        edgeGap = c.value(.edgeGap, d.edgeGap)
        // Antes de la versión 2 el fondo por defecto era el esmerilado: pasa al cristal nativo.
        if c.value(.styleVersion, 1) < 2 { glass = .native }
        alignment = c.value(.alignment, d.alignment)
        spacing = c.value(.spacing, d.spacing)
        screenName = c.value(.screenName, d.screenName)
        indicatorStyle = c.value(.indicatorStyle, d.indicatorStyle)
        showBadges = c.value(.showBadges, d.showBadges)
        liveBackground = c.value(.liveBackground, d.liveBackground)
        windowPreviews = c.value(.windowPreviews, d.windowPreviews)
        reserveSpace = c.value(.reserveSpace, d.reserveSpace)
        minimizeToIcon = c.value(.minimizeToIcon, d.minimizeToIcon)
        autoHideDelay = c.value(.autoHideDelay, d.autoHideDelay)
        widgetStyle = c.value(.widgetStyle, d.widgetStyle)
        showLabels = c.value(.showLabels, d.showLabels)
        showIndicators = c.value(.showIndicators, d.showIndicators)
        showRunning = c.value(.showRunning, d.showRunning)
        showFinder = c.value(.showFinder, d.showFinder)
        showTrash = c.value(.showTrash, d.showTrash)
        bounce = c.value(.bounce, d.bounce)
        autoHide = c.value(.autoHide, d.autoHide)
        hideSystemDock = c.value(.hideSystemDock, d.hideSystemDock)
    }
}

// MARK: - Teselas que se pintan

/// Lo que finalmente se dibuja en el Dock: elementos fijados más Finder, apps abiertas, separadores y papelera.
struct Tile: Identifiable, Equatable {
    enum Content: Equatable {
        case finder
        case app(URL)
        case file(URL)
        case widget(WidgetConfig)
        case spacer
        case running(URL)
        case divider
        case trash
    }

    var id: String
    var content: Content
    var itemID: UUID?

    var span: Int {
        if case .widget(let c) = content { return c.span }
        return 1
    }

    var isPinned: Bool { itemID != nil }

    var isDraggable: Bool {
        switch content {
        case .app, .file, .widget, .spacer, .running: true
        case .finder, .divider, .trash: false
        }
    }

    var appURL: URL? {
        switch content {
        case .app(let u), .running(let u): u
        case .finder: AppCatalog.finderURL
        default: nil
        }
    }
}
