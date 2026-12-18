import AppKit
import SwiftUI

/// Vistas previas de ventanas: al dejar el cursor sobre una app abierta aparece una tarjeta con
/// sus ventanas, actualizadas en vivo; un clic salta a la que elijas.
@MainActor
final class WindowPreviews: ObservableObject {
    static let shared = WindowPreviews()

    struct Target: Equatable {
        var tileID: String
        var pid: pid_t
        var name: String
        var appURL: URL
        /// Centro de la tesela en reposo, en coordenadas del lienzo del Dock.
        var anchorX: CGFloat
    }

    @Published private(set) var current: Target?
    @Published private(set) var windows: [AppWindow] = []
    @Published private(set) var thumbnails: [CGWindowID: NSImage] = [:]
    /// La tarjeta que explica el permiso, en lugar de las ventanas.
    @Published private(set) var needsPermission = false

    private var pendingTile: String?
    private var showTask: Task<Void, Never>?
    private var hideTask: Task<Void, Never>?
    private var refreshTask: Task<Void, Never>?

    private static let hintKey = "windowPreviewHintDismissed"

    var isVisible: Bool { current != nil }

    // MARK: Geometría (compartida por la vista y por el seguimiento del ratón)

    static let itemWidth: CGFloat = 172
    static let itemGap: CGFloat = 8
    static let padding: CGFloat = 12
    static let headerHeight: CGFloat = 20
    static let titleHeight: CGFloat = 16
    /// La vista previa solo aparece si la app tiene al menos estas ventanas.
    static let minimumWindows = 2
    static var permissionSize: CGSize {
        CGSize(width: 320, height: (Debug.staleOverride ?? WindowCatalog.captureLooksStale) ? 162 : 118)
    }

    /// Alto de las miniaturas: 104 pt si cabe; menos con iconos muy grandes.
    static func thumbHeight(available: CGFloat) -> CGFloat {
        let chrome = padding * 2 + headerHeight + 8 + 6 + titleHeight + 12
        return max(56, min(104, available - chrome))
    }

    func cardRect(layout: DockLayout, canvas: CGSize, settings: DockSettings) -> CGRect? {
        guard let current else { return nil }
        let rest = layout.restBackground
        let lift = settings.magnify ? layout.metrics.S * (settings.magnification - 1) : 0
        let bottom = rest.minY - lift - 14
        let size: CGSize
        if needsPermission {
            size = Self.permissionSize
        } else {
            let count = CGFloat(max(1, windows.count))
            let wanted = count * Self.itemWidth + (count - 1) * Self.itemGap + Self.padding * 2
            let thumb = Self.thumbHeight(available: bottom - 8)
            let height = Self.padding * 2 + Self.headerHeight + 8 + thumb + 6 + Self.titleHeight + 12
            size = CGSize(width: min(canvas.width - 24, max(220, wanted)), height: height)
        }
        let half = size.width / 2
        let midX = min(max(current.anchorX, half + 12), canvas.width - half - 12)
        return CGRect(x: midX - half, y: bottom - size.height, width: size.width, height: size.height)
    }

    // MARK: Seguimiento

