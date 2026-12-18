import SwiftUI
import Combine

/// Estado persistente: qué hay en el Dock y cómo se ve.
@MainActor
final class DockStore: ObservableObject {
    static let shared = DockStore()

    @Published var items: [DockItem] = [] { didSet { configurationChanged() } }
    @Published var settings = DockSettings() { didSet { configurationChanged() } }

    private(set) var revision = 0

    private func configurationChanged() {
        revision &+= 1
        scheduleSave()
    }

    private(set) var isFirstLaunch = false
    /// En modo captura (depuración) no se escribe nada en disco.
    var ephemeral = CommandLine.arguments.contains("--snapshot")
    private var saveTask: Task<Void, Never>?
    private var loaded = false

    private struct Snapshot: Codable {
        var items: [DockItem]
        var settings: DockSettings
    }

    private static var fileURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("myDock", isDirectory: true)
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        return base.appendingPathComponent("config.json")
    }

    private init() {
        if let data = try? Data(contentsOf: Self.fileURL),
           let snap = try? JSONDecoder().decode(Snapshot.self, from: data) {
            items = snap.items
            settings = snap.settings
        } else {
            isFirstLaunch = true
            items = Self.defaultItems()
            if let size = SystemDock.tileSize {
                settings.iconSize = min(max(size + 6, 48), 72)
            }
        }
        loaded = true
        if isFirstLaunch { saveNow() }
    }

    /// Las apps del Dock de macOS, con un par de widgets de bienvenida.
    static func defaultItems() -> [DockItem] {
        var result = SystemDock.importedItems()
        result.append(DockItem(kind: .widget(WidgetConfig(kind: .clock))))
        result.append(DockItem(kind: .widget(WidgetConfig(kind: .nowPlaying))))
        result.append(DockItem(kind: .widget(WidgetConfig(kind: .crypto))))
        return result
    }

    // MARK: Edición

    func insert(_ item: DockItem, at index: Int? = nil) {
        let i = min(max(index ?? items.count, 0), items.count)
        items.insert(item, at: i)
    }

    func remove(_ id: UUID) {
        items.removeAll { $0.id == id }
    }

    func move(_ id: UUID, to index: Int) {
        guard let from = items.firstIndex(where: { $0.id == id }) else { return }
        let item = items.remove(at: from)
        items.insert(item, at: min(max(index, 0), items.count))
    }

    func addWidget(_ kind: WidgetKind, at index: Int? = nil) {
        insert(DockItem(kind: .widget(WidgetConfig(kind: kind))), at: index)
    }

    func addFile(_ url: URL, at index: Int? = nil) {
        let isApp = url.pathExtension.lowercased() == "app"
        if isApp, containsApp(url) { return }
        insert(DockItem(kind: isApp ? .app(url) : .file(url)), at: index)
    }

    func containsApp(_ url: URL) -> Bool {
        let target = AppCatalog.bundleID(for: url)
        return items.contains {
            guard case .app(let u) = $0.kind else { return false }
            if u.standardizedFileURL == url.standardizedFileURL { return true }
            return target != nil && AppCatalog.bundleID(for: u) == target
        }
    }

    func updateWidget(_ id: UUID, _ change: (inout WidgetConfig) -> Void) {
        guard let i = items.firstIndex(where: { $0.id == id }),
              case .widget(var config) = items[i].kind else { return }
        change(&config)
        items[i].kind = .widget(config)
    }

    func widgetBinding(_ id: UUID) -> Binding<WidgetConfig>? {
        guard let item = items.first(where: { $0.id == id }), let initial = item.widget else { return nil }
        return Binding(
            get: { [weak self] in self?.items.first(where: { $0.id == id })?.widget ?? initial },
            set: { [weak self] new in self?.updateWidget(id) { $0 = new } }
        )
    }

    func reimportFromSystemDock() {
        let widgets = items.filter { $0.widget != nil }
        items = SystemDock.importedItems() + widgets
    }

    // MARK: Persistencia

    private func scheduleSave() {
        guard loaded, !ephemeral else { return }
        saveTask?.cancel()
        saveTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            self?.saveNow()
        }
    }

    // MARK: Copia de seguridad

    func exportData() -> Data? {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try? encoder.encode(Snapshot(items: items, settings: settings))
    }

    /// Devuelve `false` si el archivo no es una configuración de myDock.
    @discardableResult
    func importData(_ data: Data) -> Bool {
        guard let snap = try? JSONDecoder().decode(Snapshot.self, from: data) else { return false }
        // Las apps que no existan en este Mac se descartan.
        items = snap.items.filter {
            switch $0.kind {
            case .app(let url), .file(let url): FileManager.default.fileExists(atPath: url.path)
            default: true
            }
        }
        var imported = snap.settings
        imported.hideSystemDock = settings.hideSystemDock   // esto se decide en cada Mac
        settings = imported
        return true
    }

    func saveNow() {
        guard !ephemeral else { return }
        let snap = Snapshot(items: items, settings: settings)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(snap) else { return }
        try? data.write(to: Self.fileURL, options: .atomic)
    }
}
