import AppKit
import ApplicationServices

/// Reserva el sitio del Dock. macOS solo aparta las ventanas para su propio Dock: al maximizar o
/// ajustar una ventana con el Dock del sistema oculto, llega hasta el borde inferior y queda detrás
/// de myDock. Con el permiso de Accesibilidad, las ventanas pegadas a ese borde se acortan hasta
/// quedar justo encima. Las que tú colocas a mano detrás del Dock no se tocan, igual que hace macOS.
@MainActor
final class WindowFence {
    static let shared = WindowFence()

    private var observer: AXObserver?
    private var observedPID: pid_t = 0
    private var pending: Task<Void, Never>?
    private var activation: NSObjectProtocol?
    private(set) var isRunning = false

    /// Alto reservado desde el borde inferior de la pantalla; lo fija el controlador del Dock.
    var reserved: CGFloat = 0

    /// Arranca o para según el ajuste, el permiso y si el Dock está a la vista.
    func update(enabled: Bool) {
        let wanted = enabled && AXIsProcessTrusted()
        if wanted == isRunning { return }
        if wanted { start() } else { stop() }
    }

    private func start() {
        isRunning = true
        Debug.log("fence start reserved=\(Int(reserved))")
        activation = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
        ) { [weak self] note in
            let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            MainActor.assumeIsolated { self?.watch(app) }
        }
        watch(NSWorkspace.shared.frontmostApplication)
        // Al activarse, pone en su sitio las ventanas que ya estaban maximizadas.
        for app in NSWorkspace.shared.runningApplications where app.activationPolicy == .regular {
            fence(pid: app.processIdentifier)
        }
    }

    private func stop() {
        isRunning = false
        pending?.cancel()
        if let activation { NSWorkspace.shared.notificationCenter.removeObserver(activation) }
        activation = nil
        unwatch()
    }

    // MARK: Seguimiento de la app activa

    private func watch(_ app: NSRunningApplication?) {
        guard let app, app.processIdentifier != ProcessInfo.processInfo.processIdentifier,
              app.processIdentifier != observedPID else { return }
        unwatch()
        let pid = app.processIdentifier
        var created: AXObserver?
        let callback: AXObserverCallback = { _, _, _, _ in
            MainActor.assumeIsolated { WindowFence.shared.schedule() }
        }
        guard AXObserverCreate(pid, callback, &created) == .success, let created else { return }
        let element = AXUIElementCreateApplication(pid)
        for name in [kAXWindowResizedNotification, kAXWindowMovedNotification,
                     kAXWindowCreatedNotification, kAXFocusedWindowChangedNotification] {
            AXObserverAddNotification(created, element, name as CFString, nil)
        }
        CFRunLoopAddSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(created), .commonModes)
        observer = created
        observedPID = pid
        schedule()
    }

    private func unwatch() {
        if let observer {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .commonModes)
        }
        observer = nil
        observedPID = 0
    }

    /// Espera a que la ventana se quede quieta (y a que sueltes el ratón) antes de tocarla.
    func schedule() {
        guard isRunning else { return }
        pending?.cancel()
        pending = Task { [weak self] in
            repeat {
                try? await Task.sleep(for: .milliseconds(180))
                if Task.isCancelled { return }
            } while NSEvent.pressedMouseButtons != 0
            guard let self, self.isRunning, self.observedPID != 0 else { return }
            self.fence(pid: self.observedPID)
        }
    }

    // MARK: Ajuste

    private func fence(pid: pid_t) {
        guard reserved > 8, let screen = DockController.targetScreen, let primary = NSScreen.screens.first else { return }
        // Accesibilidad mide desde la esquina superior izquierda de la pantalla principal.
        let top = primary.frame.maxY - screen.frame.maxY
        let area = CGRect(x: screen.frame.minX, y: top, width: screen.frame.width, height: screen.frame.height)
        let visibleBottom = primary.frame.maxY - screen.visibleFrame.minY

        let app = AXUIElementCreateApplication(pid)
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(app, kAXWindowsAttribute as CFString, &value) == .success,
              let windows = value as? [AXUIElement] else { return }
        for window in windows {
            guard let frame = frame(of: window), isOrdinary(window),
                  let height = Self.fencedHeight(frame: frame, screen: area, visibleBottom: visibleBottom, reserved: reserved)
            else { continue }
            var size = CGSize(width: frame.width, height: height)
            if let boxed = AXValueCreate(.cgSize, &size) {
                let result = AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, boxed)
                Debug.log("fence resize \(Int(frame.height))→\(Int(height)) ok=\(result == .success)")
            }
        }
    }

    /// El nuevo alto de una ventana que hay que apartar, o `nil` si no hay que tocarla.
    /// Solo cuentan las que macOS ha llevado hasta el borde inferior (maximizar, rellenar, mosaico).
    nonisolated static func fencedHeight(frame: CGRect, screen: CGRect, visibleBottom: CGFloat, reserved: CGFloat) -> CGFloat? {
        guard frame.midX >= screen.minX, frame.midX <= screen.maxX, frame.minY >= screen.minY - 1 else { return nil }
        guard abs(frame.maxY - visibleBottom) <= 3 || abs(frame.maxY - screen.maxY) <= 3 else { return nil }
        let height = (screen.maxY - reserved) - frame.minY
        guard height >= 160, height < frame.height - 1 else { return nil }
        return height
    }

    private func frame(of window: AXUIElement) -> CGRect? {
        var positionValue: CFTypeRef?
        var sizeValue: CFTypeRef?
        guard AXUIElementCopyAttributeValue(window, kAXPositionAttribute as CFString, &positionValue) == .success,
              AXUIElementCopyAttributeValue(window, kAXSizeAttribute as CFString, &sizeValue) == .success,
              let positionValue, let sizeValue,
              CFGetTypeID(positionValue) == AXValueGetTypeID(), CFGetTypeID(sizeValue) == AXValueGetTypeID() else { return nil }
        var position = CGPoint.zero
        var size = CGSize.zero
        // swiftlint:disable force_cast
        guard AXValueGetValue(positionValue as! AXValue, .cgPoint, &position),
              AXValueGetValue(sizeValue as! AXValue, .cgSize, &size) else { return nil }
        // swiftlint:enable force_cast
        return CGRect(origin: position, size: size)
    }

    /// Ventanas normales: ni paneles, ni minimizadas, ni a pantalla completa.
    private func isOrdinary(_ window: AXUIElement) -> Bool {
        func bool(_ attribute: String) -> Bool {
            var value: CFTypeRef?
            guard AXUIElementCopyAttributeValue(window, attribute as CFString, &value) == .success else { return false }
            return (value as? Bool) ?? false
        }
        var subrole: CFTypeRef?
        AXUIElementCopyAttributeValue(window, kAXSubroleAttribute as CFString, &subrole)
        guard (subrole as? String) == (kAXStandardWindowSubrole as String) else { return false }
        return !bool(kAXMinimizedAttribute as String) && !bool("AXFullScreen")
    }
}