    /// El cursor está sobre esta app (o sobre ninguna, con `nil`).
    func hover(_ target: Target?) {
        guard let target else {
            pendingTile = nil
            showTask?.cancel()
            scheduleHide()
            return
        }
        cancelHide()
        if current?.tileID == target.tileID || pendingTile == target.tileID { return }
        pendingTile = target.tileID
        showTask?.cancel()
        // La primera vez espera un poco, para no saltar al cruzar el Dock; ya abierta, cambia rápido.
        let delay = isVisible ? 140 : 480
        showTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(delay))
            guard !Task.isCancelled, let self, self.pendingTile == target.tileID else { return }
            await self.present(target)
            if !Task.isCancelled, self.pendingTile == target.tileID { self.pendingTile = nil }
        }
    }

    /// El cursor está dentro de la tarjeta, o de camino a ella.
    func keep() {
        pendingTile = nil
        showTask?.cancel()
        cancelHide()
    }

    func hide() {
        pendingTile = nil
        showTask?.cancel()
        cancelHide()
        refreshTask?.cancel()
        refreshTask = nil
        guard current != nil else { return }
        withAnimation(.easeOut(duration: 0.12)) {
            current = nil
            needsPermission = false
        }
        windows = []
        thumbnails = [:]
    }

    private func scheduleHide() {
        guard isVisible, hideTask == nil else { return }
        hideTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(260))
            guard !Task.isCancelled, let self else { return }
            self.hideTask = nil
            self.hide()
        }
    }

    private func cancelHide() {
        hideTask?.cancel()
        hideTask = nil
    }

    // MARK: Contenido

    func present(_ target: Target) async {
        guard WindowCatalog.canCapture, Debug.staleOverride == nil else {
            // Sin permiso se explica una sola vez; después, el Dock no molesta.
            guard Debug.staleOverride != nil
                    || (!UserDefaults.standard.bool(forKey: Self.hintKey) && !Debug.isSnapshot) else { return }
            refreshTask?.cancel()
            windows = []
            thumbnails = [:]
            withAnimation(.dockSnappy) {
                needsPermission = true
                current = target
            }
            return
        }
        let list = await WindowCatalog.windows(for: target.pid)
        guard !Task.isCancelled else { return }
        // Con una sola ventana no hay nada que elegir: un clic en el icono ya lleva a ella.
        guard list.count >= Self.minimumWindows else {
            Debug.log("preview skipped windows=\(list.count)")
            if current != nil { hide() }
            return
        }
        thumbnails = thumbnails.filter { entry in list.contains { $0.id == entry.key } }
        withAnimation(.dockSnappy) {
            needsPermission = false
            windows = list
            current = target
        }
        startRefreshing(target)
    }

    /// Mientras la tarjeta está abierta, las miniaturas se renuevan cada segundo.
    private func startRefreshing(_ target: Target) {
        refreshTask?.cancel()
        refreshTask = Task { [weak self] in
            var round = 0
            while !Task.isCancelled {
                guard let self, self.current?.tileID == target.tileID else { return }
                if round > 0, round % 2 == 0 {
                    let list = await WindowCatalog.windows(for: target.pid)
                    guard !Task.isCancelled, self.current?.tileID == target.tileID else { return }
                    if list.count < Self.minimumWindows { self.hide(); return }
                    if list != self.windows { withAnimation(.dockSettle) { self.windows = list } }
                }
                let limit = CGSize(width: Self.itemWidth * 2, height: 104 * 2)
                let visible = self.windows.prefix(12)
                let ids = Set(visible.map(\.id))
                var updated = self.thumbnails.filter { ids.contains($0.key) }
                for window in visible {
                    let image = await WindowCatalog.thumbnail(for: window, maxPixels: limit)
                    guard !Task.isCancelled, self.current?.tileID == target.tileID else { return }
                    if let image {
                        if updated.isEmpty, self.thumbnails.isEmpty, self.windows.contains(where: { $0.id == window.id }) {
                            self.thumbnails[window.id] = image
                        }
                        updated[window.id] = image
                    }
                }
                let remaining = Set(self.windows.map(\.id))
                self.thumbnails = updated.filter { remaining.contains($0.key) }
                round += 1
                try? await Task.sleep(for: .milliseconds(1000))
            }
        }
    }

    // MARK: Acciones

    func open(_ window: AppWindow) {
        WindowCatalog.focus(window)
        hide()
    }

    func close(_ window: AppWindow) {
        guard WindowCatalog.close(window) else { return }
        withAnimation(.dockSettle) { windows.removeAll { $0.id == window.id } }
        if windows.isEmpty { hide() }
    }

    func grantCapture() {
        WindowCatalog.requestCapture()
        hide()
    }

    func dismissHint() {
        UserDefaults.standard.set(true, forKey: Self.hintKey)
        hide()
    }

    /// Al activar la función desde Ajustes, la explicación puede volver a salir.
    static func resetHint() {
        UserDefaults.standard.removeObject(forKey: hintKey)
    }
}

// MARK: - Tarjeta

struct WindowPreviewCard: View {
    @ObservedObject private var previews = WindowPreviews.shared
    let size: CGSize
    let scheme: ColorScheme

