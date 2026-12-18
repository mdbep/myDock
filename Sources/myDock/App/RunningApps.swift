import AppKit
import Combine

/// Nombres, iconos e identificadores de apps y archivos, con caché.
@MainActor
enum AppCatalog {
    nonisolated static let finderURL = URL(fileURLWithPath: "/System/Library/CoreServices/Finder.app")
    nonisolated static let trashURL = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".Trash")

    private static let icons: NSCache<NSString, NSImage> = {
        let cache = NSCache<NSString, NSImage>()
        cache.countLimit = 384
        return cache
    }()
    private static var bundleIDs: [String: String] = [:]
    private static var standardPaths: [URL: String] = [:]

    static func standardPath(for url: URL) -> String {
        if let path = standardPaths[url] { return path }
        let path = url.standardizedFileURL.path
        standardPaths[url] = path
        return path
    }

    private static var names: [String: String] = [:]

    static func icon(for url: URL) -> NSImage {
        if let cached = icons.object(forKey: url.path as NSString) { return cached }
        let image = NSWorkspace.shared.icon(forFile: url.path)
        image.size = NSSize(width: 128, height: 128)
        icons.setObject(image, forKey: url.path as NSString)
        return image
    }

    static func bundleID(for url: URL) -> String? {
        if let cached = bundleIDs[url.path] { return cached.isEmpty ? nil : cached }
        let id = Bundle(url: url)?.bundleIdentifier
        bundleIDs[url.path] = id ?? ""
        return id
    }

    static func name(for url: URL) -> String {
        if let cached = names[url.path] { return cached }
        var name = FileManager.default.displayName(atPath: url.path)
        if name.lowercased().hasSuffix(".app") { name.removeLast(4) }
        names[url.path] = name
        return name
    }

    static func trashIcon(full: Bool) -> NSImage {
        let key = full ? "trashfull" : "trashempty"
        if let cached = icons.object(forKey: key as NSString) { return cached }
        let path = "/System/Library/CoreServices/Dock.app/Contents/Resources/\(key)@2x.png"
        let image = NSImage(contentsOfFile: path)
            ?? NSImage(named: full ? NSImage.trashFullName : NSImage.trashEmptyName)
            ?? NSImage()
        icons.setObject(image, forKey: key as NSString)
        return image
    }

    @concurrent static func trashHasItems() async -> Bool {
        let entries = FileManager.default.enumerator(
            at: trashURL, includingPropertiesForKeys: [], options: [.skipsSubdirectoryDescendants]
        )
        while let url = entries?.nextObject() as? URL {
            if url.lastPathComponent != ".DS_Store" { return true }
        }
        return false
    }
}

/// Apps abiertas ahora mismo, para los indicadores y la sección de apps recientes.
@MainActor
final class RunningApps: ObservableObject {
    static let shared = RunningApps()

    @Published private(set) var apps: [NSRunningApplication] = []
    @Published private(set) var frontmostBundleID: String?

    private(set) var revision = 0
    private var byBundleID: [String: NSRunningApplication] = [:]
    private var byPath: [String: NSRunningApplication] = [:]
    private var allApps: [NSRunningApplication] = []
    private var previewAppsByPath: [String: NSRunningApplication] = [:]

    private var observers: [NSObjectProtocol] = []

    private init() {
        refresh()
        let center = NSWorkspace.shared.notificationCenter
        let names: [NSNotification.Name] = [
            NSWorkspace.didLaunchApplicationNotification,
            NSWorkspace.didTerminateApplicationNotification,
            NSWorkspace.didActivateApplicationNotification,
        ]
        for name in names {
            observers.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.refresh() }
            })
        }
    }

    private func refresh() {
        let own = Bundle.main.bundleIdentifier
        let all = NSWorkspace.shared.runningApplications
        let list = all
            .filter { $0.activationPolicy == .regular && $0.bundleURL != nil && $0.bundleIdentifier != own }
            .sorted { ($0.launchDate ?? .distantPast) < ($1.launchDate ?? .distantPast) }
        // Se indexan al cambiar las apps, para no consultar LaunchServices en cada movimiento.
        if all != allApps {
            previewAppsByPath = pathIndex(all)
            allApps = all
        }
        if list != apps {
            byPath = pathIndex(list)
            byBundleID = [:]
            for app in list.reversed() {
                if let id = app.bundleIdentifier { byBundleID[id] = app }
            }
            revision &+= 1
            apps = list
        }
        let front = NSWorkspace.shared.frontmostApplication?.bundleIdentifier
        if front != frontmostBundleID { frontmostBundleID = front }
    }

    private func pathIndex(_ list: [NSRunningApplication]) -> [String: NSRunningApplication] {
        var index: [String: NSRunningApplication] = [:]
        for app in list.reversed() {
            if let url = app.bundleURL { index[AppCatalog.standardPath(for: url)] = app }
        }
        return index
    }

    func runningApp(for url: URL) -> NSRunningApplication? {
        if let id = AppCatalog.bundleID(for: url), let app = byBundleID[id] { return app }
        return byPath[AppCatalog.standardPath(for: url)]
    }

    func previewApp(for url: URL) -> NSRunningApplication? {
        runningApp(for: url) ?? previewAppsByPath[AppCatalog.standardPath(for: url)]
    }

    func isRunning(_ url: URL) -> Bool { runningApp(for: url) != nil }
}
