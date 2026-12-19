import AppKit
import SwiftUI
import Combine

final class DockPanel: NSPanel {
    var allowsKey = false
    override var canBecomeKey: Bool { allowsKey }
    override var canBecomeMain: Bool { false }
}

final class FirstMouseHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

/// Crea el panel flotante, lo coloca en pantalla y traduce el movimiento del ratón
/// en magnificación, auto-ocultación y "clics que atraviesan" las zonas vacías.
@MainActor
final class DockController {
    static let shared = DockController()

    private(set) var panel: DockPanel!
    private let state = DockState.shared
    private let store = DockStore.shared
    private var monitors: [Any] = []
    private var housekeeping: Timer?
    private var trashCheck: Task<Void, Never>?
    private var watchdog: Timer?
    private var trackingExternalDrag = false
    private var lastWatchdogPoint = NSPoint.zero
    private var hideTask: Task<Void, Never>?
    private var edgeReveal: Task<Void, Never>?
    private var screenSwitch: Task<Void, Never>?
    private var switchCandidate: CGDirectDisplayID?
    private static let followedKey = "followedDisplay"
    /// En automático, la pantalla a la que se fue el Dock por última vez.
    private var followedDisplay: CGDirectDisplayID? = {
        let saved = UserDefaults.standard.integer(forKey: "followedDisplay")
        return saved > 0 ? CGDirectDisplayID(saved) : nil
    }()
    private var cancellables: Set<AnyCancellable> = []
    /// En modo captura (depuración) el ratón real no mueve el Dock.
    var trackingEnabled = true
    /// Solo para pruebas: fuerza la separación con el borde inferior.
    var insetOverride: CGFloat?

    private let panelHeight: CGFloat = 380