    var body: some View {
        Group {
            if previews.needsPermission {
                permission
            } else {
                content
            }
        }
        .frame(width: size.width, height: size.height)
        .background {
            ZStack {
                if NativeDockGlass.canPinAppearance {
                    NativeDockGlass(radius: 18, dark: scheme == .dark, material: .frosted)
                } else {
                    RoundedRectangle(cornerRadius: 18, style: .continuous).fill(.regularMaterial)
                }
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.5)
            }
            .shadow(color: .black.opacity(0.22), radius: 18, y: 8)
        }
        .environment(\.colorScheme, scheme)
    }

    private var thumbHeight: CGFloat {
        size.height - (WindowPreviews.padding * 2 + WindowPreviews.headerHeight + 8 + 6 + WindowPreviews.titleHeight + 12)
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let current = previews.current {
                HStack(spacing: 6) {
                    Image(nsImage: AppCatalog.icon(for: current.appURL))
                        .resizable()
                        .frame(width: 16, height: 16)
                    Text(current.name)
                        .font(.system(size: 12, weight: .semibold))
                        .lineLimit(1)
                    Spacer(minLength: 8)
                    Text(previews.windows.count == 1 ? "1 ventana" : "\(previews.windows.count) ventanas")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
                .frame(height: WindowPreviews.headerHeight)
                .padding(.horizontal, 4)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: WindowPreviews.itemGap) {
                    ForEach(previews.windows) { window in
                        WindowPreviewItem(
                            window: window,
                            image: previews.thumbnails[window.id],
                            appURL: previews.current?.appURL,
                            thumbHeight: thumbHeight
                        )
                    }
                }
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .padding(WindowPreviews.padding)
    }

    private var permission: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Vistas previas de ventanas", systemImage: "macwindow.on.rectangle")
                .font(.system(size: 12, weight: .semibold))
            Text((Debug.staleOverride ?? WindowCatalog.captureLooksStale)
                 ? "macOS aún no aplica el permiso. Si acabas de activarlo, cierra y vuelve a abrir myDock. Si myDock ya aparecía activado en «Grabación de pantalla», el permiso es de una versión anterior: selecciónalo en la lista, quítalo con «−» y pulsa Permitir otra vez."
                 : "Para ver aquí las ventanas abiertas de cada app, permite a myDock la «Grabación de pantalla» en Ajustes del Sistema.")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                Spacer()
                Button("Ahora no") { previews.dismissHint() }
                    .controlSize(.small)
                Button("Permitir…") { previews.grantCapture() }
                    .controlSize(.small)
                    .buttonStyle(.borderedProminent)
            }
        }
        .padding(14)
    }
}

private struct WindowPreviewItem: View {
    let window: AppWindow
    let image: NSImage?
    let appURL: URL?
    let thumbHeight: CGFloat
    @State private var hovering = false

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(Color.primary.opacity(0.06))
                if let image {
                    Image(nsImage: image)
                        .resizable()
                        .interpolation(.high)
                        .aspectRatio(contentMode: .fit)
                        .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                        .shadow(color: .black.opacity(0.18), radius: 3, y: 1)
                        .padding(4)
                        .opacity(window.isOnScreen ? 1 : 0.75)
                } else if let appURL {
                    Image(nsImage: AppCatalog.icon(for: appURL))
                        .resizable()
                        .frame(width: 36, height: 36)
                        .opacity(0.7)
                }
            }
            .frame(width: WindowPreviews.itemWidth - 12, height: thumbHeight)
            .overlay(alignment: .topLeading) {
                if hovering, WindowCatalog.canControl {
                    Button {
                        WindowPreviews.shared.close(window)
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 17, height: 17)
                            .background(Circle().fill(.black.opacity(0.62)))
                    }
                    .buttonStyle(.plain)
                    .help("Cerrar ventana")
                    .padding(4)
                }
            }
            .overlay(alignment: .bottomTrailing) {
                if !window.isOnScreen {
                    Image(systemName: "arrow.down.right.and.arrow.up.left")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(.white)
                        .frame(width: 16, height: 16)
                        .background(Circle().fill(.black.opacity(0.5)))
                        .padding(5)
                        .help("Minimizada o en otro escritorio")
                }
            }

            Text(window.title.isEmpty ? "Sin título" : window.title)
                .font(.system(size: 11, weight: hovering ? .medium : .regular))
                .foregroundStyle(hovering ? .primary : .secondary)
                .lineLimit(1)
                .truncationMode(.middle)
                .frame(width: WindowPreviews.itemWidth - 16, height: WindowPreviews.titleHeight)
        }
        .padding(6)
        .frame(width: WindowPreviews.itemWidth)
        .background(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(Color.primary.opacity(hovering ? 0.1 : 0))
        )
        .contentShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        .onHover { hovering = $0 }
        .onTapGesture { WindowPreviews.shared.open(window) }
        .animation(.easeOut(duration: 0.12), value: hovering)
    }
}
