import AppKit
import QuickLookThumbnailing
import SwiftUI
import UniformTypeIdentifiers

// MARK: - Modelo

struct StackItem: Identifiable, Equatable {
    let url: URL
    var id: URL { url }
    var name: String
    var isFolder: Bool
    var isApp: Bool
    var kind: String
    var size: Int?
    var modified: Date
    var added: Date
    /// Subcarpeta en la que está (solo en resultados de búsqueda en profundidad).
    var context = ""
}

enum StackSort: String, CaseIterable {
    case auto, name, modified, added, kind, size

    var title: String {
        switch self {
        case .auto: "Automático"
        case .name: "Nombre"
        case .modified: "Fecha de modificación"
        case .added: "Fecha de adición"
        case .kind: "Clase"
        case .size: "Tamaño"
        }
    }
}

enum StackLoader {
    private static let keys: [URLResourceKey] = [
        .isDirectoryKey, .isPackageKey, .isApplicationKey, .localizedTypeDescriptionKey,
        .fileSizeKey, .contentModificationDateKey, .addedToDirectoryDateKey,
    ]

    private static let keySet = Set(keys)

    static func item(_ url: URL, context: String = "") -> StackItem {
        let values = try? url.resourceValues(forKeys: keySet)
        let isApp = values?.isApplication ?? (url.pathExtension == "app")
        return StackItem(
            url: url,
            name: FileManager.default.displayName(atPath: url.path),
            isFolder: (values?.isDirectory ?? false) && !(values?.isPackage ?? false),
            isApp: isApp,
            kind: isApp ? "Aplicación" : (values?.localizedTypeDescription ?? ""),
            size: values?.fileSize,
            modified: values?.contentModificationDate ?? .distantPast,
            added: values?.addedToDirectoryDate ?? values?.contentModificationDate ?? .distantPast,
            context: context
        )
    }

    struct Request: Equatable {
        let folder: URL
        let sort: StackSort
        let foldersFirst: Bool
        let revision: Int
    }

    @concurrent static func load(_ request: Request, cached: [StackItem]?) async -> (raw: [StackItem], sorted: [StackItem]) {
        var items: [StackItem]
        if let cached {
            items = cached
        } else {
            items = []
            let walker = FileManager.default.enumerator(
                at: request.folder, includingPropertiesForKeys: keys, options: [.skipsHiddenFiles, .skipsSubdirectoryDescendants]
            )
            while !Task.isCancelled, items.count < 1500, let url = walker?.nextObject() as? URL {
                items.append(item(url))
            }
        }
        guard !Task.isCancelled else { return ([], []) }
        return (items, sorted(items, by: request.sort, in: request.folder, foldersFirst: request.foldersFirst))
    }

    /// Índice de las subcarpetas (hasta tres niveles) para que la búsqueda llegue más allá de lo visible.
    @concurrent static func deepItems(in folder: URL) async -> [StackItem] {
        guard let walker = FileManager.default.enumerator(
            at: folder, includingPropertiesForKeys: keys, options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) else { return [] }
        var result: [StackItem] = []
        let base = folder.standardizedFileURL.path
        while !Task.isCancelled, let url = walker.nextObject() as? URL {
            if walker.level == 3 { walker.skipDescendants() }
            guard walker.level > 1 else { continue }   // el primer nivel ya está a la vista
            let parent = url.deletingLastPathComponent().standardizedFileURL.path
            let relative = parent.hasPrefix(base) ? String(parent.dropFirst(base.count)).trimmingCharacters(in: CharacterSet(charactersIn: "/")) : ""
            result.append(item(url, context: relative.replacingOccurrences(of: "/", with: " › ")))
            if result.count >= 6000 { break }
        }
        return result
    }

