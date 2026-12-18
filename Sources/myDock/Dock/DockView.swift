import SwiftUI
import UniformTypeIdentifiers

/// La vista raíz del panel: fondo de cristal, teselas, etiqueta y efectos.
struct DockRootView: View {
    @ObservedObject private var store = DockStore.shared
    @ObservedObject private var state = DockState.shared
    @ObservedObject private var running = RunningApps.shared
    @ObservedObject private var previews = WindowPreviews.shared
    @Environment(\.colorScheme) private var systemScheme

    var body: some View {
        GeometryReader { geo in
            let tiles = state.tiles()
            let layout = state.layout(size: geo.size, mouseX: state.mouse?.x, drag: state.drag, drop: state.drop)
            let m = layout.metrics

            ZStack(alignment: .topLeading) {
                DockBackground(settings: store.settings, radius: m.cornerRadius, visible: !state.isHidden)
                    .frame(width: layout.background.width, height: layout.background.height)
                    .position(x: layout.background.midX, y: layout.background.midY)

                ForEach(tiles) { tile in
                    if let frame = layout.frames[tile.id] {
                        TileView(tile: tile, frame: frame, metrics: m)
                            .frame(width: frame.width, height: frame.height)
                            .position(x: frame.midX, y: frame.midY)
                            .zIndex(state.drag?.tileID == tile.id ? 100 : 0)
                            .transition(.scale(scale: 0.3).combined(with: .opacity))
                    }
                }

                if let hovered = hoveredTile(tiles: tiles, layout: layout),
                   let frame = layout.frames[hovered.id],
                   let name = label(for: hovered) {
                    TileLabel(text: name)
                        .position(x: frame.midX, y: frame.minY - 24)
                        .transaction { $0.animation = nil }
                        .allowsHitTesting(false)
                        .zIndex(200)
                }

                if let card = previews.cardRect(layout: layout, canvas: geo.size, settings: store.settings) {
                    WindowPreviewCard(size: card.size, scheme: previewScheme)
                        .position(x: card.midX, y: card.midY)
                        .transition(.opacity.combined(with: .scale(scale: 0.94, anchor: .bottom)))
                        .zIndex(250)
                }

                ForEach(state.poofs) { poof in
                    PoofView()
                        .position(poof.location)
                        .allowsHitTesting(false)
                        .zIndex(300)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
            .offset(y: state.isHidden ? m.dockHeight + state.bottomInset + 14 : 0)
        }
        .coordinateSpace(name: "dock")
        .onDrop(of: [.fileURL, .plainText], delegate: DockDropDelegate())
        .ignoresSafeArea()
    }

    private var previewScheme: ColorScheme {
        switch store.settings.glassAppearance {
        case .auto: systemScheme
        case .light: .light
        case .dark: .dark
        }
    }

    private func hoveredTile(tiles: [Tile], layout: DockLayout) -> Tile? {
        guard store.settings.showLabels, state.drag == nil, state.drop == nil,
              state.activePopover == nil, previews.current == nil, let mouse = state.mouse else { return nil }
        return tiles.first { tile in
            guard let frame = layout.frames[tile.id] else { return false }
            return mouse.x >= frame.minX && mouse.x <= frame.maxX && mouse.y >= frame.minY - 4
        }
    }

    private func label(for tile: Tile) -> String? {
        switch tile.content {
        case .finder: "Finder"
        case .app(let url), .running(let url), .file(let url): AppCatalog.name(for: url)
        case .trash: "Papelera"
        case .widget, .divider, .spacer: nil
        }
    }
}

// MARK: - Fondo

struct DockBackground: View {
    let settings: DockSettings
    let radius: CGFloat
    var visible = true
    @Environment(\.colorScheme) private var systemScheme

    private var scheme: ColorScheme {
        switch settings.glassAppearance {
        case .auto: systemScheme
        case .light: .light
        case .dark: .dark
        }
    }

    private var usesNativeGlass: Bool { settings.glass == .native && NativeDockGlass.isAvailable }

    /// Cristal público de SwiftUI, para «Transparente» y «Esmerilado».
    private var glass: Glass {
        settings.glass == .regular ? .regular : .clear
    }

    /// El Dock de macOS se ve algo más oscuro que el cristal estándar en modo claro;
    /// «Nativo» lo compensa, y el ajuste «Oscurecer» se suma encima.
    private var dim: Double {
        var base = 0.0
        if settings.glass == .native, scheme == .light { base = usesNativeGlass ? 0.11 : 0.18 }
        return min(0.85, base + settings.dim)
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        ZStack {
            Group {
                if NativeDockGlass.canPinAppearance {
                    NativeDockGlass(radius: radius, dark: scheme == .dark, material: usesNativeGlass ? .dock : (settings.glass == .regular ? .frosted : .clear), live: settings.liveBackground && visible)
                } else {
                    Color.clear.glassEffect(glass, in: shape)
                }
            }
            .environment(\.colorScheme, scheme)
            .allowsHitTesting(false)

            if dim > 0.005 {
                shape.fill(.black.opacity(dim)).allowsHitTesting(false)
            }
            // El tinte se pinta encima del cristal: así se ve igual con los tres materiales
            // (la variante del Dock ignora el tinte del sistema).
            if let color = settings.tint.color {
                shape.fill(color.opacity(settings.tintStrength * 0.6)).allowsHitTesting(false)
            }

            Color.clear
                .contentShape(shape)
                .contextMenu { BackgroundMenu() }
        }
    }
}

struct BackgroundMenu: View {
    var body: some View {
        Menu("Añadir widget") {
            ForEach(WidgetCategory.allCases) { category in
                Section(category.title) {
                    ForEach(WidgetKind.allCases.filter { $0.meta.category == category }) { kind in
                        Button {
                            DockActions.addWidget(kind)
                        } label: {
                            Label(kind.title, systemImage: kind.symbol)
                        }
                    }
                }
            }
        }
        Button("Añadir espaciador") { DockActions.addSpacer() }
        Divider()
        Button("Galería de widgets…") { AppDelegate.shared.showSettings(tab: .widgets) }
        Button("Ajustes de myDock…") { AppDelegate.shared.showSettings(tab: .appearance) }
        Divider()
        Button("Salir de myDock") { NSApp.terminate(nil) }
    }
}

// MARK: - Etiqueta

struct TileLabel: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 13, weight: .medium))
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .glassEffect(.regular, in: Capsule())
            .transition(.opacity)
    }
}