    func start() {
        panel = DockPanel(
            contentRect: NSRect(x: 0, y: 0, width: 800, height: panelHeight),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered, defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.dockWindow)))
        // `fullScreenAuxiliary`: también está en los escritorios a pantalla completa, donde se
        // queda escondido hasta que llevas el cursor al borde inferior.
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
        panel.hidesOnDeactivate = false
        panel.isMovable = false
        panel.ignoresMouseEvents = true
        panel.animationBehavior = .none
        panel.contentView = FirstMouseHostingView(rootView: DockRootView())

        reposition()
        panel.orderFrontRegardless()

        NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { [weak self] _ in MainActor.assumeIsolated { self?.reposition() } }

        store.$settings
            .map(\.autoHide).removeDuplicates()
            .sink { [weak self] autoHide in
                guard let self else { return }
                withAnimation(.dockSettle) { self.state.isHidden = (autoHide || self.state.inFullScreen) && self.state.mouse == nil }
                DispatchQueue.main.async { self.updateFence() }
            }
            .store(in: &cancellables)

        store.$settings
            .map(\.reserveSpace).removeDuplicates().dropFirst()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.updateFence() }
            .store(in: &cancellables)

        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.activeSpaceDidChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in MainActor.assumeIsolated { self?.updateFullScreen() } }
        updateFullScreen()

        store.$settings
            .map(\.minimizeToIcon).removeDuplicates()
            .receive(on: DispatchQueue.main)
            .sink { _ in MinimizeEffect.shared.update() }
            .store(in: &cancellables)

        store.$settings
            .map(\.edgeGap).removeDuplicates().dropFirst()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.reposition() }
            .store(in: &cancellables)

        store.$settings
            .map(\.screenName).removeDuplicates().dropFirst()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.reposition() }
            .store(in: &cancellables)

        store.$settings
            .map(\.showBadges).removeDuplicates()
            .sink { show in if show { AppBadges.shared.start() } else { AppBadges.shared.stop() } }
            .store(in: &cancellables)

        let mask: NSEvent.EventTypeMask = [.mouseMoved, .leftMouseDragged]
        if let global = NSEvent.addGlobalMonitorForEvents(matching: mask, handler: { [weak self] event in
            MainActor.assumeIsolated {
                Debug.log("global-event type=\(event.type.rawValue)", limit: 3)
                self?.handle(event)
            }
        }) { monitors.append(global) }
        if let local = NSEvent.addLocalMonitorForEvents(matching: mask, handler: { [weak self] event in
            MainActor.assumeIsolated {
                Debug.log("local-event type=\(event.type.rawValue)", limit: 3)
                self?.handle(event)
            }
            return event
        }) { monitors.append(local) }

        // Red de seguridad: los monitores globales no reciben eventos durante un arrastre del
        // sistema (por ejemplo, un archivo desde Finder), así que además se consulta el cursor
        // 10 veces por segundo. Solo actúa si algo ha cambiado.
        let watch = Timer(timeInterval: 0.1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.watchdogTick() }
        }
        watch.tolerance = 0.03
        RunLoop.main.add(watch, forMode: .common)
        watchdog = watch

        // Tareas de fondo ligeras: recolocar si cambia el Dock del sistema y mirar la papelera.
        let timer = Timer(timeInterval: 3, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.reposition()
                self?.updateFullScreen()
                self?.updateFence()
                self?.updateTrash()
                // Los permisos y el Dock de macOS pueden cambiar con myDock abierto.
                MinimizeEffect.shared.update()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        timer.tolerance = 0.4
        housekeeping = timer
        updateTrash()
    }

    func updateTrash() {
        guard store.settings.showTrash, trashCheck == nil else { return }
        trashCheck = Task {
            let full = await AppCatalog.trashHasItems()
            if state.trashFull != full { state.trashFull = full }
            trashCheck = nil
        }
    }

    // MARK: Colocación

    /// La pantalla del Dock: la elegida en Ajustes o, en automático, la última a cuyo borde
    /// inferior llevaste el cursor (como el Dock de macOS). Si no está conectada, la principal.
    static var targetScreen: NSScreen? {
        let name = DockStore.shared.settings.screenName
        if !name.isEmpty, let match = NSScreen.screens.first(where: { $0.localizedName == name }) { return match }
        if name.isEmpty, let id = shared.followedDisplay, let match = NSScreen.screens.first(where: { $0.displayID == id }) { return match }
        return NSScreen.screens.first
    }

    // MARK: Seguir al cursor entre pantallas

    /// Si el cursor se queda un momento en el borde inferior de otra pantalla, el Dock se va allí.
    private func trackScreen(_ location: NSPoint) {
        guard store.settings.screenName.isEmpty, NSScreen.screens.count > 1, panel != nil,
              state.drag == nil, state.locks == 0, NSEvent.pressedMouseButtons == 0,
              let current = Self.targetScreen,
              let screen = Self.screenAtBottomEdge(location), screen.displayID != current.displayID
        else {
            if switchCandidate != nil {
                switchCandidate = nil
                screenSwitch?.cancel()
            }
            return
        }
        guard switchCandidate != screen.displayID else { return }
        let id = screen.displayID
        switchCandidate = id
        screenSwitch?.cancel()
        screenSwitch = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled, let self else { return }
            self.switchCandidate = nil
            guard let still = Self.screenAtBottomEdge(NSEvent.mouseLocation), still.displayID == id else { return }
            self.move(to: still)
        }
    }

    /// La pantalla en cuyo borde inferior está el punto, si debajo no hay otra pantalla.
    private static func screenAtBottomEdge(_ location: NSPoint) -> NSScreen? {
        guard let screen = NSScreen.screens.first(where: { NSMouseInRect(location, $0.frame, false) }),
              location.y <= screen.frame.minY + 2 else { return nil }
        let below = NSPoint(x: location.x, y: screen.frame.minY - 6)
        if NSScreen.screens.contains(where: { $0 !== screen && NSMouseInRect(below, $0.frame, false) }) { return nil }
        return screen
    }

    private func move(to screen: NSScreen) {
        Debug.log("screen-switch \(Int(screen.frame.width))x\(Int(screen.frame.height))")
        WindowPreviews.shared.hide()
        PopoverPresenter.shared.close()
        cancelAutoHide()
        state.mouse = nil
        withAnimation(.easeIn(duration: 0.16)) { state.isHidden = true }
        let id = screen.displayID
        Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(190))
            guard let self else { return }
            self.followedDisplay = id
            UserDefaults.standard.set(Int(id), forKey: Self.followedKey)
            self.reposition()
            self.updateFullScreen()
            withAnimation(.dockSettle) { self.state.isHidden = false }
            self.updateFence()
            self.mouseMoved(NSEvent.mouseLocation)
            if self.state.mouse == nil { self.scheduleAutoHide() }
        }
    }

    func reposition() {
        guard let screen = Self.targetScreen else { return }
        let frame = screen.frame
        let target = NSRect(x: frame.minX, y: frame.minY, width: frame.width, height: panelHeight)
        if panel.frame != target { panel.setFrame(target, display: true) }
        state.canvasSize = target.size

        // Si el Dock de macOS sigue visible abajo, myDock se apoya justo encima.
        let systemDockHeight = screen.visibleFrame.minY - frame.minY
        let gap = CGFloat(DockStore.shared.settings.edgeGap)
        let inset: CGFloat = insetOverride ?? (systemDockHeight > 4 ? systemDockHeight + 6 : gap)
        if abs(state.bottomInset - inset) > 0.5 {
            withAnimation(.dockSettle) { state.bottomInset = inset }
        }
    }

    // MARK: Pantalla completa y sitio reservado

    /// Se esconde solo: por el ajuste o porque el escritorio activo es una app a pantalla completa.
    private var hidesItself: Bool { store.settings.autoHide || state.inFullScreen }

    private func updateFullScreen() {
        let full = Debug.fullScreenOverride ?? Spaces.isFullScreen(on: Self.targetScreen)
        guard full != state.inFullScreen else { return }
        Debug.log("fullscreen \(full)")
        state.inFullScreen = full
        cancelAutoHide()
        withAnimation(.dockSettle) { state.isHidden = hidesItself && state.mouse == nil }
        updateFence()
    }

    /// Las ventanas maximizadas dejan libre lo que ocupa el Dock en reposo, más un pequeño margen.
    private func updateFence() {
        guard panel != nil else { return }
        guard store.settings.reserveSpace && !hidesItself && !Debug.isSnapshot else {
            WindowFence.shared.update(enabled: false)
            return
        }
        let rest = state.layout().restBackground
        WindowFence.shared.reserved = max(0, state.canvasSize.height - rest.minY + 4)
        WindowFence.shared.update(enabled: true)
    }

    // MARK: Ratón

    private func handle(_ event: NSEvent) {
        guard trackingEnabled else { return }
        let location = NSEvent.mouseLocation
        lastWatchdogPoint = location
        trackScreen(location)
        if event.type == .leftMouseDragged, state.drag == nil {
            externalDragMoved(location)
        } else {
            mouseMoved(location)
        }
    }

    /// Solo para pruebas: procesa una posición de cursor como si viniera del sistema.
    func debugMouse(_ screenPoint: NSPoint) { mouseMoved(screenPoint) }

    private func watchdogTick() {
        guard trackingEnabled, state.drag == nil else { return }
        let location = NSEvent.mouseLocation
        trackScreen(location)
        if NSEvent.pressedMouseButtons != 0 {
            externalDragMoved(location)
        } else if trackingExternalDrag || location != lastWatchdogPoint || (!panel.ignoresMouseEvents && state.mouse == nil && state.locks == 0) {
            mouseMoved(location)
        }
        lastWatchdogPoint = location
    }

    private func localPoint(_ screenPoint: NSPoint) -> CGPoint {
        CGPoint(x: screenPoint.x - panel.frame.minX, y: panel.frame.maxY - screenPoint.y)
    }

    /// Zona en la que el Dock reacciona. Mientras está magnificado es más generosa,
    /// y siempre llega hasta el borde inferior de la pantalla.
    private func activeZone(expanded: Bool) -> CGRect {
        let layout = state.layout()
        let rest = layout.restBackground
        let m = layout.metrics
        let bottom = state.canvasSize.height
        if expanded {
            let lift = store.settings.magnify ? m.S * (store.settings.magnification - 1) : 0
            let top = rest.minY - lift - 10
            return CGRect(x: rest.minX - m.S, y: top, width: rest.width + m.S * 2, height: bottom - top)
        }
        return CGRect(x: rest.minX - 4, y: rest.minY - 4, width: rest.width + 8, height: bottom - rest.minY + 4)
    }

    private func mouseMoved(_ screenPoint: NSPoint) {
        trackingExternalDrag = false
        guard state.drag == nil else { WindowPreviews.shared.hide(); return }
        let point = localPoint(screenPoint)

        // Dentro de la tarjeta de vistas previas el Dock se queda como está.
        let previews = WindowPreviews.shared
        if previews.isVisible, state.locks == 0,
           let card = previews.cardRect(layout: state.layout(), canvas: state.canvasSize, settings: store.settings),
           card.insetBy(dx: -8, dy: -10).contains(point) {
            cancelAutoHide()
            if panel.ignoresMouseEvents { panel.ignoresMouseEvents = false }
            previews.keep()
            return
        }

        if state.isHidden {
            let rest = state.layout().restBackground
            let atEdge = point.y >= state.canvasSize.height - 2
            guard atEdge && point.x > rest.minX - 40 && point.x < rest.maxX + 40 else {
                edgeReveal?.cancel()
                edgeReveal = nil
                return
            }
            // A pantalla completa hay que dejar el cursor un momento en el borde, para que un
            // roce mientras ves un vídeo o juegas no saque el Dock.
            if state.inFullScreen && !store.settings.autoHide {
                if edgeReveal == nil {
                    edgeReveal = Task { [weak self] in
                        try? await Task.sleep(for: .milliseconds(320))
                        guard !Task.isCancelled, let self else { return }
                        self.edgeReveal = nil
                        let now = self.localPoint(NSEvent.mouseLocation)
                        guard self.state.isHidden, now.y >= self.state.canvasSize.height - 2 else { return }
                        withAnimation(.dockSettle) { self.state.isHidden = false }
                        self.mouseMoved(NSEvent.mouseLocation)
                    }
                }
                return
            }
            cancelAutoHide()
            withAnimation(.dockSettle) { state.isHidden = false }
        }

        let hovering = state.mouse != nil
        if activeZone(expanded: hovering).contains(point) {
            cancelAutoHide()
            if panel.ignoresMouseEvents { panel.ignoresMouseEvents = false }
            if !hovering { Debug.log("hover-begin x=\(Int(point.x))") }
            if point != state.mouse {
                withAnimation(hovering ? .dockTrack : .dockSnappy) { state.mouse = point }
            }
            updatePreview(at: point)
        } else {
            endHover()
        }
    }

    /// Decide qué app enseña sus ventanas según dónde está el cursor.
    private func updatePreview(at point: CGPoint) {
        let previews = WindowPreviews.shared
        guard store.settings.windowPreviews, state.locks == 0, state.drop == nil, !state.isHidden else {
            previews.hide()
            return
        }
        // Por encima del Dock el cursor va de camino a la tarjeta: no se cambia de app.
        if previews.isVisible, point.y < state.layout().restBackground.minY - 2 {
            previews.keep()
            return
        }
        previews.hover(previewTarget(at: point))
    }

    func previewTarget(at point: CGPoint) -> WindowPreviews.Target? {
        let tiles = state.tiles()
        let magnified = state.layout(mouseX: point.x)
        guard let tile = tiles.first(where: { tile in
            guard let frame = magnified.frames[tile.id] else { return false }
            return point.x >= frame.minX && point.x <= frame.maxX
        }) else { return nil }
        return previewTarget(for: tile)
    }

    func previewTarget(for tile: Tile) -> WindowPreviews.Target? {
        let url: URL
        switch tile.content {
        case .finder: url = AppCatalog.finderURL
        case .app(let appURL), .running(let appURL): url = appURL
        default: return nil
        }
        guard let app = RunningApps.shared.previewApp(for: url),
              let frame = state.layout().frames[tile.id] else { return nil }
        return WindowPreviews.Target(
            tileID: tile.id, pid: app.processIdentifier, name: AppCatalog.name(for: url), appURL: url, anchorX: frame.midX
        )
    }

    private func endHover() {
        if state.mouse != nil {
            Debug.log("hover-end")
            withAnimation(.dockSettle) { state.mouse = nil }
        }
        if state.pressed != nil { state.pressed = nil }
        WindowPreviews.shared.hover(nil)
        if state.locks == 0 && state.drop == nil {
            if !panel.ignoresMouseEvents { panel.ignoresMouseEvents = true }
            scheduleAutoHide()
        }
    }

    /// Algo se está arrastrando por la pantalla (quizá un archivo): si se acerca, el panel
    /// tiene que aceptar eventos para poder recibir la suelta.
    private func externalDragMoved(_ screenPoint: NSPoint) {
        trackingExternalDrag = true
        let point = localPoint(screenPoint)
        let near = activeZone(expanded: true).insetBy(dx: -40, dy: -30).contains(point)
        if near {
            if state.isHidden { withAnimation(.dockSettle) { state.isHidden = false } }
            if panel.ignoresMouseEvents { panel.ignoresMouseEvents = false }
        } else if state.mouse == nil && state.locks == 0 && state.drop == nil {
            panel.ignoresMouseEvents = true
        }
    }

    private func scheduleAutoHide() {
        guard hidesItself, !state.isHidden, hideTask == nil else { return }
        hideTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(Int(max(0.05, self?.store.settings.autoHideDelay ?? 0.6) * 1000)))
            guard !Task.isCancelled, let self else { return }
            self.hideTask = nil
            if self.state.mouse == nil && self.state.locks == 0 && self.state.drag == nil && self.state.drop == nil {
                withAnimation(.dockSettle) { self.state.isHidden = true }
            }
        }
    }

    private func cancelAutoHide() {
        hideTask?.cancel()
        hideTask = nil
    }

    // MARK: Bloqueos (menús y popovers)

    func lock() {
        WindowPreviews.shared.hide()
        state.locks += 1
        cancelAutoHide()
        panel.ignoresMouseEvents = false
    }

    func unlock() {
        state.locks = max(0, state.locks - 1)
        if state.locks == 0 { mouseMoved(NSEvent.mouseLocation) }
    }
}