    static func sorted(_ items: [StackItem], by sort: StackSort, in folder: URL, foldersFirst: Bool) -> [StackItem] {
        var mode = sort
        if mode == .auto { mode = folder.lastPathComponent == "Downloads" ? .added : .name }
        let byName: (StackItem, StackItem) -> Bool = { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        let ordered: [StackItem]
        switch mode {
        case .modified: ordered = items.sorted { $0.modified > $1.modified }
        case .added: ordered = items.sorted { $0.added > $1.added }
        case .kind: ordered = items.sorted { $0.kind == $1.kind ? byName($0, $1) : $0.kind.localizedStandardCompare($1.kind) == .orderedAscending }
        case .size: ordered = items.sorted { ($0.size ?? -1) > ($1.size ?? -1) }
        default: ordered = items.sorted(by: byName)
        }
        guard foldersFirst else { return ordered }
        return ordered.filter(\.isFolder) + ordered.filter { !$0.isFolder }
    }
}

// MARK: - Miniaturas y Vista rápida

@MainActor
enum StackThumbnails {
    private static let cache: NSCache<NSURL, NSImage> = {
        let cache = NSCache<NSURL, NSImage>()
        cache.totalCostLimit = 24 * 1024 * 1024
        cache.countLimit = 400
        return cache
    }()

    static func cached(_ url: URL) -> NSImage? { cache.object(forKey: url as NSURL) }

    static func wants(_ url: URL) -> Bool {
        guard let type = UTType(filenameExtension: url.pathExtension.lowercased()) else { return false }
        return type.conforms(to: .image) || type.conforms(to: .pdf) || type.conforms(to: .movie)
    }

    static func image(for url: URL) async -> NSImage? {
        if let hit = cached(url) { return hit }
        guard wants(url), !Task.isCancelled else { return nil }
        let request = QLThumbnailGenerator.Request(
            fileAt: url, size: CGSize(width: 56, height: 56),
            scale: NSScreen.main?.backingScaleFactor ?? 2, representationTypes: .thumbnail
        )
        guard let result = try? await QLThumbnailGenerator.shared.generateBestRepresentation(for: request), !Task.isCancelled else { return nil }
        let image = result.nsImage
        cache.setObject(image, forKey: url as NSURL, cost: result.cgImage.bytesPerRow * result.cgImage.height)
        return image
    }
}

/// Vista rápida (la de la barra espaciadora del Finder) para un archivo.
/// Una app sin ventanas propias no puede controlar el panel del sistema, así que se usa
/// el visor de Quick Look de macOS, que abre la misma ventana.
@MainActor
final class QuickLook {
    static let shared = QuickLook()
    private var viewer: Process?

    func show(_ url: URL) {
        viewer?.terminate()
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/qlmanage")
        task.arguments = ["-p", url.path]
        task.standardOutput = FileHandle.nullDevice
        task.standardError = FileHandle.nullDevice
        do {
            try task.run()
            viewer = task
            Debug.log("quicklook pid=\(task.processIdentifier)")
        } catch {
            Debug.log("quicklook error=\(error.localizedDescription)")
        }
    }

    func close() {
        viewer?.terminate()
        viewer = nil
    }
}

// MARK: - Contenedor

/// El contenido de una carpeta del Dock: buscador, cuadrícula o lista, orden, navegación por
/// subcarpetas, miniaturas, vista rápida y menú contextual. Todo lo que la pila del Dock nativo no hace.
struct StackView: View {
    let folder: URL
    @State private var trail: [URL]
    @State private var rawItems: [StackItem]?
    @State private var items: [StackItem] = []
    @State private var matches: [StackItem] = []
    @State private var revision = 0
    @State private var didRunDebugActions = false
    @State private var query = ""
    @State private var selected: Int?
    @State private var deep: [StackItem]?
    private var indexing: Bool { !text.isEmpty && deep == nil }
    @State private var forward = true
    @AppStorage("stackListMode") private var listMode = false
    @AppStorage("stackSort") private var sortRaw = StackSort.auto.rawValue
    @AppStorage("stackFoldersFirst") private var foldersFirst = false
    @FocusState private var searching: Bool
    @ObservedObject private var running = RunningApps.shared

    private let columnCount = 5
    private let cell = CGSize(width: 84, height: 94)

    init(folder: URL) {
        self.folder = folder
        _trail = State(initialValue: [folder])
    }

    private var current: URL { trail.last ?? folder }
    private var sort: StackSort { StackSort(rawValue: sortRaw) ?? .auto }
    private var text: String { query.trimmingCharacters(in: .whitespaces) }

