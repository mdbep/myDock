import SwiftUI

/// El popover que aparece al pulsar un widget: vista ampliada + sus opciones.
struct WidgetDetailView: View {
    let itemID: UUID
    @ObservedObject private var store = DockStore.shared

    var body: some View {
        if let binding = store.widgetBinding(itemID) {
            let config = binding.wrappedValue
            VStack(alignment: .leading, spacing: 14) {
                header(config.kind)
                switch config.kind {
                case .clock: ClockDetail(config: binding)
                case .nowPlaying: NowPlayingDetail()
                case .crypto, .stock: QuoteDetail(config: binding)
                case .weather: WeatherDetail(config: binding)
                case .calendar: CalendarDetail()
                case .system: SystemDetail()
                case .battery: BatteryDetail()
                case .worldClock: WorldClockDetail(config: binding)
                case .events: EventsDetail()
                case .countdown: CountdownDetail(config: binding)
                case .timer: TimerDetail(config: binding, itemID: itemID)
                case .fx: FXDetail(config: binding)
                case .claude: ClaudeDetail(config: binding)
                case .network: NetworkDetail()
                case .disk: DiskDetail()
                case .volume: VolumeDetail()
                case .caffeine: CaffeineDetail()
                case .note: NoteDetail(config: binding)
                case .clipboard: ClipboardDetail()
                case .shortcut: ShortcutDetail(config: binding, itemID: itemID)
                case .photo: PhotoDetail(config: binding, itemID: itemID)
                }
                if config.kind.spans.count > 1 {
                    Divider()
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Tamaño en el Dock").font(.caption).foregroundStyle(.secondary)
                        SpanPicker(spans: config.kind.spans, selection: config.span) { span in
                            withAnimation(.dockSettle) { binding.wrappedValue.span = span }
                        }
                    }
                }
            }
            .padding(16)
            .frame(width: 310)
        }
    }

    private func header(_ kind: WidgetKind) -> some View {
        HStack(spacing: 8) {
            Image(systemName: kind.symbol)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 26, height: 26)
                .background(kind.tint.gradient, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
            Text(kind.title).font(.headline)
            Spacer()
            Button {
                PopoverPresenter.shared.close()
                withAnimation(.dockSettle) { store.remove(itemID) }
            } label: {
                Image(systemName: "trash")
            }
            .buttonStyle(.borderless)
            .help("Quitar widget")
        }
    }
}

// MARK: - Reloj

private struct ClockDetail: View {
    @Binding var config: WidgetConfig

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            TimelineView(.periodic(from: .now, by: 1)) { timeline in
                VStack(alignment: .leading, spacing: 0) {
                    Text(Dates.string(timeline.date, config.use24h ? "HH:mm:ss" : "h:mm:ss a"))
                        .font(.system(size: 40, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                    Text(Dates.string(timeline.date, "EEEE, d 'de' MMMM").firstUppercased)
                        .foregroundStyle(.secondary)
                }
            }
            Divider()
            Toggle("Formato de 24 horas", isOn: $config.use24h)
            Toggle("Mostrar segundos", isOn: $config.showSeconds)
            Toggle("Esfera analógica", isOn: $config.analog)
        }
        .toggleStyle(.switch)
        .controlSize(.small)
    }
}

// MARK: - Reproduciendo

private struct NowPlayingDetail: View {
    @ObservedObject private var player = NowPlaying.shared

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                Group {
                    if let image = player.artwork {
                        Image(nsImage: image).resizable().aspectRatio(contentMode: .fill)
                    } else {
                        ZStack {
                            LinearGradient(colors: [.pink, .purple], startPoint: .topLeading, endPoint: .bottomTrailing)
                            Image(systemName: "music.note").font(.system(size: 30, weight: .bold)).foregroundStyle(.white)
                        }
                    }
                }
                .frame(width: 84, height: 84)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                .shadow(color: .black.opacity(0.25), radius: 8, y: 4)

                VStack(alignment: .leading, spacing: 2) {
                    Text(player.track?.title ?? "Nada sonando")
                        .font(.system(size: 15, weight: .semibold))
                        .lineLimit(2)
                    Text(player.track?.artist ?? "Abre Spotify o Música")
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    if let album = player.track?.album, !album.isEmpty {
                        Text(album).font(.caption).foregroundStyle(.tertiary).lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
            }
            HStack(spacing: 26) {
                transport("backward.fill", size: 18) { player.previous() }
                transport(player.isPlaying ? "pause.fill" : "play.fill", size: 28) { player.playPause() }
                transport("forward.fill", size: 18) { player.next() }
            }
            .frame(maxWidth: .infinity)
            if let source = player.track?.source {
                Button("Abrir \(source.name)") { player.openSource() }
                    .controlSize(.small)
            }
            Text("Compatible con Spotify y Música. La primera vez que uses los controles, macOS te pedirá permiso.")
                .font(.caption)
                .foregroundStyle(.tertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .onAppear { player.start() }
    }

    private func transport(_ symbol: String, size: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: size, weight: .bold))
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 40, height: 36)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressScaleStyle())
    }
}

