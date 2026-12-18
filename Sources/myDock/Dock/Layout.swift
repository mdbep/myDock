import SwiftUI

/// Medidas derivadas del tamaño de icono. Todo escala a partir de `S`.
struct DockMetrics {
    let S: CGFloat
    var roundness: CGFloat = 0.72
    var spacing: CGFloat = 1

    var gap: CGFloat { (S * 0.035 * spacing).rounded() }
    var padH: CGFloat { (S * 0.13).rounded() }
    var padTop: CGFloat { (S * 0.07).rounded() }
    var padBottom: CGFloat { max(7, (S * 0.11).rounded()) }
    var dockHeight: CGFloat { S + padTop + padBottom }
    var dividerWidth: CGFloat { max(9, (S * 0.2).rounded()) }
    var spacerWidth: CGFloat { (S * 0.45).rounded() }
    var cornerRadius: CGFloat { dockHeight * 0.5 * min(max(roundness, 0), 1) }
    /// Radio de influencia de la magnificación a cada lado del cursor.
    var reach: CGFloat { S * 2.7 }

    func width(span: Int) -> CGFloat {
        S * CGFloat(span) + gap * CGFloat(max(span - 1, 0))
    }
}

struct DragInfo: Equatable {
    var tileID: String
    var itemID: UUID?
    var span: Int
    var location: CGPoint
    var insertion: Int?
    var isOutside = false
}

struct DropState: Equatable {
    enum Target: Equatable {
        case insert(Int)
        case openWith(String)
        case trash
        case none
    }
    var target: Target
    var span = 1

    var insertion: Int? {
        if case .insert(let i) = target { return i }
        return nil
    }
}

struct DockLayout {
    var frames: [String: CGRect] = [:]
    var background: CGRect = .zero
    var restBackground: CGRect = .zero
    var metrics: DockMetrics
}

enum LayoutEngine {
    private struct Slot {
        let id: String
        let width: CGFloat
        /// Cuánto participa en la magnificación (1 iconos, menos los widgets, 0 separadores).
        let weight: CGFloat
    }

    private static let placeholderID = "__placeholder"

    private static func slot(for tile: Tile, _ m: DockMetrics) -> Slot {
        switch tile.content {
        case .divider: Slot(id: tile.id, width: m.dividerWidth, weight: 0)
        case .spacer: Slot(id: tile.id, width: m.spacerWidth, weight: 0)
        case .widget(let c): Slot(id: tile.id, width: m.width(span: c.span), weight: c.span == 1 ? 0.8 : (c.span == 2 ? 0.42 : 0.3))
        default: Slot(id: tile.id, width: m.S, weight: 1)
        }
    }