    private var shown: [StackItem] { text.isEmpty ? items : matches }

    private func filterResults() {
        let query = text
        guard !query.isEmpty else { matches = []; return }
        let options: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive]
        let local = items.filter { $0.name.range(of: query, options: options) != nil }
        let more = (deep ?? []).lazy.filter { $0.name.range(of: query, options: options) != nil }.prefix(80)
        matches = local + more
    }

    var body: some View {
        let list = shown
        let request = StackLoader.Request(folder: current, sort: sort, foldersFirst: foldersFirst, revision: revision)
        let searchRequest = text.isEmpty ? nil : request
        VStack(spacing: 0) {
            header
            searchField(list)
            Divider().opacity(0.5)
            content(list)
                .id(current)
                .transition(.asymmetric(
                    insertion: .move(edge: forward ? .trailing : .leading).combined(with: .opacity),
                    removal: .opacity
                ))
            Divider().opacity(0.5)
            footer(list)
        }
        .frame(width: 460)
        .clipped()
        .onAppear {
            searching = true
            guard Debug.isSnapshot else { return }
            listMode = Debug.stackList
            sortRaw = StackSort.auto.rawValue
        }
        .task(id: request) {
            let loaded = await StackLoader.load(request, cached: rawItems)
            guard !Task.isCancelled, current == request.folder, revision == request.revision else { return }
            rawItems = loaded.raw
            items = loaded.sorted
            filterResults()
            if Debug.isSnapshot, !didRunDebugActions {
                didRunDebugActions = true
                if Debug.stackEnter, let first = shown.first(where: \.isFolder) { open(first, plain: true) }
                if let text = Debug.stackQuery { query = text }
            }
            if Debug.isSnapshot, Debug.stackQuickLook, let file = shown.first(where: { !$0.isFolder }) {
                QuickLook.shared.show(file.url)
            }
        }
        .task(id: searchRequest) {
            guard let searchRequest, deep == nil else { return }
            let found = await StackLoader.deepItems(in: searchRequest.folder)
            guard !Task.isCancelled, current == searchRequest.folder, revision == searchRequest.revision else { return }
            deep = found
            filterResults()
        }
        .onChange(of: query) { _, _ in
            selected = text.isEmpty ? nil : 0
            filterResults()
        }
    }

    // MARK: Cabecera

    private var header: some View {
        HStack(spacing: 8) {
            if trail.count > 1 {
                StackToolButton(symbol: "chevron.left", help: "Atrás (⌫)") { back() }
            }
            Image(nsImage: AppCatalog.icon(for: current))
                .resizable()
                .frame(width: 26, height: 26)
            VStack(alignment: .leading, spacing: 0) {
                Text(FileManager.default.displayName(atPath: current.path))
                    .font(.system(size: 14, weight: .semibold))
                    .lineLimit(1)
                if trail.count > 1 {
                    Text(trail.dropLast().map { FileManager.default.displayName(atPath: $0.path) }.joined(separator: " › "))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.head)
                }
            }
            Spacer(minLength: 8)
            Menu {
                Picker("Ordenar por", selection: $sortRaw) {
                    ForEach(StackSort.allCases, id: \.rawValue) { Text($0.title).tag($0.rawValue) }
                }
                .pickerStyle(.inline)
                Toggle("Carpetas primero", isOn: $foldersFirst)
            } label: {
                Image(systemName: "arrow.up.arrow.down")
                    .font(.system(size: 11.5, weight: .semibold))
                    .frame(width: 26, height: 24)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .help("Ordenar")
            StackToolButton(symbol: listMode ? "square.grid.2x2" : "list.bullet", help: listMode ? "Ver como cuadrícula" : "Ver como lista") {
                withAnimation(.dockSnappy) { listMode.toggle() }
            }
            StackToolButton(symbol: "arrow.up.forward.square", help: "Abrir en Finder") {
                NSWorkspace.shared.open(current)
                PopoverPresenter.shared.close()
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, 12)
        .padding(.bottom, 8)
    }

    private func searchField(_ list: [StackItem]) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
            TextField("Buscar en \(FileManager.default.displayName(atPath: current.path))", text: $query)
                .textFieldStyle(.plain)
                .focused($searching)
                .onSubmit { if let item = pick(list) { open(item) } }
                .onKeyPress(.downArrow) { move(listMode ? 1 : columnCount, list); return .handled }
                .onKeyPress(.upArrow) { move(listMode ? -1 : -columnCount, list); return .handled }
                .onKeyPress(.rightArrow) { guard query.isEmpty else { return .ignored }; move(1, list); return .handled }
                .onKeyPress(.leftArrow) { guard query.isEmpty else { return .ignored }; move(-1, list); return .handled }
                .onKeyPress(.space) {
                    guard query.isEmpty, let item = pick(list), selected != nil else { return .ignored }
                    QuickLook.shared.show(item.url)
                    return .handled
                }
                .onKeyPress(.delete) {
                    guard query.isEmpty, trail.count > 1 else { return .ignored }
                    back()
                    return .handled
                }
                .onKeyPress(.escape) {
                    guard !query.isEmpty else { return .ignored }
                    query = ""
                    return .handled
                }
            if indexing { ProgressView().controlSize(.small).scaleEffect(0.7) }
            if !query.isEmpty {
                Button { query = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.tertiary) }
                    .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 6)
        .background(.quaternary.opacity(0.55), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .padding(.horizontal, 14)
        .padding(.bottom, 10)
    }