// MARK: - Nube al quitar un elemento

struct PoofView: View {
    @State private var burst = false

    var body: some View {
        ZStack {
            ForEach(0..<7, id: \.self) { i in
                let angle = Double(i) / 7 * 2 * .pi
                Circle()
                    .fill(.white.opacity(0.85))
                    .frame(width: 16, height: 16)
                    .blur(radius: 3)
                    .offset(x: burst ? cos(angle) * 30 : 0, y: burst ? sin(angle) * 30 : 0)
                    .scaleEffect(burst ? 0.3 : 1.2)
            }
            Circle()
                .fill(.white.opacity(0.7))
                .frame(width: 30, height: 30)
                .blur(radius: 6)
                .scaleEffect(burst ? 1.8 : 0.6)
        }
        .opacity(burst ? 0 : 1)
        .onAppear {
            withAnimation(.easeOut(duration: 0.45)) { burst = true }
        }
    }
}

// MARK: - Soltar archivos, apps y widgets

struct DockDropDelegate: DropDelegate {
    static let widgetPrefix = "mydock-widget:"

    private var state: DockState { .shared }

    private func draggedURLs() -> [URL] {
        let pasteboard = NSPasteboard(name: .drag)
        let objects = pasteboard.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true])
        return (objects as? [URL]) ?? []
    }

    private func draggedWidget() -> WidgetKind? {
        guard let string = NSPasteboard(name: .drag).string(forType: .string),
              string.hasPrefix(Self.widgetPrefix) else { return nil }
        return WidgetKind(rawValue: String(string.dropFirst(Self.widgetPrefix.count)))
    }

    private func resolve(_ info: DropInfo) -> DropState {
        let location = info.location
        let layout = state.layout()
        let rest = layout.restBackground
        guard location.y > rest.minY - 70,
              location.x > rest.minX - 80, location.x < rest.maxX + 80 else {
            return DropState(target: .none)
        }

        if let kind = draggedWidget() {
            return DropState(target: .insert(state.insertionIndex(x: location.x)), span: kind.defaultSpan)
        }

        let urls = draggedURLs()
        guard !urls.isEmpty else { return DropState(target: .none) }
        let tiles = state.tiles()

        if let trash = layout.frames["trash"], location.x >= trash.minX - 4 {
            return DropState(target: .trash)
        }
        let onlyApps = urls.allSatisfy { $0.pathExtension.lowercased() == "app" }
        if !onlyApps {
            let hit = tiles.first { tile in
                guard tile.appURL != nil, let frame = layout.frames[tile.id] else { return false }
                return location.x > frame.minX + frame.width * 0.2 && location.x < frame.maxX - frame.width * 0.2
            }
            if let hit { return DropState(target: .openWith(hit.id)) }
        }
        return DropState(target: .insert(state.insertionIndex(x: location.x)))
    }

    private func update(_ info: DropInfo) -> DropState {
        let resolved = resolve(info)
        if state.drop != resolved {
            state.mouse = nil
            withAnimation(.dockSettle) { state.drop = resolved }
        }
        return resolved
    }

    func validateDrop(info: DropInfo) -> Bool { true }

    func dropEntered(info: DropInfo) {
        DockController.shared.lock()
        _ = update(info)
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        switch update(info).target {
        case .none: DropProposal(operation: .cancel)
        case .insert: DropProposal(operation: .copy)
        case .openWith: DropProposal(operation: .copy)
        case .trash: DropProposal(operation: .move)
        }
    }

    func dropExited(info: DropInfo) {
        withAnimation(.dockSettle) { state.drop = nil }
        DockController.shared.unlock()
    }

    func performDrop(info: DropInfo) -> Bool {
        let resolved = resolve(info)
        let widget = draggedWidget()
        let urls = draggedURLs()
        let store = DockStore.shared
        defer { DockController.shared.unlock() }

        var handled = true
        withAnimation(.dockSettle) {
            switch resolved.target {
            case .insert(let index):
                if let widget {
                    store.addWidget(widget, at: index)
                } else {
                    for (offset, url) in urls.enumerated() { store.addFile(url, at: index + offset) }
                }
            case .openWith(let tileID):
                if let url = state.tiles().first(where: { $0.id == tileID })?.appURL {
                    DockActions.openApp(url, with: urls)
                }
            case .trash:
                for url in urls { try? FileManager.default.trashItem(at: url, resultingItemURL: nil) }
                state.trashFull = true
            case .none:
                handled = false
            }
            state.drop = nil
        }
        return handled
    }
}
