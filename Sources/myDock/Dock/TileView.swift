import SwiftUI

/// Área de clic ampliada: llega hasta el borde de la pantalla y cubre los huecos entre iconos.
struct HitShape: Shape {
    var extraBottom: CGFloat
    var extraSides: CGFloat

    func path(in rect: CGRect) -> Path {
        Path(CGRect(
            x: rect.minX - extraSides, y: rect.minY,
            width: rect.width + extraSides * 2, height: rect.height + extraBottom
        ))
    }
}

struct TileView: View {
    let tile: Tile
    let frame: CGRect
    let metrics: DockMetrics

    @ObservedObject private var state = DockState.shared
    @ObservedObject private var store = DockStore.shared
    @ObservedObject private var running = RunningApps.shared
    @ObservedObject private var badges = AppBadges.shared
    @State private var grab = CGSize.zero
    @State private var bounce = false

    private var isDragging: Bool { state.drag?.tileID == tile.id }
    private var isPressed: Bool { state.pressed == tile.id && !isDragging }
    private var isLaunching: Bool { state.launching.contains(tile.id) }
    private var isDropTarget: Bool {
        switch state.drop?.target {
        case .openWith(let id): id == tile.id
        case .trash: tile.content == .trash
        default: false
        }
    }

    var body: some View {
        content
            .overlay(alignment: .bottom) { removeBadge }
            .contentShape(HitShape(extraBottom: isDragging ? 0 : 60, extraSides: metrics.gap / 2))
            .gesture(gesture, isEnabled: tile.content != .divider)
            .contextMenu { TileMenu(tile: tile, frame: frame) }
    }

    // MARK: Contenido