    // MARK: Contenido

    @ViewBuilder
    private func content(_ list: [StackItem]) -> some View {
        if rawItems == nil {
            ProgressView().frame(maxWidth: .infinity, minHeight: 130)
        } else if list.isEmpty {
            VStack(spacing: 6) {
                Image(systemName: text.isEmpty ? "folder" : "magnifyingglass")
                    .font(.system(size: 26, weight: .light))
                    .foregroundStyle(.tertiary)
                Text(text.isEmpty ? "La carpeta está vacía o myDock no tiene acceso a ella." : "Nada coincide con «\(text)».")
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity, minHeight: 130)
            .padding(.horizontal, 20)
        } else {
            ScrollViewReader { proxy in
                ScrollView {
                    if listMode {
                        LazyVStack(spacing: 1) {
                            ForEach(list.enumerated(), id: \.element.id) { index, item in
                                StackRow(item: item, sort: sort, isSelected: selected == index, isRunning: isRunning(item)) { open(item) }
                                    .contextMenu { menu(item) }
                                    .onDrag { NSItemProvider(object: item.url as NSURL) }
                                    .id(item.id)
                            }
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)
                    } else {
                        LazyVGrid(columns: Array(repeating: GridItem(.fixed(cell.width), spacing: 2), count: columnCount), spacing: 2) {
                            ForEach(list.enumerated(), id: \.element.id) { index, item in
                                StackCell(item: item, size: cell, isSelected: selected == index, isRunning: isRunning(item)) { open(item) }
                                    .contextMenu { menu(item) }
                                    .onDrag { NSItemProvider(object: item.url as NSURL) }
                                    .id(item.id)
                            }
                        }
                        .padding(.vertical, 8)
                    }
                }
                .frame(height: height(for: list.count))
                .onChange(of: selected) { _, new in
                    guard let new, new < list.count else { return }
                    withAnimation(.easeOut(duration: 0.12)) { proxy.scrollTo(list[new].id) }
                }
            }
        }
    }

    private func height(for count: Int) -> CGFloat {
        if listMode { return min(CGFloat(count) * 39 + 12, 390) }
        let rows = (count + columnCount - 1) / columnCount
        return min(CGFloat(rows) * (cell.height + 2) + 14, 400)
    }

    private func footer(_ list: [StackItem]) -> some View {
        HStack(spacing: 10) {
            Text(text.isEmpty ? "\(list.count) \(list.count == 1 ? "elemento" : "elementos")" : "\(list.count) \(list.count == 1 ? "resultado" : "resultados")")
            Spacer()
            hint("↩", "abrir")
            hint("espacio", "vista rápida")
            hint("⌘ clic", "Finder")
        }
        .font(.system(size: 10.5))
        .foregroundStyle(.secondary)
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
    }