// MARK: - Cripto y Bolsa

/// Pie del detalle de un precio: de dónde sale, cuándo se actualizó y un botón para pedirlo ya.
struct QuoteFreshness: View {
    let config: WidgetConfig
    let quote: Quote?
    let source: String
    @ObservedObject private var market = Market.shared

    private var busy: Bool { market.refreshing.contains(Market.key(for: config)) }

    static func age(_ date: Date, now: Date) -> String {
        let seconds = Int(max(0, now.timeIntervalSince(date)))
        switch seconds {
        case ..<5: return "Actualizado ahora"
        case ..<60: return "Actualizado hace \(seconds) s"
        case ..<3600: return "Actualizado hace \(seconds / 60) min"
        default: return "Actualizado hace \(seconds / 3600) h"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(source)
                .font(.caption2)
                .foregroundStyle(.tertiary)
            HStack(spacing: 5) {
                TimelineView(.periodic(from: .now, by: 1)) { timeline in
                    Text(busy ? "Actualizando…" : (quote.map { Self.age($0.updated, now: timeline.date) } ?? "Cargando…"))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                Spacer()
                Button { market.refreshNow(config) } label: {
                    Label("Actualizar", systemImage: "arrow.clockwise")
                        .font(.caption2.weight(.medium))
                }
                .buttonStyle(.borderless)
                .disabled(busy)
                .help("Se actualiza solo cada minuto; también al hacer clic en el widget.")
            }
        }
    }
}

private struct QuoteDetail: View {
    @Binding var config: WidgetConfig
    @ObservedObject private var market = Market.shared
    @State private var query = ""
    @State private var results: [SearchResult] = []
    @State private var searching = false

    private var isCrypto: Bool { config.kind == .crypto }
    private var popular: [SearchResult] { isCrypto ? Market.popularCoins : Market.popularStocks }
    private var currentID: String { isCrypto ? config.coinID : config.stockSymbol }

    var body: some View {
        let quote = market.quote(for: config)
        let trend = (quote?.changePct ?? 0) >= 0 ? Palette.up : Palette.down

        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(quote?.name ?? (isCrypto ? config.coinSymbol : config.stockSymbol))
                    .foregroundStyle(.secondary)
                HStack(alignment: .firstTextBaseline) {
                    Text(quote.map { PriceFormat.full($0.price, currency: $0.currency) } ?? "Cargando…")
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .contentTransition(.numericText())
                    Spacer()
                    if let quote {
                        Text(PriceFormat.percent(quote.changePct))
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(trend, in: Capsule())
                    }
                }
                Sparkline(values: quote?.spark ?? [], color: trend, lineWidth: 2)
                    .frame(height: 56)
                    .padding(.top, 4)
                QuoteFreshness(
                    config: config, quote: quote,
                    source: isCrypto ? "Últimas 36 horas · CoinGecko y Yahoo Finance" : "Sesión de hoy · Yahoo Finance"
                )
            }

            Divider()

