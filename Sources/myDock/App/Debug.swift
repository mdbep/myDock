import AppKit
import SwiftUI

/// Utilidad de desarrollo: `myDock --snapshot salida.png [opciones]` hace una captura y sale.
///
///   --hover 0.4          simula el cursor al 40 % del ancho del Dock
///   --show settings:widgets | onboarding | tile:3
///   --style glass|vivid  --tint blue  --clear
///   --fake-music         simula una canción sonando
///   --wait 4             segundos antes de capturar
///   --show preview:3     vistas previas de ventanas de la tesela 3 (preview:3:0 salta a la primera)
///   --lift 80            sube el Dock de prueba (para no taparse con otro myDock abierto)
///   --click 10           clic sintético en la tesela 10
///   --clickright 11:43   clic a 43 pt del borde derecho de la tesela 11
///   --drag 3:7           arrastra la tesela 3 hasta la posición de la 7
///   --dragout 4          arrastra la tesela 4 hacia arriba y la suelta
///
/// En este modo no se guarda ningún cambio de configuración.
@MainActor
enum Debug {
    /// Registro de diagnóstico opcional: `MYDOCK_LOG=/ruta/archivo.log myDock`.
    private static let logURL = ProcessInfo.processInfo.environment["MYDOCK_LOG"].map { URL(fileURLWithPath: $0) }
    private static var counts: [String: Int] = [:]

    static func log(_ message: @autoclosure () -> String, limit: Int = 40) {
        guard let logURL else { return }
        let message = message()
        let key = message.split(separator: " ").first.map(String.init) ?? message
        counts[key, default: 0] += 1
        guard counts[key]! <= limit else { return }
        let line = String(format: "%.2f %@\n", Date().timeIntervalSince1970.truncatingRemainder(dividingBy: 10000), message)
        if let handle = try? FileHandle(forWritingTo: logURL) {
            handle.seekToEndOfFile()
            handle.write(line.data(using: .utf8)!)
            try? handle.close()
        } else {
            try? line.data(using: .utf8)!.write(to: logURL)
        }
    }

    /// Pruebas del contenedor de carpetas: texto de búsqueda, modo lista, entrar en la primera subcarpeta.
    static var stackQuery: String?
    static var stackList = false
    static var stackEnter = false
    /// Solo para pruebas: MYDOCK_ADAPTIVE=2 devuelve el cristal a su modo adaptativo de fábrica.
    /// Solo para pruebas: MYDOCK_GLASS_WSA=0 y MYDOCK_GLASS_NUDGE=0 apagan los dos arreglos del fondo en caché.
    static let glassServerAware = ProcessInfo.processInfo.environment["MYDOCK_GLASS_WSA"] != "0"
    /// Solo para pruebas: MYDOCK_GLASS_RATE=20 fija el ritmo del refresco aunque el Mac esté en reposo.
    static let glassRate = ProcessInfo.processInfo.environment["MYDOCK_GLASS_RATE"].flatMap { Double($0) }
    static let glassRefresh = ProcessInfo.processInfo.environment["MYDOCK_GLASS_NUDGE"] != "0"
    /// Solo para pruebas: MYDOCK_FULLSCREEN=1 simula un escritorio a pantalla completa.
    static let fullScreenOverride: Bool? = ProcessInfo.processInfo.environment["MYDOCK_FULLSCREEN"].map { $0 == "1" }
    /// Solo para pruebas: MYDOCK_STALE=1 muestra la tarjeta de «permiso que no se aplica».
    static let staleOverride: Bool? = ProcessInfo.processInfo.environment["MYDOCK_STALE"].map { $0 == "1" }
    /// Solo para pruebas: MYDOCK_MINIMIZE_TEST=título minimiza esa ventana como lo haría un clic
    /// (MYDOCK_MINIMIZE_HOLD=ms: cuánto dura el clic simulado; MYDOCK_MINIMIZE_KEY=1: como ⌘M;
    /// MYDOCK_MINIMIZE_RESTORE=1: después la restaura como un clic en el icono).
    static let minimizeProbe = ProcessInfo.processInfo.environment["MYDOCK_MINIMIZE_TEST"]
    static let minimizeProbeKey = ProcessInfo.processInfo.environment["MYDOCK_MINIMIZE_KEY"] == "1"
    static let minimizeProbeRestore = ProcessInfo.processInfo.environment["MYDOCK_MINIMIZE_RESTORE"] == "1"
    static let minimizeProbeHold = ProcessInfo.processInfo.environment["MYDOCK_MINIMIZE_HOLD"].flatMap { Int($0) } ?? 90
    static let adaptiveOverride = ProcessInfo.processInfo.environment["MYDOCK_ADAPTIVE"].flatMap { Int($0) }
    static var stackQuickLook: Bool { CommandLine.arguments.contains("--stackql") }
    static var isSnapshot: Bool { CommandLine.arguments.contains("--snapshot") }