    static func compute(
        tiles: [Tile],
        settings: DockSettings,
        size: CGSize,
        bottomInset: CGFloat,
        mouseX: CGFloat? = nil,
        drag: DragInfo? = nil,
        drop: DropState? = nil
    ) -> DockLayout {
        // 1. Huecos: se quita la tesela arrastrada y se abre sitio donde caería.
        let draggedPinned = drag.flatMap { d in tiles.first { $0.id == d.tileID && $0.isPinned } }
        let pinnedStart = tiles.first?.content == .finder ? 1 : 0
        let insertion = drag.map { $0.isOutside ? nil : $0.insertion } ?? drop?.insertion

        func buildSlots(_ m: DockMetrics) -> [Slot] {
            var slots = tiles.filter { $0.id != draggedPinned?.id }.map { slot(for: $0, m) }
            if let insertion {
                let span = drag?.span ?? drop?.span ?? 1
                let index = min(pinnedStart + insertion, slots.count)
                slots.insert(Slot(id: placeholderID, width: m.width(span: span), weight: 0), at: index)
            }
            return slots
        }
        func restWidth(_ slots: [Slot], _ m: DockMetrics) -> CGFloat {
            slots.reduce(0) { $0 + $1.width } + m.gap * CGFloat(max(slots.count - 1, 0)) + m.padH * 2
        }

        // Si no cabe en la pantalla, todo el Dock encoge lo justo (como el de macOS).
        let roundness = CGFloat(settings.cornerRoundness)
        let spacing = CGFloat(settings.spacing)
        var m = DockMetrics(S: settings.iconSize, roundness: roundness, spacing: spacing)
        var slots = buildSlots(m)
        let available = max(size.width - 20, 100)
        for _ in 0..<3 where restWidth(slots, m) > available {
            m = DockMetrics(S: max(20, (m.S * available / restWidth(slots, m)).rounded(.down)), roundness: roundness, spacing: spacing)
            slots = buildSlots(m)
        }
        var layout = DockLayout(metrics: m)
        layout.frames.reserveCapacity(slots.count)

        // 2. Posición en reposo, centrada.
        let restTotal = slots.reduce(0) { $0 + $1.width } + m.gap * CGFloat(max(slots.count - 1, 0))
        let margin = m.padH + 10
        let restLeft: CGFloat = switch settings.alignment {
        case .left: margin
        case .center: ((size.width - restTotal) / 2).rounded()
        case .right: size.width - restTotal - margin
        }
        let bgBottom = size.height - bottomInset
        let tileBottom = bgBottom - m.padBottom

        layout.restBackground = CGRect(
            x: restLeft - m.padH, y: bgBottom - m.dockHeight,
            width: restTotal + m.padH * 2, height: m.dockHeight
        )

        // 3. Escala de cada hueco según la distancia al cursor.
        let magnifying = settings.magnify && settings.magnification > 1.01 && drag == nil && drop == nil
        let cursor = magnifying ? mouseX.map { min(max($0, restLeft), restLeft + restTotal) } : nil

        var scales: [CGFloat] = []
        scales.reserveCapacity(slots.count)
        var x = restLeft
        for slot in slots {
            var scale: CGFloat = 1
            if let cursor, slot.weight > 0 {
                // En teselas anchas se mide hasta el punto más cercano de su zona central.
                let half = min(slot.width, m.S) / 2
                let nearest = min(max(cursor, x + half), x + slot.width - half)
                let t = abs(cursor - nearest) / m.reach
                if t < 1 {
                    let falloff = (cos(t * .pi) + 1) / 2
                    scale = 1 + (settings.magnification - 1) * falloff * slot.weight
                }
            }
            scales.append(scale)
            x += slot.width + m.gap
        }

        // 4. Anclar: lo que hay bajo el cursor se queda bajo el cursor.
        var left = restLeft
        if let cursor {
            var rest = restLeft
            var scaled: CGFloat = 0
            var anchor: CGFloat = 0
            for (i, slot) in slots.enumerated() {
                let w = slot.width * scales[i]
                if cursor <= rest + slot.width || i == slots.count - 1 {
                    let t = min(max((cursor - rest) / slot.width, 0), 1)
                    anchor = scaled + t * w
                    break
                }
                rest += slot.width
                scaled += w
                if cursor <= rest + m.gap {
                    anchor = scaled + (cursor - rest)
                    break
                }
                rest += m.gap
                scaled += m.gap
            }
            left = cursor - anchor
        }

        // 5. Marcos finales.
        var cursorX = left
        for (i, slot) in slots.enumerated() {
            let w = slot.width * scales[i]
            let h = m.S * scales[i]
            if slot.id != placeholderID {
                layout.frames[slot.id] = CGRect(x: cursorX, y: tileBottom - h, width: w, height: h)
            }
            cursorX += w + m.gap
        }
        let right = cursorX - m.gap
        layout.background = CGRect(
            x: left - m.padH, y: bgBottom - m.dockHeight,
            width: (right - left) + m.padH * 2, height: m.dockHeight
        )

        // 6. La tesela arrastrada flota bajo el cursor.
        if let drag {
            let w = m.width(span: drag.span) * 1.08
            let h = m.S * 1.08
            layout.frames[drag.tileID] = CGRect(
                x: drag.location.x - w / 2, y: drag.location.y - h / 2, width: w, height: h
            )
        }
        return layout
    }
}

/// Construye la lista de teselas a partir de la configuración y las apps abiertas.
@MainActor
enum TileBuilder {
    static func tiles(store: DockStore, running: RunningApps) -> [Tile] {
        let settings = store.settings
        var tiles: [Tile] = []

        if settings.showFinder {
            tiles.append(Tile(id: "finder", content: .finder))
        }

        var pinnedBundleIDs = Set<String>(["com.apple.finder"])
        var pinnedPaths = Set<String>()
        for item in store.items {
            let content: Tile.Content
            switch item.kind {
            case .app(let url):
                content = .app(url)
                if let id = AppCatalog.bundleID(for: url) { pinnedBundleIDs.insert(id) }
                pinnedPaths.insert(url.standardizedFileURL.path)
            case .file(let url): content = .file(url)
            case .widget(let config): content = .widget(config)
            case .spacer: content = .spacer
            }
            tiles.append(Tile(id: item.id.uuidString, content: content, itemID: item.id))
        }

        if settings.showRunning {
            let extra = running.apps.filter { app in
                guard let url = app.bundleURL else { return false }
                if let id = app.bundleIdentifier, pinnedBundleIDs.contains(id) { return false }
                return !pinnedPaths.contains(url.standardizedFileURL.path)
            }
            if !extra.isEmpty {
                tiles.append(Tile(id: "divider-running", content: .divider))
                for app in extra {
                    guard let url = app.bundleURL else { continue }
                    tiles.append(Tile(id: "running-\(app.processIdentifier)", content: .running(url)))
                }
            }
        }

        if settings.showTrash {
            tiles.append(Tile(id: "divider-trash", content: .divider))
            tiles.append(Tile(id: "trash", content: .trash))
        }
        return tiles
    }
}