    private func hint(_ key: String, _ label: String) -> some View {
        HStack(spacing: 4) {
            Text(key)
                .font(.system(size: 9.5, weight: .semibold, design: .rounded))
                .padding(.horizontal, 4)
                .padding(.vertical, 1)
                .background(.quaternary, in: RoundedRectangle(cornerRadius: 4, style: .continuous))
            Text(label)
        }
    }

    // MARK: Menú contextual

    @ViewBuilder
    private func menu(_ item: StackItem) -> some View {
        Button(item.isFolder ? "Entrar en la carpeta" : "Abrir") { open(item, plain: true) }
        if item.isFolder {
            Button("Abrir en Finder") {
                NSWorkspace.shared.open(item.url)
                PopoverPresenter.shared.close()
            }
        } else {
            Button("Vista rápida") { QuickLook.shared.show(item.url) }
        }
        Button("Mostrar en Finder") {
            DockActions.revealInFinder(item.url)
            PopoverPresenter.shared.close()
        }
        Divider()
        Button("Añadir al Dock") { DockActions.pin(item.url) }
            .disabled(DockStore.shared.containsApp(item.url))
        Button("Copiar ruta") {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(item.url.path, forType: .string)
        }
        Button("Copiar") {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.writeObjects([item.url as NSURL])
        }
        if item.isApp, isRunning(item) {
            Divider()
            Button("Salir de \(item.name)") { DockActions.quit(item.url) }
        }
        Divider()
        Button("Trasladar a la papelera", role: .destructive) { trash(item) }
    }

    // MARK: Acciones

    private func isRunning(_ item: StackItem) -> Bool {
        item.isApp && running.isRunning(item.url)
    }

    private func pick(_ list: [StackItem]) -> StackItem? {
        guard !list.isEmpty else { return nil }
        return list[min(selected ?? 0, list.count - 1)]
    }

    private func move(_ delta: Int, _ list: [StackItem]) {
        guard !list.isEmpty else { return }
        guard let now = selected else { selected = 0; return }
        let next = now + delta
        if next >= 0 && next < list.count { selected = next }
    }

    private func open(_ item: StackItem, plain: Bool = false) {
        if !plain, NSEvent.modifierFlags.contains(.command) {
            DockActions.revealInFinder(item.url)
            PopoverPresenter.shared.close()
        } else if item.isFolder {
            go(to: trail + [item.url], forward: true)
        } else {
            if item.isApp { DockActions.openApp(item.url) } else { NSWorkspace.shared.open(item.url) }
            PopoverPresenter.shared.close()
        }
    }

    private func back() {
        guard trail.count > 1 else { return }
        go(to: Array(trail.dropLast()), forward: false)
    }

    private func go(to newTrail: [URL], forward: Bool) {
        guard !newTrail.isEmpty else { return }
        self.forward = forward
        withAnimation(.dockSnappy) {
            trail = newTrail
            rawItems = nil
            items = []
            matches = []
            query = ""
            selected = nil
            deep = nil
        }
        searching = true
    }

    private func trash(_ item: StackItem) {
        let folder = current
        NSWorkspace.shared.recycle([item.url]) { _, error in
            Task { @MainActor in
                guard error == nil else { return }
                withAnimation(.dockSnappy) {
                    if current == folder {
                        rawItems?.removeAll { $0.url == item.url }
                        items.removeAll { $0.url == item.url }
                        deep = nil
                        revision += 1
                        filterResults()
                    }
                }
                DockState.shared.trashFull = true
            }
        }
    }
}

// MARK: - Piezas

private struct StackToolButton: View {
    let symbol: String
    let help: String
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 11.5, weight: .semibold))
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 26, height: 24)
                .background(hovering ? AnyShapeStyle(.quaternary) : AnyShapeStyle(.quaternary.opacity(0.45)), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .help(help)
    }
}

/// Icono del archivo, o su miniatura real si es una imagen, un PDF o un vídeo.
private struct StackIcon: View {
    let item: StackItem
    let side: CGFloat
    @State private var thumbnail: NSImage?

