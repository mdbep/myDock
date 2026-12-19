import AppKit
import ApplicationServices
import ScreenCaptureKit

/// Una ventana abierta de otra app.
struct AppWindow: Identifiable, Equatable {
    let source: SCWindow
    var id: CGWindowID { source.windowID }
    let pid: pid_t
    var title: String
    var frame: CGRect
    /// `false` si está minimizada o en otro escritorio.
    var isOnScreen: Bool

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.id == rhs.id && lhs.pid == rhs.pid && lhs.frame == rhs.frame
            && lhs.title == rhs.title && lhs.isOnScreen == rhs.isOnScreen
    }
}

/// Lista, captura y enfoca las ventanas de las demás apps, para las vistas previas del Dock.
///
/// - Ver las ventanas (título y miniatura) exige el permiso «Grabación de pantalla».
/// - Saltar a una ventana concreta y cerrarla usa Accesibilidad; sin ese permiso se recurre a
///   las mismas funciones internas de macOS que usan los conmutadores de ventanas.
@MainActor
enum WindowCatalog {
    // MARK: Permisos

    static var canCapture: Bool { CGPreflightScreenCaptureAccess() }
    static var canControl: Bool { AXIsProcessTrusted() }

    /// Ya se pidió el permiso y sigue sin concederse. Suele pasar cuando macOS lo guardó para
    /// otra versión de la app: en Ajustes del Sistema aparece activado, pero no se aplica.
    static var captureLooksStale: Bool { !canCapture && UserDefaults.standard.bool(forKey: captureAskedKey) }
    static var controlLooksStale: Bool { !canControl && UserDefaults.standard.bool(forKey: controlAskedKey) }
    private static let captureAskedKey = "askedScreenCapture"
    private static let controlAskedKey = "askedAccessibility"

    /// Al concederse un permiso se olvida que se pidió, para que el aviso no vuelva tras una actualización.
    static func forgetGrantedRequests() {
        if canCapture { UserDefaults.standard.removeObject(forKey: captureAskedKey) }
        if canControl { UserDefaults.standard.removeObject(forKey: controlAskedKey) }
    }

    /// Pide el permiso de grabación y abre su panel de Ajustes del Sistema.
    static func requestCapture() {
        UserDefaults.standard.set(true, forKey: captureAskedKey)
        if !CGRequestScreenCaptureAccess() {
            open(pane: "Privacy_ScreenCapture")
        }
    }

    static func requestControl() {
        UserDefaults.standard.set(true, forKey: controlAskedKey)
        let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        if !AXIsProcessTrustedWithOptions(options) {
            open(pane: "Privacy_Accessibility")
        }
    }

