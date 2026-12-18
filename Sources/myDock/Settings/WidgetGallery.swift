import SwiftUI

/// Galería de widgets: se añaden con un clic o arrastrándolos al Dock.
struct WidgetGallery: View {
    @State private var query = ""
    @State private var category: WidgetCategory?
    private let columns = [GridItem(.adaptive(minimum: 230, maximum: 320), spacing: 14)]

    private func kinds(in category: WidgetCategory) -> [WidgetKind] {
        let text = query.trimmingCharacters(in: .whitespaces)
        return WidgetKind.allCases.filter { kind in
            guard kind.meta.category == category else { return false }
            guard !text.isEmpty else { return true }
            let haystack = "\(kind.title) \(kind.blurb) \(kind.meta.keywords)"
            return haystack.range(of: text, options: [.caseInsensitive, .diacriticInsensitive]) != nil
        }
    }

    var body: some View {
        let categories = WidgetCategory.allCases.filter { category == nil || category == $0 }
        let empty = categories.allSatisfy { kinds(in: $0).isEmpty }
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 10) {
                    HStack(spacing: 6) {
                        Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                        TextField("Buscar entre \(WidgetKind.allCases.count) widgets", text: $query)
                            .textFieldStyle(.plain)
                        if !query.isEmpty {
                            Button { query = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.tertiary) }
                                .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(.quaternary.opacity(0.6), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                    Picker("", selection: $category) {
                        Text("Todos").tag(WidgetCategory?.none)
                        ForEach(WidgetCategory.allCases) { Text($0.title).tag(WidgetCategory?.some($0)) }
                    }
                    .labelsHidden()
                    .fixedSize()
                }
                Label("Arrastra un widget al Dock, o pulsa Añadir. Una vez dentro, haz clic en él para configurarlo y clic derecho para cambiar su tamaño.", systemImage: "hand.draw.fill")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                if empty {
                    VStack(spacing: 6) {
                        Image(systemName: "magnifyingglass").font(.system(size: 28, weight: .light)).foregroundStyle(.tertiary)
                        Text("Ningún widget coincide con «\(query)».").foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, minHeight: 160)
                }
                ForEach(categories) { category in
                    let list = kinds(in: category)
                    if !list.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Label(category.title, systemImage: category.symbol)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.secondary)
                            LazyVGrid(columns: columns, spacing: 14) {
                                ForEach(list) { kind in
                                    WidgetCard(kind: kind)
                                }
                            }
                        }
                    }
                }
            }
            .padding(20)
        }
    }
}

private struct WidgetCard: View {
    let kind: WidgetKind
    @ObservedObject private var store = DockStore.shared
    @ObservedObject private var weather = WeatherService.shared
    @State private var hovering = false
    @State private var justAdded = false

    /// Configuración de muestra para la vista previa (el tiempo usa tu ciudad).
    private var previewConfig: WidgetConfig {
        var config = WidgetConfig(kind: kind)
        if kind == .weather {
            if let existing = store.items.compactMap(\.widget).first(where: { $0.kind == .weather && !$0.city.isEmpty }) {
                config = existing
                config.span = kind.defaultSpan
            } else if let place = weather.defaultPlace {
                config.city = place.name
                config.latitude = place.latitude
                config.longitude = place.longitude
            }
        }
        return config
    }

    private var count: Int {
        store.items.filter { $0.widget?.kind == kind }.count
    }

    var body: some View {
        let unit: CGFloat = 68
        let metrics = DockMetrics(S: unit)
        let config = previewConfig

        VStack(alignment: .leading, spacing: 0) {
            ZStack {
                LinearGradient(
                    colors: [kind.tint.opacity(0.30), kind.tint.opacity(0.10)],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                )
                WidgetTileView(config: config, size: CGSize(width: metrics.width(span: config.span), height: unit))
                    .scaleEffect(hovering ? 1.06 : 1)
                    .animation(.dockSnappy, value: hovering)
            }
            .frame(height: 112)
            .overlay(alignment: .topTrailing) {
                if count > 0 {
                    Text(count == 1 ? "En el Dock" : "\(count) en el Dock")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2.5)
                        .background(.regularMaterial, in: Capsule())
                        .padding(8)
                        .transition(.scale.combined(with: .opacity))
                }
            }

            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(kind.title).font(.system(size: 14, weight: .semibold))
                    Text(kind.blurb)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2, reservesSpace: true)
                    Text(kind.spans.count == 1 ? "1 tamaño" : "\(kind.spans.count) tamaños")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.tertiary)
                        .padding(.top, 2)
                }
                Spacer(minLength: 0)
                Button {
                    DockActions.addWidget(kind)
                    justAdded = true
                    Task {
                        try? await Task.sleep(for: .seconds(1.2))
                        justAdded = false
                    }
                } label: {
                    Label(justAdded ? "Añadido" : "Añadir", systemImage: justAdded ? "checkmark" : "plus")
                        .contentTransition(.symbolEffect(.replace))
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .fixedSize()
            }
            .padding(12)
        }
        .background(.background.secondary)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(.separator.opacity(0.6), lineWidth: 0.5)
        }
        .onHover { hovering = $0 }
        .onAppear { if kind == .weather { weather.loadDefaultPlace() } }
        .onDrag {
            NSItemProvider(object: (DockDropDelegate.widgetPrefix + kind.rawValue) as NSString)
        } preview: {
            WidgetTileView(config: config, size: CGSize(width: metrics.width(span: config.span), height: unit))
        }
    }
}
