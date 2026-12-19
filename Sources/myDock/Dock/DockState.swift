import SwiftUI

/// Estado efímero de la interfaz: cursor, arrastres, animaciones en curso.
@MainActor
final class DockState: ObservableObject {
    static let shared = DockState()

    /// Posición del cursor en coordenadas de la vista; `nil` si no está sobre el Dock.
    @Published var mouse: CGPoint?
    @Published var drag: DragInfo?
    @Published var drop: DropState?
    @Published var pressed: String?
    @Published var launching: Set<String> = []
    /// Tesela que acaba de recibir una ventana minimizada (da un pequeño salto).
    @Published var landing: String?
    @Published var poofs: [Poof] = []
    @Published var isHidden = false
    /// El escritorio activo es una app a pantalla completa: el Dock se esconde, como el de macOS.
    @Published var inFullScreen = false
    @Published var bottomInset: CGFloat = 6
    @Published var trashFull = false
    /// Tesela con un popover abierto (se mantiene resaltada).
    @Published var activePopover: String?

    /// Tamaño del lienzo del panel, para cálculos fuera de la vista.
    var canvasSize: CGSize = .zero
    /// Menús y popovers abiertos: mientras haya alguno, el Dock no se esconde.
    var locks = 0

    struct Poof: Identifiable, Equatable {
        let id = UUID()
        var location: CGPoint
    }

    private var storeRevision = -1
    private var appsRevision = -1
    private var cachedTiles: [Tile] = []
    private var layoutSize: CGSize = .zero
    private var layoutInset: CGFloat = 0
    private var resting: DockLayout?
    private var magnified: (x: CGFloat, layout: DockLayout)?
    private var insertion: (excluding: String?, centers: [CGFloat])?

    func tiles() -> [Tile] {
        let store = DockStore.shared
        let running = RunningApps.shared
        if storeRevision != store.revision || appsRevision != running.revision {
            cachedTiles = TileBuilder.tiles(store: store, running: running)
            storeRevision = store.revision
            appsRevision = running.revision
            clearLayouts()
        }
        return cachedTiles
    }

    private func clearLayouts() {
        resting = nil
        magnified = nil
        insertion = nil
    }

    private func prepareLayout(size: CGSize) -> [Tile] {
        if size != layoutSize || layoutInset != bottomInset {
            layoutSize = size
            layoutInset = bottomInset
            clearLayouts()
        }
        return tiles()
    }

    func layout(size: CGSize? = nil, mouseX: CGFloat? = nil, drag: DragInfo? = nil, drop: DropState? = nil) -> DockLayout {
        let size = size ?? canvasSize
        let tiles = prepareLayout(size: size)
        let interactive = drag != nil || drop != nil
        if !interactive {
            if mouseX == nil, let resting { return resting }
            if let magnified, magnified.x == mouseX { return magnified.layout }
        }
        let layout = LayoutEngine.compute(
            tiles: tiles, settings: DockStore.shared.settings, size: size,
            bottomInset: bottomInset, mouseX: mouseX, drag: drag, drop: drop
        )
        if !interactive {
            if let mouseX { magnified = (mouseX, layout) } else { resting = layout }
        }
        return layout
    }

    func insertionIndex(x: CGFloat, excluding tileID: String? = nil) -> Int {
        let tiles = prepareLayout(size: canvasSize)
        if insertion == nil || insertion?.excluding != tileID {
            let remaining = tiles.filter { !($0.id == tileID && $0.isPinned) }
            let geometry = remaining.count == tiles.count ? layout() : LayoutEngine.compute(
                tiles: remaining, settings: DockStore.shared.settings, size: canvasSize, bottomInset: bottomInset
            )
            insertion = (tileID, remaining.filter(\.isPinned).compactMap { geometry.frames[$0.id]?.midX })
        }
        return insertion?.centers.firstIndex(where: { $0 >= x }) ?? insertion?.centers.count ?? 0
    }

    func poof(at point: CGPoint) {
        let poof = Poof(location: point)
        poofs.append(poof)
        Task {
            try? await Task.sleep(for: .milliseconds(520))
            poofs.removeAll { $0.id == poof.id }
        }
    }
}

extension Animation {
    static let dockTrack = Animation.interactiveSpring(response: 0.13, dampingFraction: 0.92)
    static let dockSettle = Animation.spring(response: 0.34, dampingFraction: 0.78)
    static let dockSnappy = Animation.spring(response: 0.26, dampingFraction: 0.82)
}
