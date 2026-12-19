import AppKit

/// Lectura del Dock de macOS (para importar sus apps) y ocultarlo / restaurarlo.
enum SystemDock {
    private static let domain = "com.apple.dock" as CFString
    private static let backupKey = "systemDockBackup"

    private static func value(_ key: String) -> Any? {
        CFPreferencesAppSynchronize(domain)
        return CFPreferencesCopyAppValue(key as CFString, domain)
    }

    static var tileSize: Double? { (value("tilesize") as? NSNumber)?.doubleValue }
    static var isAutoHidden: Bool { (value("autohide") as? NSNumber)?.boolValue ?? false }
    /// El efecto de minimizar elegido en macOS: "genie" (o nada, que es lo mismo), "scale" o "suck".
    static var minimizeEffect: String? { value("mineffect") as? String }

    // MARK: Importar

    static func importedItems() -> [DockItem] {
        var result: [DockItem] = []
        for url in urls(in: "persistent-apps") where FileManager.default.fileExists(atPath: url.path) {
            result.append(DockItem(kind: .app(url)))
        }
        for url in urls(in: "persistent-others") where FileManager.default.fileExists(atPath: url.path) {
            result.append(DockItem(kind: .file(url)))
        }
        return result
    }

    private static func urls(in key: String) -> [URL] {
        guard let entries = value(key) as? [[String: Any]] else { return [] }
        return entries.compactMap { entry in
            guard let tile = entry["tile-data"] as? [String: Any],
                  let file = tile["file-data"] as? [String: Any],
                  let string = file["_CFURLString"] as? String else { return nil }
            let type = (file["_CFURLStringType"] as? NSNumber)?.intValue ?? 15
            if type == 15, let url = URL(string: string) { return url.standardizedFileURL }
            return URL(fileURLWithPath: string)
        }
    }

    // MARK: Ocultar / restaurar

    /// Oculta el Dock de macOS activando su auto-ocultación con un retardo enorme.
    /// Guarda los valores originales para poder restaurarlos.
    static func hide() {
        let defaults = UserDefaults.standard
        if defaults.dictionary(forKey: backupKey) == nil {
            var backup: [String: Any] = [:]
            if let v = value("autohide") { backup["autohide"] = v }
            if let v = value("autohide-delay") { backup["autohide-delay"] = v }
            defaults.set(backup, forKey: backupKey)
        }
        CFPreferencesSetAppValue("autohide" as CFString, kCFBooleanTrue, domain)
        CFPreferencesSetAppValue("autohide-delay" as CFString, NSNumber(value: 1000.0), domain)
        CFPreferencesAppSynchronize(domain)
        restartDock()
    }

    static func restore() {
        let defaults = UserDefaults.standard
        guard let backup = defaults.dictionary(forKey: backupKey) else { return }
        CFPreferencesSetAppValue("autohide" as CFString, backup["autohide"] as CFPropertyList?, domain)
        CFPreferencesSetAppValue("autohide-delay" as CFString, backup["autohide-delay"] as CFPropertyList?, domain)
        CFPreferencesAppSynchronize(domain)
        defaults.removeObject(forKey: backupKey)
        restartDock()
    }

    static var isHiddenByUs: Bool { UserDefaults.standard.dictionary(forKey: backupKey) != nil }

    private static func restartDock() {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/killall")
        task.arguments = ["Dock"]
        try? task.run()
    }
}