/// Muestra popovers nativos anclados a una tesela del Dock.
@MainActor
final class PopoverPresenter: NSObject, NSPopoverDelegate {
    static let shared = PopoverPresenter()
    private var popover: NSPopover?

    func show<Content: View>(tileID: String, at frame: CGRect, @ViewBuilder content: () -> Content) {
        if DockState.shared.activePopover == tileID {
            close()
            return
        }
        close()
        guard let panel = DockController.shared.panel, let view = panel.contentView else { return }

        let popover = NSPopover()
        popover.behavior = .transient
        popover.animates = true
        popover.delegate = self
        let host = NSHostingController(rootView: content())
        // El popover sigue el tamaño del contenido (al buscar, al entrar en una subcarpeta…).
        host.sizingOptions = [.preferredContentSize]
        popover.contentViewController = host

        // Ancla en la posición de reposo, para que no baile con la magnificación.
        let rest = DockState.shared.layout().frames[tileID] ?? frame
        let rect: NSRect
        if view.isFlipped {
            rect = NSRect(x: rest.minX, y: rest.minY - 6, width: rest.width, height: rest.height)
        } else {
            rect = NSRect(x: rest.minX, y: view.bounds.height - rest.maxY, width: rest.width, height: rest.height + 6)
        }

        self.popover = popover
        DockState.shared.activePopover = tileID
        DockController.shared.lock()
        panel.allowsKey = true
        NSApp.activate(ignoringOtherApps: true)
        popover.show(relativeTo: rect, of: view, preferredEdge: view.isFlipped ? .minY : .maxY)
        popover.contentViewController?.view.window?.makeKey()
    }

    func close() {
        guard let current = popover else { return }
        popover = nil
        current.close()
        finish()
    }

    func popoverDidClose(_ notification: Notification) {
        guard let closed = notification.object as? NSPopover, closed === popover else { return }
        popover = nil
        finish()
    }

    private func finish() {
        DockState.shared.activePopover = nil
        DockController.shared.panel.allowsKey = false
        DockController.shared.unlock()
    }
}

extension NSScreen {
    var displayID: CGDirectDisplayID {
        (deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value ?? 0
    }
}