    private typealias CaptureFunction = @convention(c) (CGRect, UInt32, UInt32, UInt32) -> Unmanaged<CGImage>?

    private static func value(_ flag: String) -> String? {
        let args = CommandLine.arguments
        guard let index = args.firstIndex(of: flag), index + 1 < args.count else { return nil }
        return args[index + 1]
    }

    static func handleArguments() -> Bool {
        guard let output = value("--snapshot") else { return false }
        let store = DockStore.shared
        let state = DockState.shared
        store.ephemeral = true
        DockController.shared.trackingEnabled = false

        if let style = value("--style"), let parsed = WidgetStyle(rawValue: style) { store.settings.widgetStyle = parsed }
        if let tint = value("--tint"), let parsed = TintChoice(rawValue: tint) { store.settings.tint = parsed }
        if CommandLine.arguments.contains("--clear") { store.settings.glass = .clear }
        if CommandLine.arguments.contains("--regular") { store.settings.glass = .regular }
        if CommandLine.arguments.contains("--native") { store.settings.glass = .native }
        if let round = value("--round").flatMap(Double.init) { store.settings.cornerRoundness = round }
        if let scheme = value("--scheme"), let parsed = GlassAppearance(rawValue: scheme) { store.settings.glassAppearance = parsed }
        if let dim = value("--dim").flatMap(Double.init) { store.settings.dim = dim }
        if let size = value("--size").flatMap(Double.init) { store.settings.iconSize = size }
        if CommandLine.arguments.contains("--fake-music") { NowPlaying.shared.debugSetFake() }
        if CommandLine.arguments.contains("--only") {
            store.items = []
            store.settings.showRunning = false
            store.settings.showFinder = false
            store.settings.showTrash = false
        }
        if let align = value("--align"), let parsed = DockAlignment(rawValue: align) { store.settings.alignment = parsed }
        if let spacing = value("--spacing").flatMap(Double.init) { store.settings.spacing = spacing }
        if let indicator = value("--indicator"), let parsed = IndicatorStyle(rawValue: indicator) { store.settings.indicatorStyle = parsed }
        if let theme = value("--theme"), let parsed = DockTheme(rawValue: theme) { parsed.apply(to: &store.settings) }
        if let strength = value("--tintstrength").flatMap(Double.init) { store.settings.tintStrength = strength }
        if CommandLine.arguments.contains("--roundtrip") {
            // Exportar → importar debe dejar el Dock exactamente igual.
            let before = (store.items, store.settings)
            let ok = store.exportData().map { store.importData($0) } ?? false
            log("roundtrip ok=\(ok) items=\(before.0 == store.items) settings=\(before.1 == store.settings) count=\(store.items.count)")
            log("import-basura \(store.importData(Data("{}".utf8))) count=\(store.items.count)")
        }
        if let folder = value("--folder") {
            store.items.append(DockItem(kind: .file(URL(fileURLWithPath: folder))))
        }
        stackQuery = value("--stackquery")
        stackList = CommandLine.arguments.contains("--stacklist")
        stackEnter = CommandLine.arguments.contains("--stackenter")
        if let extra = value("--add") {
            for name in extra.split(separator: ",") {
                let parts = name.split(separator: ":")
                if let kind = WidgetKind(rawValue: String(parts[0])) {
                    var config = WidgetConfig(kind: kind)
                    if parts.count > 1, let span = Int(parts[1]) { config.span = span }
                    if kind == .photo, let photo = ProcessInfo.processInfo.environment["MYDOCK_PHOTO"] { config.photoPath = photo }
                    if kind == .note, let note = ProcessInfo.processInfo.environment["MYDOCK_NOTE"] { config.noteText = note }
                    if parts.count > 2 { config.analog = parts[2] == "analog" }
                    store.items.append(DockItem(kind: .widget(config)))
                }
            }
        }

        let wait = value("--wait").flatMap(Double.init) ?? 3.5
        let show = value("--show")
        if let lift = value("--lift").flatMap(Double.init) {
            DockController.shared.insetOverride = CGFloat(lift)
            DockController.shared.reposition()
        }
        NowPlaying.shared.debugMode = true
        DispatchQueue.main.asyncAfter(deadline: .now() + wait - 2.4) { runGestures() }

        DispatchQueue.main.asyncAfter(deadline: .now() + wait - 1.2) {
            if let hover = value("--hover").flatMap(Double.init) {
                let rest = state.layout().restBackground
                state.mouse = CGPoint(x: rest.minX + rest.width * hover, y: rest.midY)
            }
            if let show {
                if show.hasPrefix("settings") {
                    let tab = show.split(separator: ":").last.flatMap { SettingsTab(rawValue: String($0)) } ?? .appearance
                    AppDelegate.shared.showSettings(tab: tab)
                } else if show == "onboarding" {
                    AppDelegate.shared.showOnboarding()
                } else if show.hasPrefix("tile:"), let index = Int(show.dropFirst(5)) {
                    let tiles = state.tiles()
                    let layout = state.layout()
                    if index < tiles.count, let frame = layout.frames[tiles[index].id] {
                        DockActions.activate(tiles[index], frame: frame)
                    }
                } else if show.hasPrefix("preview:") {
                    // preview:<n> enseña las ventanas de la tesela n; preview:<n>:<k> además salta a la ventana k.
                    let parts = show.split(separator: ":").compactMap { Int($0) }
                    let tiles = state.tiles()
                    if let index = parts.first, index < tiles.count,
                       let target = DockController.shared.previewTarget(for: tiles[index]) {
                        Task {
                            await WindowPreviews.shared.present(target)
                            log("preview windows=\(WindowPreviews.shared.windows.count) capture=\(WindowCatalog.canCapture) control=\(WindowCatalog.canControl)")
                            if let path = ProcessInfo.processInfo.environment["MYDOCK_THUMB"] {
                                try? await Task.sleep(for: .milliseconds(900))
                                if let window = WindowPreviews.shared.windows.first, let image = WindowPreviews.shared.thumbnails[window.id],
                                   let cg = image.cgImage(forProposedRect: nil, context: nil, hints: nil),
                                   let data = NSBitmapImageRep(cgImage: cg).representation(using: .png, properties: [:]) {
                                    try? data.write(to: URL(fileURLWithPath: path))
                                    log("thumb \(cg.width)x\(cg.height) ventana \(Int(window.frame.width))x\(Int(window.frame.height))")
                                }
                            }
                            if parts.count > 1, parts[1] < WindowPreviews.shared.windows.count {
                                try? await Task.sleep(for: .milliseconds(700))
                                WindowCatalog.focus(WindowPreviews.shared.windows[parts[1]])
                            }
                        }
                    } else {
                        log("preview sin app abierta en esa tesela")
                    }
                } else if show.hasPrefix("config:"), let index = Int(show.dropFirst(7)) {
                    let tiles = state.tiles()
                    let layout = state.layout()
                    if index < tiles.count, let frame = layout.frames[tiles[index].id] {
                        DockActions.configure(tiles[index], frame: frame)
                    }
                }
            }
        }

        // --fencetest: comprueba qué ventanas se apartarían del Dock (pantalla de 1512×982, 79 pt reservados).
        if CommandLine.arguments.contains("--fencetest") {
            let screen = CGRect(x: 0, y: 0, width: 1512, height: 982)
            let cases: [(String, CGRect)] = [
                ("maximizada", CGRect(x: 0, y: 33, width: 1512, height: 949)),
                ("mitad izquierda", CGRect(x: 0, y: 33, width: 756, height: 949)),
                ("cuarto inferior", CGRect(x: 756, y: 507, width: 756, height: 475)),
                ("flotante", CGRect(x: 200, y: 120, width: 900, height: 600)),
                ("arrastrada bajo el Dock", CGRect(x: 200, y: 500, width: 900, height: 460)),
                ("medio fuera por abajo", CGRect(x: 200, y: 700, width: 900, height: 600)),
                ("ya ajustada", CGRect(x: 0, y: 33, width: 1512, height: 870)),
                ("otra pantalla", CGRect(x: -3440, y: 0, width: 3440, height: 982)),
            ]
            for (name, frame) in cases {
                let h = WindowFence.fencedHeight(frame: frame, screen: screen, visibleBottom: 982, reserved: 79)
                print("fence \(name): \(h.map { "alto \(Int(frame.height)) → \(Int($0)), borde inferior en \(Int(frame.minY + $0))" } ?? "no se toca")")
            }
        }

        // --previewflow n: cursor sobre la tesela n → espera la tarjeta → entra en ella → sale. Lo va anotando.
        if let index = value("--previewflow").flatMap(Int.init) {
            DispatchQueue.main.asyncAfter(deadline: .now() + wait - 3.2) {
                let controller = DockController.shared
                let previews = WindowPreviews.shared
                let tiles = state.tiles()
                guard index < tiles.count, let frame = state.layout().frames[tiles[index].id], let panel = controller.panel else { return }
                func screen(_ p: CGPoint) -> NSPoint { NSPoint(x: panel.frame.minX + p.x, y: panel.frame.maxY - p.y) }
                controller.debugMouse(screen(CGPoint(x: frame.midX, y: frame.midY)))
                log("flow hover visible=\(previews.isVisible)")
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    log("flow dwell visible=\(previews.isVisible) windows=\(previews.windows.count)")
                    guard let card = previews.cardRect(layout: state.layout(), canvas: state.canvasSize, settings: store.settings) else { return }
                    // De camino a la tarjeta, pasando en diagonal por encima de otra app.
                    controller.debugMouse(screen(CGPoint(x: frame.midX + 70, y: frame.minY - 8)))
                    controller.debugMouse(screen(CGPoint(x: card.midX, y: card.midY)))
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                        log("flow in-card visible=\(previews.isVisible) same=\(previews.current?.tileID == tiles[index].id) passthrough=\(panel.ignoresMouseEvents)")
                        controller.debugMouse(screen(CGPoint(x: card.midX, y: -200)))
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                            log("flow left visible=\(previews.isVisible) passthrough=\(panel.ignoresMouseEvents)")
                        }
                    }
                }
            }
        }

        // --late dim|regular|tint|round|dark: cambia un ajuste DESPUÉS de la primera captura, sin tocar el ratón.
        if let late = value("--late") {
            DispatchQueue.main.asyncAfter(deadline: .now() + wait + 0.4) {
                switch late {
                case "dim": store.settings.dim = 0.5
                case "regular": store.settings.glass = .regular
                case "clear": store.settings.glass = .clear
                case "tint": store.settings.tint = .pink
                case "round": store.settings.cornerRoundness = 0.1
                case "dark": store.settings.glassAppearance = .dark
                case "size": store.settings.iconSize = 70
                default: break
                }
            }
        }
        if CommandLine.arguments.contains("--latehover") {
            DispatchQueue.main.asyncAfter(deadline: .now() + wait + 1.4) {
                let rest = state.layout().restBackground
                state.mouse = CGPoint(x: rest.minX + 30, y: rest.midY)
            }
        }
        // --frames n: n capturas separadas 1 s (salida-0.png, salida-1.png…) para ver cambios en vivo.
        let frames = value("--frames").flatMap(Int.init) ?? 1
        for index in 0..<frames {
            DispatchQueue.main.asyncAfter(deadline: .now() + wait + Double(index)) {
                let path = frames == 1 ? output : output.replacingOccurrences(of: ".png", with: "-\(index).png")
                capture(to: path, includeWindows: show != nil || value("--click") != nil)
                if index == frames - 1 { exit(0) }
            }
        }
        return true
    }

    // MARK: Gestos sintéticos

    private static func post(_ type: NSEvent.EventType, at point: CGPoint, after delay: Double) {
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            let panel = DockController.shared.panel!
            // De coordenadas de la vista (origen arriba) a coordenadas de ventana (origen abajo).
            let location = NSPoint(x: point.x, y: panel.frame.height - point.y)
            guard let event = NSEvent.mouseEvent(
                with: type, location: location, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                windowNumber: panel.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1
            ) else { log("event-nil"); return }
            if type == .leftMouseDown {
                let hit = panel.contentView?.hitTest(location)
                log("post-down at \(Int(location.x)),\(Int(location.y)) hit=\(hit?.className ?? "nil")")
            }
            NSApp.postEvent(event, atStart: false)
        }
    }

    private static func runGestures() {
        let state = DockState.shared
        let tiles = state.tiles()
        let layout = state.layout()
        DockController.shared.panel.ignoresMouseEvents = false
        func center(_ index: Int) -> CGPoint? {
            guard index < tiles.count, let frame = layout.frames[tiles[index].id] else { return nil }
            return CGPoint(x: frame.midX, y: frame.midY)
        }
        func describe() -> String {
            DockStore.shared.items.map { item -> String in
                switch item.kind {
                case .app(let url), .file(let url): url.deletingPathExtension().lastPathComponent
                case .widget(let config): "[\(config.kind.rawValue)]"
                case .spacer: "[espacio]"
                }
            }.joined(separator: " · ")
        }
        log("order-before \(describe())")
        log("gesture-args click=\(value("--click") ?? "nil") tiles=\(tiles.count) frames=\(layout.frames.count) c10=\(String(describing: center(10)))")

        if let index = value("--click").flatMap(Int.init), let point = center(index) {
            post(.leftMouseDown, at: point, after: 0)
            post(.leftMouseUp, at: point, after: 0.08)
        }
        if let spec = value("--clickright")?.split(separator: ":"), spec.count == 2,
           let index = Int(spec[0]), let offset = Double(spec[1]),
           index < tiles.count, let frame = layout.frames[tiles[index].id] {
            let point = CGPoint(x: frame.maxX - offset, y: frame.midY)
            post(.leftMouseDown, at: point, after: 0)
            post(.leftMouseUp, at: point, after: 0.08)
        }
        if let spec = value("--drag")?.split(separator: ":"), spec.count == 2,
           let from = Int(spec[0]), let to = Int(spec[1]), let start = center(from), let end = center(to) {
            post(.leftMouseDown, at: start, after: 0)
            for step in 1...12 {
                let t = CGFloat(step) / 12
                let point = CGPoint(x: start.x + (end.x - start.x) * t, y: start.y - sin(t * .pi) * 30)
                post(.leftMouseDragged, at: point, after: 0.05 + Double(step) * 0.04)
            }
            post(.leftMouseUp, at: end, after: 0.7)
        }
        if let index = value("--dragout").flatMap(Int.init), let start = center(index) {
            post(.leftMouseDown, at: start, after: 0)
            for step in 1...10 {
                post(.leftMouseDragged, at: CGPoint(x: start.x + 10, y: start.y - CGFloat(step) * 16), after: 0.05 + Double(step) * 0.04)
            }
            post(.leftMouseUp, at: CGPoint(x: start.x + 10, y: start.y - 160), after: 0.6)
        }
        if CommandLine.arguments.contains("--zonetest") {
            let controller = DockController.shared
            let panel = controller.panel!
            let rest = layout.restBackground
            func screen(_ p: CGPoint) -> NSPoint { NSPoint(x: panel.frame.minX + p.x, y: panel.frame.maxY - p.y) }
            func report(_ name: String) {
                log("zone \(name): hovering=\(state.mouse != nil) passthrough=\(panel.ignoresMouseEvents)")
            }
            panel.ignoresMouseEvents = true
            controller.debugMouse(screen(CGPoint(x: rest.midX, y: rest.minY - 120)));   report("muy-arriba")
            controller.debugMouse(screen(CGPoint(x: rest.midX, y: rest.midY)));         report("sobre-el-dock")
            controller.debugMouse(screen(CGPoint(x: rest.midX + 40, y: rest.minY - 20))); report("icono-magnificado")
            controller.debugMouse(screen(CGPoint(x: rest.midX, y: panel.frame.height - 1))); report("borde-inferior")
            controller.debugMouse(screen(CGPoint(x: rest.minX - 200, y: rest.midY)));   report("a-la-izquierda")
            controller.debugMouse(screen(CGPoint(x: rest.midX, y: rest.minY - 160)));   report("sale-por-arriba")
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) {
            log("order-after \(describe())")
            log("state popover=\(state.activePopover?.prefix(8) ?? "nil") playing=\(NowPlaying.shared.isPlaying)")
        }
    }

    private static func capture(to path: String, includeWindows: Bool) {
        guard let screen = NSScreen.screens.first,
              let symbol = dlsym(dlopen(nil, RTLD_NOW), "CGWindowListCreateImage") else { return }
        let function = unsafeBitCast(symbol, to: CaptureFunction.self)
        let panel = DockController.shared.panel!
        let rest = DockState.shared.layout().restBackground

        let primaryHeight = screen.frame.maxY

        // Ventanas normales (ajustes, bienvenida): se captura solo esa ventana.
        if includeWindows, let window = NSApp.windows.first(where: {
            $0.isVisible && $0 !== panel && $0.styleMask.contains(.titled)
        }) {
            let frame = window.frame.insetBy(dx: -30, dy: -40)
            let rect = CGRect(x: frame.minX, y: primaryHeight - frame.maxY, width: frame.width, height: frame.height)
            if let image = function(rect, 1 << 3, UInt32(window.windowNumber), 0)?.takeRetainedValue() {
                let rep = NSBitmapImageRep(cgImage: image)
                try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
            }
            return
        }

        // Región en coordenadas de AppKit (origen abajo a la izquierda).
        var region = NSRect(
            x: panel.frame.minX + rest.minX - 70, y: panel.frame.minY,
            width: rest.width + 140, height: 240 + (DockController.shared.insetOverride ?? 0)
        )
        if includeWindows {
            for window in NSApp.windows where window.isVisible && window !== panel && window.frame.width > 50 {
                if window.className.contains("StatusBar") || window.frame.width >= screen.frame.width { continue }
                region = region.union(window.frame.insetBy(dx: -12, dy: -12))
            }
        }
        region = region.intersection(screen.frame)
        let flipped = CGRect(
            x: region.minX - screen.frame.minX, y: screen.frame.maxY - region.maxY,
            width: region.width, height: region.height
        )
        guard let image = function(flipped, 1, 0, 0)?.takeRetainedValue() else { return }
        let rep = NSBitmapImageRep(cgImage: image)
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }
}