            FlowChips(items: popular, selected: currentID) { select($0) }

            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField(isCrypto ? "Buscar otra moneda…" : "Buscar empresa o símbolo…", text: $query)
                    .textFieldStyle(.plain)
                    .onSubmit { search() }
                if searching { ProgressView().controlSize(.small) }
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
            .background(.quaternary.opacity(0.6), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .onChange(of: query) { _, _ in search() }

            if !results.isEmpty {
                VStack(spacing: 0) {
                    ForEach(results) { result in
                        Button { select(result) } label: {
                            HStack {
                                Text(result.symbol).font(.system(size: 12, weight: .bold, design: .rounded)).frame(width: 62, alignment: .leading)
                                Text(result.name).lineLimit(1)
                                Spacer()
                                Text(result.detail).font(.caption).foregroundStyle(.tertiary)
                            }
                            .padding(.vertical, 5)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            if isCrypto {
                HStack {
                    Text("Divisa").foregroundStyle(.secondary)
                    Spacer()
                    Picker("", selection: $config.currency) {
                        Text("EUR").tag("eur")
                        Text("USD").tag("usd")
                        Text("GBP").tag("gbp")
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .fixedSize()
                }
            }
        }
        .widgetPolling(market.polling, key: Market.key(for: config))
    }

    private func select(_ result: SearchResult) {
        if isCrypto {
            config.coinID = result.id
            config.coinSymbol = result.symbol
        } else {
            config.stockSymbol = result.id
        }
        query = ""
        results = []
    }

    private func search() {
        let text = query.trimmingCharacters(in: .whitespaces)
        guard text.count >= 2 else { results = []; return }
        searching = true
        Task {
            try? await Task.sleep(for: .milliseconds(350))
            guard text == query.trimmingCharacters(in: .whitespaces) else { return }
            let found = isCrypto ? await market.searchCoins(text) : await market.searchStocks(text)
            guard text == query.trimmingCharacters(in: .whitespaces) else { return }
            results = found
            searching = false
        }
    }
}

private struct FlowChips: View {
    let items: [SearchResult]
    let selected: String
    let action: (SearchResult) -> Void

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 3), spacing: 6) {
            ForEach(items) { item in
                let isSelected = item.id == selected
                Button { action(item) } label: {
                    Text(item.symbol)
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .lineLimit(1)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5)
                        .foregroundStyle(isSelected ? .white : .primary)
                        .background(
                            isSelected ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(.quaternary.opacity(0.7)),
                            in: RoundedRectangle(cornerRadius: 7, style: .continuous)
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }
}

// MARK: - Tiempo

private struct WeatherDetail: View {
    @Binding var config: WidgetConfig
    @ObservedObject private var service = WeatherService.shared
    @State private var query = ""
    @State private var results: [Place] = []

    var body: some View {
        let info = service.info(for: config)
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: info?.symbol ?? "cloud.sun.fill")
                    .symbolRenderingMode(.multicolor)
                    .font(.system(size: 40))
                VStack(alignment: .leading, spacing: 0) {
                    Text(info.map { degrees($0.temperature) } ?? "–°")
                        .font(.system(size: 34, weight: .semibold, design: .rounded))
                    Text(config.city.isEmpty ? "Sin ciudad" : config.city).foregroundStyle(.secondary)
                }
                Spacer()
                if let info {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(info.summary).font(.callout)
                        Text("Máx. \(degrees(info.high)) · Mín. \(degrees(info.low))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            if let days = info?.days, days.count > 1 {
                HStack(spacing: 0) {
                    ForEach(Array(days.prefix(5).enumerated()), id: \.offset) { index, day in
                        VStack(spacing: 3) {
                            Text(index == 0 ? "Hoy" : Dates.string(day.date, "EEE").replacingOccurrences(of: ".", with: "").capitalized)
                                .font(.caption2.weight(.semibold)).foregroundStyle(.secondary)
                            Image(systemName: day.symbol).symbolRenderingMode(.multicolor).font(.system(size: 17)).frame(height: 22)
                            Text(degrees(day.high)).font(.system(size: 12, weight: .semibold, design: .rounded))
                            Text(degrees(day.low)).font(.system(size: 11, design: .rounded)).foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(.vertical, 8)
                .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            HStack {
                Text("Unidades").foregroundStyle(.secondary)
                Spacer()
                Picker("", selection: $config.fahrenheit) {
                    Text("°C").tag(false)
                    Text("°F").tag(true)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
            }
            Divider()
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField("Cambiar de ciudad…", text: $query)
                    .textFieldStyle(.plain)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
            .background(.quaternary.opacity(0.6), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .onChange(of: query) { _, _ in search() }

            ForEach(results) { place in
                Button {
                    config.city = place.name
                    config.latitude = place.latitude
                    config.longitude = place.longitude
                    query = ""
                    results = []
                } label: {
                    HStack {
                        Text(place.name).fontWeight(.medium)
                        Text(place.region).foregroundStyle(.secondary).lineLimit(1)
                        Spacer()
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            Text("Datos de Open-Meteo.").font(.caption2).foregroundStyle(.tertiary)
        }
        .widgetPolling(service.polling, key: WeatherService.Location(config))
    }

    private func degrees(_ value: Double) -> String {
        "\(Int((config.fahrenheit ? value * 9 / 5 + 32 : value).rounded()))°"
    }

    private func search() {
        let text = query.trimmingCharacters(in: .whitespaces)
        guard text.count >= 2 else { results = []; return }
        Task {
            try? await Task.sleep(for: .milliseconds(350))
            guard text == query.trimmingCharacters(in: .whitespaces) else { return }
            results = await service.search(text)
        }
    }
}

// MARK: - Calendario

private struct CalendarDetail: View {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.firstWeekday = 2
        calendar.locale = Locale(identifier: "es_ES")
        return calendar
    }

    var body: some View {
        let today = Date()
        let month = calendar.dateInterval(of: .month, for: today)!
        let dayCount = calendar.range(of: .day, in: .month, for: today)!.count
        let offset = (calendar.component(.weekday, from: month.start) + 5) % 7
        let todayNumber = calendar.component(.day, from: today)

        VStack(alignment: .leading, spacing: 10) {
            Text(Dates.string(today, "MMMM yyyy").capitalized)
                .font(.system(size: 17, weight: .semibold))
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 4) {
                ForEach(["L", "M", "X", "J", "V", "S", "D"], id: \.self) { letter in
                    Text(letter).font(.caption2.weight(.bold)).foregroundStyle(.tertiary)
                }
                ForEach(0..<offset, id: \.self) { _ in Color.clear.frame(height: 26) }
                ForEach(1...dayCount, id: \.self) { day in
                    Text("\(day)")
                        .font(.system(size: 13, weight: day == todayNumber ? .bold : .regular, design: .rounded))
                        .foregroundStyle(day == todayNumber ? .white : .primary)
                        .frame(width: 26, height: 26)
                        .background(day == todayNumber ? Color.red : .clear, in: Circle())
                }
            }
            Button("Abrir Calendario") {
                NSWorkspace.shared.openApplication(
                    at: URL(fileURLWithPath: "/System/Applications/Calendar.app"), configuration: .init()
                )
            }
            .controlSize(.small)
        }
    }
}

// MARK: - Sistema y Batería

private struct SystemDetail: View {
    @ObservedObject private var stats = SystemStats.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            meter("Procesador", value: stats.cpu, detail: "\(Int((stats.cpu * 100).rounded())) %", color: .cyan)
            meter(
                "Memoria", value: stats.memory,
                detail: String(format: "%.1f de %.0f GB", stats.memoryUsedGB, stats.memoryTotalGB).replacingOccurrences(of: ".", with: ","), color: .purple
            )
            VStack(alignment: .leading, spacing: 3) {
                Text("Procesador · último minuto").font(.caption).foregroundStyle(.secondary)
                Sparkline(values: [0] + stats.cpuHistory + (stats.cpuHistory.isEmpty ? [0] : []), color: .cyan, lineWidth: 1.8)
                    .frame(height: 40)
            }
            Button("Abrir Monitor de Actividad") {
                NSWorkspace.shared.openApplication(
                    at: URL(fileURLWithPath: "/System/Applications/Utilities/Activity Monitor.app"), configuration: .init()
                )
            }
            .controlSize(.small)
        }
        .widgetPolling(stats.polling, key: .system)
    }

    private func meter(_ title: String, value: Double, detail: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text(title).fontWeight(.medium)
                Spacer()
                Text(detail).foregroundStyle(.secondary).monospacedDigit()
            }
            ProgressView(value: value).tint(color)
        }
    }
}

private struct BatteryDetail: View {
    @ObservedObject private var stats = SystemStats.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let level = stats.battery {
                HStack(alignment: .firstTextBaseline) {
                    Text("\(Int((level * 100).rounded())) %")
                        .font(.system(size: 34, weight: .semibold, design: .rounded))
                    Spacer()
                    Label(
                        stats.isCharging ? "Cargando" : (stats.isPluggedIn ? "Conectado" : "En batería"),
                        systemImage: stats.isCharging ? "bolt.fill" : (stats.isPluggedIn ? "powerplug.fill" : "battery.100percent")
                    )
                    .foregroundStyle(.secondary)
                }
                ProgressView(value: level).tint(level > 0.2 || stats.isCharging ? .green : .red)
                if let minutes = stats.batteryMinutes {
                    DetailRow(title: "Tiempo restante", value: ClaudeUsage.duration(TimeInterval(minutes * 60)), symbol: "clock")
                }
                Button("Ajustes de batería") { SystemPanes.open("x-apple.systempreferences:com.apple.Battery-Settings.extension") }
                    .controlSize(.small)
            } else {
                Label("Este Mac no tiene batería: está conectado a la corriente.", systemImage: "powerplug.fill")
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .widgetPolling(stats.polling, key: .battery)
    }
}


/// Selector de tamaño que siempre cabe en el ancho del panel: el control segmentado del sistema
/// no encoge, y con cuatro tamaños desbordaba y se comía los márgenes.
struct SpanPicker: View {
    let spans: [Int]
    let selection: Int
    let select: (Int) -> Void

    var body: some View {
        HStack(spacing: 2) {
            ForEach(spans, id: \.self) { span in
                let active = span == selection
                Button { select(span) } label: {
                    Text(SpanName.title(span))
                        .font(.system(size: 11, weight: active ? .semibold : .regular))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .foregroundStyle(active ? Color.white : Color.primary)
                        .padding(.horizontal, 3)
                        .frame(maxWidth: .infinity, minHeight: 24)
                        .background(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(active ? Color.accentColor : Color.clear)
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(SpanName.title(span))
            }
        }
        .padding(2)
        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.primary.opacity(0.08)))
    }
}
