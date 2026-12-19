import AppKit
import SwiftUI

/// Todo lo que el Dock puede hacer: abrir, cerrar, arrastrar, soltar.
@MainActor
enum DockActions {
    private static var store: DockStore { .shared }
    private static var state: DockState { .shared }

    // MARK: Clic

    static func activate(_ tile: Tile, frame: CGRect) {
        Debug.log("click tile=\(tile.id.prefix(8))")
        WindowPreviews.shared.hide()
        switch tile.content {
        case .finder:
            openApp(AppCatalog.finderURL, tileID: tile.id)
        case .app(let url), .running(let url):
            openApp(url, tileID: tile.id)
        case .file(let url):
            var isDirectory: ObjCBool = false
            FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory)
            let isPackage = NSWorkspace.shared.isFilePackage(atPath: url.path)
            if isDirectory.boolValue && !isPackage {
                PopoverPresenter.shared.show(tileID: tile.id, at: frame) {
                    StackView(folder: url)
                }
            } else {
                NSWorkspace.shared.open(url)
            }
        case .widget(let config):
            // Algunos widgets actúan con un clic; sus opciones están en "Configurar…".
            switch config.kind {
            case .caffeine:
                Caffeine.shared.toggle()
                Debug.log("caffeine \(Caffeine.shared.active)")
            case .shortcut where QuickActions.shared.run(config, id: tile.itemID):
                Debug.log("shortcut-run")
            case .crypto, .stock, .fx:
                // El clic pide el precio al momento, además de abrir el detalle.
                Market.shared.refreshNow(config)
                configure(tile, frame: frame)
            default:
                configure(tile, frame: frame)
            }
        case .trash:
            NSWorkspace.shared.open(AppCatalog.trashURL)
        case .divider, .spacer:
            break
        }
    }

    /// Abre el popover de un widget.
    static func configure(_ tile: Tile, frame: CGRect) {
        guard let id = tile.itemID, case .widget = tile.content else { return }
        PopoverPresenter.shared.show(tileID: tile.id, at: frame) {
            WidgetDetailView(itemID: id)
        }
    }

    static func duplicate(_ tile: Tile) {
        guard let id = tile.itemID, let index = store.items.firstIndex(where: { $0.id == id }),
              case .widget(let config) = tile.content else { return }
        withAnimation(.dockSettle) { store.insert(DockItem(kind: .widget(config)), at: index + 1) }
    }

    static func openApp(_ url: URL, tileID: String? = nil, with files: [URL] = []) {
        let wasRunning = RunningApps.shared.isRunning(url)
        if !wasRunning, let tileID, store.settings.bounce {
            state.launching.insert(tileID)
            Task {
                // Rebota hasta que la app aparece (o se rinde a los 12 s).
                for _ in 0..<48 {
                    try? await Task.sleep(for: .milliseconds(250))
                    if RunningApps.shared.isRunning(url) { break }
                }
                try? await Task.sleep(for: .milliseconds(350))
                state.launching.remove(tileID)
            }
        }
        let config = NSWorkspace.OpenConfiguration()
        config.activates = true
        if !files.isEmpty {
            NSWorkspace.shared.open(files, withApplicationAt: url, configuration: config)
        } else if wasRunning, let app = RunningApps.shared.runningApp(for: url), !app.isHidden {
            // Con todas sus ventanas minimizadas, la última vuelve volando desde el icono.
            MinimizeEffect.shared.reopen(pid: app.processIdentifier) {
                NSWorkspace.shared.openApplication(at: url, configuration: config)
            }
        } else {
            NSWorkspace.shared.openApplication(at: url, configuration: config)
        }
    }

    static func revealInFinder(_ url: URL) {
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    static func quit(_ url: URL, force: Bool = false) {
        guard let app = RunningApps.shared.runningApp(for: url) else { return }
        if force { app.forceTerminate() } else { app.terminate() }
    }

    static func hide(_ url: URL) {
        RunningApps.shared.runningApp(for: url)?.hide()
    }

    static func pin(_ url: URL, at index: Int? = nil) {
        withAnimation(.dockSettle) { store.addFile(url, at: index) }
    }

    static func remove(_ tile: Tile, frame: CGRect? = nil) {
        guard let id = tile.itemID else { return }
        if let frame { state.poof(at: CGPoint(x: frame.midX, y: frame.midY)) }
        withAnimation(.dockSettle) { store.remove(id) }
    }

    static func emptyTrash() {
        runAppleScript("tell application id \"com.apple.finder\" to empty trash")
        Task {
            try? await Task.sleep(for: .seconds(2))
            DockController.shared.updateTrash()
        }
    }

    static func runAppleScript(_ source: String, completion: (@MainActor (String) -> Void)? = nil) {
        let task = Process()
        let pipe = Pipe()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        task.arguments = ["-e", source]
        task.standardOutput = pipe
        task.standardError = Pipe()
        task.terminationHandler = { _ in
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            let text = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if let completion {
                Task { @MainActor in completion(text) }
            }
        }
        try? task.run()
    }

    // MARK: Arrastrar dentro del Dock

    static func dragChanged(_ tile: Tile, to location: CGPoint) {
        let layout = state.layout()
        let rest = layout.restBackground
        let m = layout.metrics
        let outside = location.y < rest.minY - m.S * 0.8
        let insertion = state.insertionIndex(x: location.x, excluding: tile.id)

        let info = DragInfo(
            tileID: tile.id, itemID: tile.itemID, span: tile.span,
            location: location, insertion: insertion, isOutside: outside
        )
        if state.drag == nil {
            Debug.log("drag-begin tile=\(tile.id.prefix(8))")
            state.mouse = nil
            PopoverPresenter.shared.close()
            withAnimation(.dockSnappy) { state.drag = info }
        } else if state.drag?.insertion != insertion || state.drag?.isOutside != outside {
            var moved = state.drag!
            moved.location = location
            state.drag = moved
            withAnimation(.dockSettle) { state.drag = info }
        } else {
            state.drag = info
        }
    }

    static func dragEnded(_ tile: Tile) {
        guard let drag = state.drag else { return }
        Debug.log("drag-end outside=\(drag.isOutside) insertion=\(drag.insertion ?? -1)")
        if drag.isOutside {
            if let id = tile.itemID {
                state.poof(at: drag.location)
                state.drag = nil
                withAnimation(.dockSettle) { store.remove(id) }
            } else {
                withAnimation(.dockSettle) { state.drag = nil }
            }
            return
        }
        withAnimation(.dockSettle) {
            if let id = tile.itemID {
                store.move(id, to: drag.insertion ?? 0)
            } else if case .running(let url) = tile.content {
                store.addFile(url, at: drag.insertion)
            }
            state.drag = nil
        }
    }

    // MARK: Menú de fondo

    static func addSpacer() {
        withAnimation(.dockSettle) { store.insert(DockItem(kind: .spacer)) }
    }

    static func addWidget(_ kind: WidgetKind, at index: Int? = nil) {
        withAnimation(.dockSettle) { store.addWidget(kind, at: index) }
    }
}