    var body: some View {
        let image = thumbnail ?? StackThumbnails.cached(item.url)
        Group {
            if let image {
                Image(nsImage: image)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: side * 0.09, style: .continuous))
                    .shadow(color: .black.opacity(0.22), radius: 2, y: 1)
                    .padding(side * 0.06)
            } else {
                Image(nsImage: AppCatalog.icon(for: item.url))
                    .resizable()
                    .interpolation(.high)
            }
        }
        .frame(width: side, height: side)
        .task(id: item.url) {
            guard thumbnail == nil, StackThumbnails.wants(item.url) else { return }
            thumbnail = await StackThumbnails.image(for: item.url)
        }
    }
}

private struct StackCell: View {
    let item: StackItem
    let size: CGSize
    let isSelected: Bool
    let isRunning: Bool
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                StackIcon(item: item, side: 52)
                    .scaleEffect(hovering ? 1.08 : 1)
                    .overlay(alignment: .bottom) {
                        if isRunning {
                            Circle().fill(.primary.opacity(0.75)).frame(width: 4, height: 4).offset(y: 4)
                        }
                    }
                    .overlay(alignment: .bottomTrailing) {
                        if item.isFolder {
                            Image(systemName: "chevron.right.circle.fill")
                                .font(.system(size: 13))
                                .symbolRenderingMode(.palette)
                                .foregroundStyle(.white, Color.accentColor)
                                .opacity(hovering || isSelected ? 1 : 0)
                        }
                    }
                Text(item.name)
                    .font(.system(size: 11))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .frame(height: 28, alignment: .top)
                    .padding(.horizontal, 3)
            }
            .frame(width: size.width, height: size.height)
            .background(background, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(.dockSnappy, value: hovering)
        .help(item.context.isEmpty ? item.name : "\(item.name) — en \(item.context)")
    }

    private var background: AnyShapeStyle {
        if isSelected { return AnyShapeStyle(Color.accentColor.opacity(0.28)) }
        return hovering ? AnyShapeStyle(.quaternary) : AnyShapeStyle(.clear)
    }
}

private struct StackRow: View {
    let item: StackItem
    let sort: StackSort
    let isSelected: Bool
    let isRunning: Bool
    let action: () -> Void
    @State private var hovering = false

    private static let relative: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = Locale(identifier: "es_ES")
        formatter.unitsStyle = .full
        return formatter
    }()

    var body: some View {
        Button(action: action) {
            HStack(spacing: 9) {
                StackIcon(item: item, side: 28)
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 5) {
                        Text(item.name).font(.system(size: 12.5, weight: .medium)).lineLimit(1)
                        if isRunning { Circle().fill(.green).frame(width: 5, height: 5) }
                    }
                    Text(subtitle).font(.system(size: 10.5)).foregroundStyle(.secondary).lineLimit(1)
                }
                Spacer(minLength: 8)
                Text(trailing)
                    .font(.system(size: 10.5))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .lineLimit(1)
                if item.isFolder {
                    Image(systemName: "chevron.right").font(.system(size: 9, weight: .bold)).foregroundStyle(.tertiary)
                }
            }
            .padding(.horizontal, 8)
            .frame(height: 38)
            .background(background, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
    }

    private var background: AnyShapeStyle {
        if isSelected { return AnyShapeStyle(Color.accentColor.opacity(0.28)) }
        return hovering ? AnyShapeStyle(.quaternary) : AnyShapeStyle(.clear)
    }

    private var subtitle: String {
        if !item.context.isEmpty { return "en \(item.context)" }
        return item.kind.isEmpty ? (item.isFolder ? "Carpeta" : "Documento") : item.kind
    }

    private var trailing: String {
        if sort == .size || (!item.isFolder && !item.isApp && sort == .kind), let size = item.size, !item.isFolder {
            return ByteCountFormatter.string(fromByteCount: Int64(size), countStyle: .file)
        }
        let date = sort == .modified ? item.modified : item.added
        guard date > .distantPast else { return "" }
        return Self.relative.localizedString(for: date, relativeTo: Date())
    }
}