    @ViewBuilder
    private var content: some View {
        switch tile.content {
        case .finder:
            iconTile(AppCatalog.icon(for: AppCatalog.finderURL), running: true)
        case .app(let url), .running(let url):
            iconTile(
                AppCatalog.icon(for: url), running: running.isRunning(url),
                liveCalendar: AppCatalog.bundleID(for: url) == "com.apple.iCal",
                badge: store.settings.showBadges ? badges.label(for: url) : nil
            )
        case .file(let url):
            iconTile(AppCatalog.icon(for: url), running: false)
        case .trash:
            iconTile(AppCatalog.trashIcon(full: state.trashFull), running: false)
        case .widget(let config):
            WidgetTileView(config: config, size: CGSize(width: metrics.width(span: config.span), height: metrics.S), itemID: tile.itemID)
                .scaleEffect(x: frame.width / metrics.width(span: config.span), y: frame.height / metrics.S)
                .frame(width: frame.width, height: frame.height)
                .scaleEffect(isPressed ? 0.95 : 1)
                .shadow(color: .black.opacity(isDragging ? 0.3 : 0), radius: 12, y: 8)
                .opacity(state.drag?.isOutside == true && isDragging ? 0.7 : 1)
                .animation(.dockSnappy, value: isPressed)
        case .divider:
            Capsule()
                .fill(.primary.opacity(0.2))
                .frame(width: 1.2, height: metrics.S * 0.62)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .spacer:
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .strokeBorder(.primary.opacity(state.mouse != nil || isDragging ? 0.18 : 0), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                .padding(.vertical, metrics.S * 0.2)
                .padding(.horizontal, 3)
        }
    }

    private func iconTile(_ image: NSImage, running isRunning: Bool, liveCalendar: Bool = false, badge: String? = nil) -> some View {
        Group {
            if liveCalendar {
                LiveCalendarIcon()
            } else {
                Image(nsImage: image)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
            }
        }
            .colorMultiply(isPressed || isDropTarget ? Color(white: 0.62) : .white)
            .shadow(color: .black.opacity(isDragging ? 0.35 : 0), radius: 10, y: 8)
            .opacity(state.drag?.isOutside == true && isDragging ? 0.7 : 1)
            .offset(y: bounce ? -metrics.S * 0.42 : 0)
            .animation(
                isLaunching ? .easeOut(duration: 0.32).repeatForever(autoreverses: true) : .easeIn(duration: 0.2),
                value: bounce
            )
            .onChange(of: isLaunching, initial: true) { _, launching in bounce = launching }
            .scaleEffect(state.landing == tile.id ? 1.13 : 1, anchor: .bottom)
            .animation(.spring(response: 0.24, dampingFraction: 0.5), value: state.landing == tile.id)
            .overlay(alignment: .topTrailing) {
                if let badge, !isDragging {
                    let side = max(15, frame.height * 0.3)
                    Text(badge == "•" ? "" : badge)
                        .font(.system(size: side * 0.62, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .padding(.horizontal, side * 0.28)
                        .frame(minWidth: side, minHeight: side)
                        .background(Color(red: 1.0, green: 0.23, blue: 0.19), in: Capsule())
                        .overlay(Capsule().strokeBorder(.white.opacity(0.25), lineWidth: 0.5))
                        .shadow(color: .black.opacity(0.3), radius: 1.5, y: 1)
                        .fixedSize()
                        .offset(x: frame.width * 0.04, y: frame.height * 0.02)
                        .transition(.scale(scale: 0.4).combined(with: .opacity))
                }
            }
            .overlay(alignment: .bottom) {
                if isRunning && store.settings.showIndicators && !isDragging {
                    indicator
                        .offset(y: metrics.padBottom / 2 + 2.5)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .animation(.dockSnappy, value: isRunning)
            .animation(.dockSnappy, value: badge)
    }

    @ViewBuilder
    private var indicator: some View {
        switch store.settings.indicatorStyle {
        case .dot:
            Circle().fill(.primary.opacity(0.72)).frame(width: 4, height: 4)
        case .line:
            Capsule().fill(.primary.opacity(0.72)).frame(width: max(10, frame.width * 0.22), height: 3)
        case .glow:
            Circle()
                .fill(Color.accentColor)
                .frame(width: 5, height: 5)
                .shadow(color: Color.accentColor.opacity(0.9), radius: 4)
                .shadow(color: Color.accentColor.opacity(0.6), radius: 8)
        }
    }

    @ViewBuilder
    private var removeBadge: some View {
        if isDragging, state.drag?.isOutside == true, tile.isPinned {
            Text("Quitar")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 9)
                .padding(.vertical, 3)
                .background(.black.opacity(0.55), in: Capsule())
                .fixedSize()
                .offset(y: 22)
                .transition(.scale(scale: 0.6).combined(with: .opacity))
        }
    }

    // MARK: Clic y arrastre

    private var gesture: some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named("dock"))
            .onChanged { value in
                if isDragging {
                    DockActions.dragChanged(tile, to: value.location + grab)
                    return
                }
                if state.pressed != tile.id { state.pressed = tile.id }
                let distance = hypot(value.translation.width, value.translation.height)
                if tile.isDraggable && distance > 7 {
                    grab = CGSize(
                        width: frame.midX - value.location.x,
                        height: frame.midY - value.location.y
                    )
                    DockActions.dragChanged(tile, to: CGPoint(x: frame.midX, y: frame.midY))
                }
            }
            .onEnded { value in
                state.pressed = nil
                if isDragging {
                    DockActions.dragEnded(tile)
                } else if hypot(value.translation.width, value.translation.height) < 12 {
                    DockActions.activate(tile, frame: frame)
                }
            }
    }
}

/// El icono de Calendario con la fecha de hoy, como en el Dock de macOS.
struct LiveCalendarIcon: View {
    var body: some View {
        TimelineView(.everyMinute) { timeline in
            GeometryReader { geo in
                let side = min(geo.size.width, geo.size.height)
                let art = side * 0.805
                let shape = RoundedRectangle(cornerRadius: art * 0.235, style: .continuous)
                VStack(spacing: -art * 0.07) {
                    Text(Dates.string(timeline.date, "EEE").replacingOccurrences(of: ".", with: "").capitalized)
                        .font(.system(size: art * 0.2, weight: .semibold))
                        .foregroundStyle(Color(red: 1.0, green: 0.23, blue: 0.19))
                    Text(Dates.string(timeline.date, "d"))
                        .font(.system(size: art * 0.56, weight: .regular))
                        .foregroundStyle(Color(white: 0.12))
                }
                .frame(width: art, height: art)
                .background(LinearGradient(colors: [.white, Color(white: 0.94)], startPoint: .top, endPoint: .bottom), in: shape)
                .overlay(shape.strokeBorder(.black.opacity(0.06), lineWidth: 0.5))
                .shadow(color: .black.opacity(0.22), radius: side * 0.025, y: side * 0.018)
                .frame(width: geo.size.width, height: geo.size.height)
            }
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

private func + (point: CGPoint, size: CGSize) -> CGPoint {
    CGPoint(x: point.x + size.width, y: point.y + size.height)
}

// MARK: - Menú contextual

struct TileMenu: View {
    let tile: Tile
    let frame: CGRect
    @ObservedObject private var running = RunningApps.shared
    @ObservedObject private var store = DockStore.shared

    var body: some View {
        switch tile.content {
        case .finder:
            Button("Nueva ventana de Finder") {
                NSWorkspace.shared.open(FileManager.default.homeDirectoryForCurrentUser)
            }
        case .app(let url):
            appItems(url)
            Divider()
            Button("Quitar del Dock", role: .destructive) { DockActions.remove(tile, frame: frame) }
        case .running(let url):
            Button("Mantener en el Dock") { DockActions.pin(url) }
            Divider()
            appItems(url)
        case .file(let url):
            Button("Abrir") { NSWorkspace.shared.open(url) }
            Button("Mostrar en Finder") { DockActions.revealInFinder(url) }
            Divider()
            Button("Quitar del Dock", role: .destructive) { DockActions.remove(tile, frame: frame) }
        case .widget(let config):
            WidgetQuickMenu(config: config, itemID: tile.itemID)
            Button("Configurar…") { DockActions.configure(tile, frame: frame) }
            Button("Duplicar") { DockActions.duplicate(tile) }
            if config.kind.spans.count > 1, let id = tile.itemID {
                Menu("Tamaño") {
                    ForEach(config.kind.spans, id: \.self) { span in
                        Toggle(SpanName.title(span), isOn: Binding(
                            get: { config.span == span },
                            set: { _ in withAnimation(.dockSettle) { store.updateWidget(id) { $0.span = span } } }
                        ))
                    }
                }
            }
            Divider()
            Button("Quitar widget", role: .destructive) { DockActions.remove(tile, frame: frame) }
        case .spacer:
            Button("Quitar espaciador", role: .destructive) { DockActions.remove(tile, frame: frame) }
        case .trash:
            Button("Abrir papelera") { NSWorkspace.shared.open(AppCatalog.trashURL) }
            Button("Vaciar papelera…") { DockActions.emptyTrash() }
        case .divider:
            BackgroundMenu()
        }
    }

    @ViewBuilder
    private func appItems(_ url: URL) -> some View {
        let isRunning = running.isRunning(url)
        Button(isRunning ? "Mostrar" : "Abrir") { DockActions.openApp(url, tileID: tile.id) }
        Button("Mostrar en Finder") { DockActions.revealInFinder(url) }
        if isRunning {
            Divider()
            Button("Ocultar") { DockActions.hide(url) }
            Button("Salir") { DockActions.quit(url) }
            Button("Forzar salida") { DockActions.quit(url, force: true) }
        }
    }
}

/// Acciones propias de cada widget en su menú contextual.
private struct WidgetQuickMenu: View {
    let config: WidgetConfig
    let itemID: UUID?

    var body: some View {
        switch config.kind {
        case .timer:
            if let itemID {
                let running = TimerCenter.shared.state(for: itemID, minutes: config.timerMinutes).isRunning
                Button(running ? "Pausar" : "Empezar") { TimerCenter.shared.toggle(itemID, minutes: config.timerMinutes) }
                Button("Reiniciar") { TimerCenter.shared.reset(itemID, minutes: config.timerMinutes) }
                Divider()
            }
        case .caffeine:
            Button(Caffeine.shared.active ? "Desactivar cafeína" : "Activar cafeína") { Caffeine.shared.toggle() }
            Divider()
        case .volume:
            Button(VolumeControl.shared.muted ? "Activar sonido" : "Silenciar") { VolumeControl.shared.toggleMute() }
            Divider()
        case .nowPlaying:
            Button("Reproducir / Pausar") { NowPlaying.shared.playPause() }
            Button("Siguiente") { NowPlaying.shared.next() }
            Divider()
        case .note:
            Button("Copiar nota") {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(config.noteText, forType: .string)
            }
            .disabled(config.noteText.isEmpty)
            Divider()
        case .clipboard:
            Button("Borrar historial") { ClipboardHistory.shared.clear() }
            Divider()
        case .shortcut:
            Button("Ejecutar") { QuickActions.shared.run(config, id: itemID) }
                .disabled(config.actionValue.isEmpty)
            Divider()
        default:
            EmptyView()
        }
    }
}

enum SpanName {
    static func title(_ span: Int) -> String {
        switch span {
        case 1: "Compacto"
        case 2: "Mediano"
        case 3: "Ancho"
        default: "Extra ancho"
        }
    }
}