    private static func open(pane: String) {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?\(pane)") {
            NSWorkspace.shared.open(url)
        }
    }

    // MARK: Listado

    /// Ventanas normales de la app, las visibles primero.
    static func windows(for pid: pid_t) async -> [AppWindow] {
        guard canCapture,
              let content = try? await SCShareableContent.excludingDesktopWindows(true, onScreenWindowsOnly: false)
        else { return [] }

        var found: [AppWindow] = []
        for window in content.windows {
            guard window.owningApplication?.processID == pid, window.windowLayer == 0 else { continue }
            let title = (window.title ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            let frame = window.frame
            guard frame.width >= 120, frame.height >= 80 else { continue }
            // Las apps tienen ventanas auxiliares invisibles: las de verdad están en pantalla o tienen título.
            guard window.isOnScreen || !title.isEmpty else { continue }
            found.append(AppWindow(source: window, pid: pid, title: title, frame: frame, isOnScreen: window.isOnScreen))
        }
        // El sistema las entrega de delante hacia atrás; se respeta ese orden dentro de cada grupo.
        return found.filter(\.isOnScreen) + found.filter { !$0.isOnScreen }
    }

    // MARK: Miniaturas

    static func thumbnail(for window: AppWindow, maxPixels: CGSize) async -> NSImage? {
        let filter = SCContentFilter(desktopIndependentWindow: window.source)
        let scale = min(maxPixels.width / max(window.frame.width, 1), maxPixels.height / max(window.frame.height, 1), 2)
        let config = SCStreamConfiguration()
        config.width = max(2, Int(window.frame.width * scale))
        config.height = max(2, Int(window.frame.height * scale))
        config.showsCursor = false
        config.ignoreShadowsSingleWindow = true
        config.scalesToFit = true
        guard let image = try? await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config) else { return nil }
        return NSImage(cgImage: image, size: NSSize(width: image.width, height: image.height))
    }

    // MARK: Enfocar y cerrar

    typealias GetWindowFn = @convention(c) (AXUIElement, UnsafeMutablePointer<CGWindowID>) -> AXError
    nonisolated static let axGetWindow: GetWindowFn? = {
        guard let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "_AXUIElementGetWindow") else { return nil }
        return unsafeBitCast(symbol, to: GetWindowFn.self)
    }()

    private static func axWindow(for window: AppWindow) -> AXUIElement? {
        guard canControl, let axGetWindow else { return nil }
        let app = AXUIElementCreateApplication(window.pid)
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(app, kAXWindowsAttribute as CFString, &value) == .success,
              let list = value as? [AXUIElement] else { return nil }
        for element in list {
            var id: CGWindowID = 0
            if axGetWindow(element, &id) == .success, id == window.id { return element }
        }
        return nil
    }

    /// Trae al frente justo esa ventana (y la saca del Dock si estaba minimizada).
    static func focus(_ window: AppWindow) {
        let app = NSRunningApplication(processIdentifier: window.pid)
        if let element = axWindow(for: window) {
            // Una ventana minimizada vuelve volando desde el icono, si hay foto suya.
            if MinimizeEffect.shared.restore(windowID: window.id, pid: window.pid, element: element) { return }
            AXUIElementSetAttributeValue(element, kAXMinimizedAttribute as CFString, kCFBooleanFalse)
            AXUIElementPerformAction(element, kAXRaiseAction as CFString)
            AXUIElementSetAttributeValue(element, kAXMainAttribute as CFString, kCFBooleanTrue)
            app?.activate()
            Debug.log("window-focus ax id=\(window.id)")
        } else if SkyLight.bringToFront(pid: window.pid, window: window.id) {
            Debug.log("window-focus skylight id=\(window.id)")
        } else {
            app?.activate(options: [.activateAllWindows])
            Debug.log("window-focus app id=\(window.id)")
        }
    }

    /// Cierra la ventana pulsando su botón rojo. Devuelve `false` si no se puede (falta Accesibilidad).
    @discardableResult
    static func close(_ window: AppWindow) -> Bool {
        guard let element = axWindow(for: window) else { return false }
        var button: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, kAXCloseButtonAttribute as CFString, &button) == .success,
              let button, CFGetTypeID(button) == AXUIElementGetTypeID() else { return false }
        // swiftlint:disable:next force_cast
        return AXUIElementPerformAction(button as! AXUIElement, kAXPressAction as CFString) == .success
    }
}

/// Funciones internas del gestor de ventanas, cargadas en tiempo de ejecución: si una versión
/// de macOS las retira, simplemente no se usan.
private enum SkyLight {
    private struct ProcessSerial { var high: UInt32 = 0; var low: UInt32 = 0 }
    private typealias GetProcessFn = @convention(c) (pid_t, UnsafeMutableRawPointer) -> Int32
    private typealias SetFrontFn = @convention(c) (UnsafeMutableRawPointer, UInt32, UInt32) -> Int32
    private typealias PostEventFn = @convention(c) (UnsafeMutableRawPointer, UnsafeMutableRawPointer) -> Int32

    private static let handle = dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight", RTLD_LAZY)
    private static let getProcess: GetProcessFn? = load("GetProcessForPID", from: UnsafeMutableRawPointer(bitPattern: -2))
    private static let setFront: SetFrontFn? = load("_SLPSSetFrontProcessWithOptions", from: handle)
    private static let postEvent: PostEventFn? = load("SLPSPostEventRecordTo", from: handle)

    private static func load<T>(_ name: String, from handle: UnsafeMutableRawPointer?) -> T? {
        guard let handle, let symbol = dlsym(handle, name) else { return nil }
        return unsafeBitCast(symbol, to: T.self)
    }

    static func bringToFront(pid: pid_t, window: CGWindowID) -> Bool {
        guard let getProcess, let setFront, let postEvent else { return false }
        var serial = ProcessSerial()
        guard getProcess(pid, &serial) == 0 else { return false }
        let userGenerated: UInt32 = 0x200
        guard setFront(&serial, window, userGenerated) == 0 else { return false }
        // Dos eventos sintéticos (pulsar y soltar) que convierten la ventana en la principal.
        var bytes = [UInt8](repeating: 0, count: 0xf8)
        bytes[0x04] = 0xf8
        bytes[0x3a] = 0x10
        withUnsafeBytes(of: window) { raw in for (offset, byte) in raw.enumerated() { bytes[0x3c + offset] = byte } }
        for offset in 0x20..<0x30 { bytes[offset] = 0xff }
        for phase: UInt8 in [0x01, 0x02] {
            bytes[0x08] = phase
            _ = bytes.withUnsafeMutableBytes { postEvent(&serial, $0.baseAddress!) }
        }
        return true
    }
}
