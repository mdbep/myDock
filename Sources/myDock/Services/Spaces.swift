import AppKit

/// Saber si el escritorio activo de una pantalla es una app a pantalla completa.
/// macOS no lo expone; se pregunta al gestor de ventanas con funciones internas cargadas en
/// tiempo de ejecución. Si faltan, la respuesta es siempre «no» y el Dock se queda como está.
@MainActor
enum Spaces {
    private typealias ConnectionFn = @convention(c) () -> Int32
    private typealias CopySpacesFn = @convention(c) (Int32) -> Unmanaged<CFArray>?

    private static let handle = dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight", RTLD_LAZY)
    private static let connection: ConnectionFn? = load("SLSMainConnectionID") ?? load("CGSMainConnectionID")
    private static let copySpaces: CopySpacesFn? = load("SLSCopyManagedDisplaySpaces") ?? load("CGSCopyManagedDisplaySpaces")

    private static func load<T>(_ name: String) -> T? {
        guard let handle, let symbol = dlsym(handle, name) else { return nil }
        return unsafeBitCast(symbol, to: T.self)
    }

    private static let fullScreenType = 4

    static func isFullScreen(on screen: NSScreen?) -> Bool {
        guard let screen, let connection, let copySpaces,
              let displays = copySpaces(connection())?.takeRetainedValue() as? [[String: Any]] else { return false }
        let wanted = identifier(of: screen)
        // Con «Las pantallas tienen Spaces separados» apagado solo hay una entrada, llamada "Main".
        let entry = displays.first { ($0["Display Identifier"] as? String) == wanted } ?? (displays.count == 1 ? displays.first : nil)
        guard let current = entry?["Current Space"] as? [String: Any] else { return false }
        return (current["type"] as? Int) == fullScreenType
    }

    private static func identifier(of screen: NSScreen) -> String? {
        guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber,
              let uuid = CGDisplayCreateUUIDFromDisplayID(number.uint32Value)?.takeRetainedValue() else { return nil }
        return CFUUIDCreateString(nil, uuid) as String
    }
}
