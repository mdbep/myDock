import SwiftUI

// MARK: - Reproduciendo

struct NowPlayingWidget: View {
    let ctx: WidgetContext
    @ObservedObject private var player = NowPlaying.shared

    private var colors: [Color] {
        guard let accent = player.accent else { return [Color(red: 0.26, green: 0.16, blue: 0.30), Color(red: 0.08, green: 0.06, blue: 0.12)] }
        return [accent.mix(with: .black, by: 0.25), accent.mix(with: .black, by: 0.68)]
    }

    var body: some View {
        ZStack {
            ctx.surface(colors)
            if ctx.span == 1 {
                compact
            } else if ctx.span == 2 {
                HStack(spacing: ctx.u * 0.1) {
                    artwork
                        .frame(width: ctx.u * 0.74, height: ctx.u * 0.74)
                        .clipShape(RoundedRectangle(cornerRadius: ctx.u * 0.17, style: .continuous))
                        .shadow(color: .black.opacity(0.3), radius: ctx.u * 0.06, y: ctx.u * 0.03)
                    Spacer(minLength: 0)
                    controls
                }
                .padding(.leading, ctx.u * 0.13)
                .padding(.trailing, ctx.u * 0.13)
            } else {
                HStack(spacing: ctx.u * 0.14) {
                    artwork
                        .frame(width: ctx.u * 0.74, height: ctx.u * 0.74)
                        .clipShape(RoundedRectangle(cornerRadius: ctx.u * 0.17, style: .continuous))
                        .shadow(color: .black.opacity(0.3), radius: ctx.u * 0.06, y: ctx.u * 0.03)
                    VStack(alignment: .leading, spacing: ctx.u * 0.015) {
                        Text(player.track?.title ?? "Sin música")
                            .font(ctx.font(0.225, .semibold, .default))
                            .foregroundStyle(ctx.fg())
                        Text(player.track?.artist ?? "Dale al play")
                            .font(ctx.font(0.19, .regular, .default))
                            .foregroundStyle(ctx.fg2())
                    }
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    controls
                }
                .padding(.leading, ctx.u * 0.13)
                .padding(.trailing, ctx.u * 0.15)
            }
        }
        .onAppear { player.start() }
    }

    private var compact: some View {
        ZStack(alignment: .bottomTrailing) {
            artwork
            if player.track != nil {
                Equalizer(color: .white, playing: player.isPlaying)
                    .frame(width: ctx.u * 0.22, height: ctx.u * 0.2)
                    .padding(ctx.u * 0.07)
                    .background(.black.opacity(0.45), in: RoundedRectangle(cornerRadius: ctx.u * 0.1, style: .continuous))
                    .padding(ctx.u * 0.09)
            }
        }
    }

    @ViewBuilder
    private var artwork: some View {
        if let image = player.artwork {
            Image(nsImage: image)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .transition(.opacity)
        } else {
            ZStack {
                LinearGradient(
                    colors: [Color(red: 1.0, green: 0.36, blue: 0.48), Color(red: 0.74, green: 0.20, blue: 0.86)],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                )
                Image(systemName: "music.note")
                    .font(.system(size: ctx.u * (ctx.span == 1 ? 0.42 : 0.32), weight: .bold))
                    .foregroundStyle(.white)
            }
        }
    }

    private var controls: some View {
        HStack(spacing: ctx.u * 0.06) {
            if ctx.span >= 4 {
                control("backward.fill", size: 0.2) { player.previous() }
            }
            Button {
                player.playPause()
            } label: {
                Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: ctx.u * 0.24, weight: .bold))
                    .foregroundStyle(ctx.fg())
                    .contentTransition(.symbolEffect(.replace))
                    .frame(width: ctx.u * 0.52, height: ctx.u * 0.52)
                    .background(ctx.fg().opacity(0.16), in: Circle())
                    .contentShape(Circle())
            }
            .buttonStyle(PressScaleStyle())
            control("forward.fill", size: 0.2) { player.next() }
        }
    }

    private func control(_ symbol: String, size: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: ctx.u * size, weight: .bold))
                .foregroundStyle(ctx.fg().opacity(0.85))
                .frame(width: ctx.u * 0.38, height: ctx.u * 0.52)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressScaleStyle())
    }
}

struct PressScaleStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.86 : 1)
            .opacity(configuration.isPressed ? 0.7 : 1)
            .animation(.dockSnappy, value: configuration.isPressed)
    }
}

// MARK: - Cripto y Bolsa

struct QuoteWidget: View {
    let config: WidgetConfig
    let ctx: WidgetContext
    @ObservedObject private var market = Market.shared

    private var symbol: String {
        switch config.kind {
        case .crypto: config.coinSymbol
        case .fx: "\(config.fxBase)/\(config.fxQuote)"
        default: Market.popularStocks.first { $0.id == config.stockSymbol }?.symbol ?? config.stockSymbol
        }
    }
    private var accent: Color {
        switch config.kind {
        case .crypto: Palette.bitcoin
        case .fx: Color(red: 0.25, green: 0.85, blue: 0.80)
        default: Color(red: 0.35, green: 0.68, blue: 1.0)
        }
    }

    private func price(_ quote: Quote?, compact: Bool = false) -> String {
        guard let quote else { return "···" }
        if config.kind == .fx { return PriceFormat.rate(quote.price) }
        return compact ? PriceFormat.compact(quote.price) : PriceFormat.full(quote.price, currency: quote.currency)
    }

    var body: some View {
        let quote = market.quote(for: config)
        let trend = (quote?.changePct ?? 0) >= 0 ? Palette.up : Palette.down
        ZStack {
            ctx.surface(WidgetContext.dark)
            Group {
                switch ctx.span {
                case 1: compact(quote, trend)
                case 2: medium(quote, trend)
                default: wide(quote, trend)
                }
            }
            // Mientras llega el precio pedido con un clic, el contenido se atenúa un instante.
            .opacity(market.refreshing.contains(Market.key(for: config)) ? 0.45 : 1)
            .animation(.easeInOut(duration: 0.2), value: market.refreshing)
            .animation(.snappy(duration: 0.35), value: quote?.price)
        }
        .widgetPolling(market.polling, key: Market.key(for: config))
    }

    private func symbolText(_ size: CGFloat) -> some View {
        Text(symbol)
            .font(ctx.font(size, .heavy))
            .foregroundStyle(ctx.vivid ? accent : ctx.fg())
            .lineLimit(1)
            .minimumScaleFactor(0.6)
    }

    private func change(_ quote: Quote?, _ trend: Color, size: CGFloat) -> some View {
        Text(quote.map { PriceFormat.percent($0.changePct) } ?? "—")
            .font(ctx.font(size, .bold))
            .foregroundStyle(quote == nil ? ctx.fg2() : trend)
            .monospacedDigit()
            .lineLimit(1)
            .fixedSize()
    }

    private func compact(_ quote: Quote?, _ trend: Color) -> some View {
        VStack(spacing: ctx.u * 0.005) {
            symbolText(config.kind == .fx ? 0.15 : 0.19)
            Text(price(quote, compact: true))
                .font(ctx.font(0.27, .bold))
                .foregroundStyle(ctx.fg())
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .contentTransition(.numericText())
            change(quote, trend, size: 0.165)
        }
        .padding(.horizontal, ctx.u * 0.08)
    }

    private func medium(_ quote: Quote?, _ trend: Color) -> some View {
        ZStack(alignment: .bottom) {
            Sparkline(values: quote?.spark ?? [], color: trend, lineWidth: max(1, ctx.u * 0.028))
                .frame(height: ctx.u * 0.34)
                .opacity(0.9)
            VStack(alignment: .leading, spacing: -ctx.u * 0.01) {
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    symbolText(0.185)
                    Spacer(minLength: 2)
                    change(quote, trend, size: 0.165)
                }
                Text(price(quote))
                    .font(ctx.font(0.31, .bold))
                    .foregroundStyle(ctx.fg())
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                    .contentTransition(.numericText())
                Spacer(minLength: 0)
            }
            .padding(.horizontal, ctx.u * 0.15)
            .padding(.top, ctx.u * 0.11)
        }
    }

    private func wide(_ quote: Quote?, _ trend: Color) -> some View {
        HStack(spacing: ctx.u * 0.12) {
            VStack(alignment: .leading, spacing: -ctx.u * 0.01) {
                HStack(alignment: .firstTextBaseline, spacing: ctx.u * 0.08) {
                    symbolText(0.2)
                    change(quote, trend, size: 0.17)
                }
                Text(price(quote))
                    .font(ctx.font(0.36, .bold))
                    .foregroundStyle(ctx.fg())
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                    .contentTransition(.numericText())
            }
            .fixedSize(horizontal: true, vertical: false)
            Sparkline(values: quote?.spark ?? [], color: trend, lineWidth: max(1.1, ctx.u * 0.032))
                .padding(.vertical, ctx.u * 0.2)
            if ctx.span >= 4, let quote, let low = quote.low, let high = quote.high {
                VStack(alignment: .leading, spacing: ctx.u * 0.05) {
                    extreme("Máx", high, quote)
                    extreme("Mín", low, quote)
                }
                .fixedSize()
            }
        }
        .padding(.horizontal, ctx.u * 0.16)
    }

    private func extreme(_ label: String, _ value: Double, _ quote: Quote) -> some View {
        VStack(alignment: .leading, spacing: -ctx.u * 0.01) {
            ctx.caption(label, size: 0.12)
            Text(config.kind == .fx ? PriceFormat.rate(value) : PriceFormat.compact(value))
                .font(ctx.font(0.17, .bold))
                .foregroundStyle(ctx.fg())
                .monospacedDigit()
                .lineLimit(1)
        }
    }
}

// MARK: - Tiempo

struct WeatherWidget: View {
    let config: WidgetConfig
    let ctx: WidgetContext
    var itemID: UUID?
    @ObservedObject private var service = WeatherService.shared

    var body: some View {
        let info = service.info(for: config)
        let night = info?.isDay == false
        ZStack {
            ctx.surface(night
                ? [Color(red: 0.17, green: 0.22, blue: 0.42), Color(red: 0.05, green: 0.07, blue: 0.18)]
                : [Color(red: 0.33, green: 0.66, blue: 0.98), Color(red: 0.16, green: 0.42, blue: 0.86)])
            if ctx.span == 1 {
                VStack(spacing: -ctx.u * 0.02) {
                    icon(info, size: 0.36)
                    Text(temperature(info?.temperature))
                        .font(ctx.font(0.3, .semibold))
                        .foregroundStyle(ctx.fg())
                }
            } else if ctx.span >= 3 {
                HStack(spacing: ctx.u * 0.12) {
                    icon(info, size: 0.46)
                    Text(temperature(info?.temperature))
                        .font(ctx.font(0.44, .semibold))
                        .foregroundStyle(ctx.fg())
                        .fixedSize()
                    VStack(alignment: .leading, spacing: 0) {
                        Text(config.city.isEmpty ? "Buscando…" : config.city)
                            .font(ctx.font(0.19, .bold, .default))
                            .foregroundStyle(ctx.fg())
                        Text(info?.summary ?? "—")
                            .font(ctx.font(0.155, .semibold, .default))
                            .foregroundStyle(ctx.fg().opacity(0.78))
                        Text("↑ \(temperature(info?.high))  ↓ \(temperature(info?.low))")
                            .font(ctx.font(0.15, .bold))
                            .foregroundStyle(ctx.fg().opacity(0.7))
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    Spacer(minLength: 0)
                    if ctx.span >= 4, let days = info?.days.dropFirst().prefix(3), !days.isEmpty {
                        HStack(spacing: ctx.u * 0.12) {
                            ForEach(Array(days), id: \.date) { day in
                                VStack(spacing: ctx.u * 0.02) {
                                    Text(Dates.string(day.date, "EEE").replacingOccurrences(of: ".", with: "").uppercased())
                                        .font(ctx.font(0.125, .heavy))
                                        .foregroundStyle(ctx.fg().opacity(0.7))
                                    Image(systemName: day.symbol)
                                        .symbolRenderingMode(.multicolor)
                                        .font(.system(size: ctx.u * 0.2))
                                        .frame(height: ctx.u * 0.24)
                                    Text(temperature(day.high))
                                        .font(ctx.font(0.15, .bold))
                                        .foregroundStyle(ctx.fg())
                                }
                            }
                        }
                        .fixedSize()
                    }
                }
                .padding(.horizontal, ctx.u * 0.16)
            } else {
                HStack(spacing: ctx.u * 0.1) {
                    icon(info, size: 0.46)
                    VStack(alignment: .leading, spacing: -ctx.u * 0.02) {
                        HStack(alignment: .center, spacing: 0) {
                            Text(temperature(info?.temperature))
                                .font(ctx.font(0.4, .semibold))
                                .foregroundStyle(ctx.fg())
                            Spacer(minLength: ctx.u * 0.04)
                            VStack(alignment: .trailing, spacing: 0) {
                                Label(temperature(info?.high), systemImage: "arrow.up")
                                Label(temperature(info?.low), systemImage: "arrow.down")
                            }
                            .labelStyle(TightLabelStyle(spacing: ctx.u * 0.02))
                            .font(ctx.font(0.15, .bold))
                            .foregroundStyle(ctx.fg().opacity(0.78))
                        }
                        Text(config.city.isEmpty ? "Buscando…" : config.city)
                            .font(ctx.font(0.17, .semibold, .default))
                            .foregroundStyle(ctx.fg().opacity(0.82))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                }
                .padding(.horizontal, ctx.u * 0.15)
            }
        }
        .widgetPolling(service.polling, key: WeatherService.Location(config))
        .onAppear {
            if config.city.isEmpty, let itemID { service.resolveDefaultCity(for: itemID) }
        }
    }

    private func icon(_ info: WeatherInfo?, size: CGFloat) -> some View {
        Image(systemName: info?.symbol ?? "cloud.sun.fill")
            .symbolRenderingMode(.multicolor)
            .font(.system(size: ctx.u * size))
            .shadow(color: .black.opacity(0.15), radius: 2, y: 1)
            .frame(height: ctx.u * size * 1.1)
    }

    private func temperature(_ value: Double?) -> String {
        value.map { "\(Int((config.fahrenheit ? $0 * 9 / 5 + 32 : $0).rounded()))°" } ?? "–°"
    }
}

struct TightLabelStyle: LabelStyle {
    var spacing: CGFloat
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: spacing) {
            configuration.icon.imageScale(.small)
            configuration.title
        }
    }
}

// MARK: - Sistema

struct SystemWidget: View {
    let ctx: WidgetContext
    @ObservedObject private var stats = SystemStats.shared

    private let cpuColor = Color(red: 0.30, green: 0.82, blue: 1.0)
    private let memoryColor = Color(red: 0.78, green: 0.50, blue: 1.0)

    var body: some View {
        ZStack {
            ctx.surface(WidgetContext.dark)
            if ctx.span == 1 {
                ZStack {
                    Ring(value: stats.cpu, color: cpuColor, track: ctx.fg().opacity(0.14), lineWidth: ctx.u * 0.09)
                    VStack(spacing: -ctx.u * 0.02) {
                        Text("\(Int((stats.cpu * 100).rounded()))")
                            .font(ctx.font(0.27, .bold))
                            .foregroundStyle(ctx.fg())
                            .monospacedDigit()
                        Text("CPU")
                            .font(ctx.font(0.13, .heavy))
                            .foregroundStyle(ctx.fg2())
                    }
                }
                .padding(ctx.u * 0.1)
            } else if ctx.span >= 3 {
                HStack(spacing: ctx.u * 0.16) {
                    VStack(spacing: ctx.u * 0.13) {
                        bar("CPU", stats.cpu, cpuColor)
                        bar("RAM", stats.memory, memoryColor)
                    }
                    .frame(width: ctx.u * 1.55)
                    VStack(alignment: .leading, spacing: ctx.u * 0.03) {
                        ctx.caption("CPU · último minuto", size: 0.125)
                        Sparkline(values: [0] + stats.cpuHistory + (stats.cpuHistory.isEmpty ? [0] : []), color: cpuColor, lineWidth: max(1, ctx.u * 0.026))
                    }
                    .padding(.vertical, ctx.u * 0.13)
                }
                .padding(.horizontal, ctx.u * 0.17)
            } else {
                VStack(spacing: ctx.u * 0.13) {
                    bar("CPU", stats.cpu, cpuColor)
                    bar("RAM", stats.memory, memoryColor)
                }
                .padding(.horizontal, ctx.u * 0.17)
            }
        }
        .widgetPolling(stats.polling, key: .system)
    }

    private func bar(_ label: String, _ value: Double, _ color: Color) -> some View {
        VStack(spacing: ctx.u * 0.045) {
            HStack {
                Text(label)
                    .font(ctx.font(0.165, .heavy))
                    .foregroundStyle(ctx.fg2())
                Spacer()
                Text("\(Int((value * 100).rounded())) %")
                    .font(ctx.font(0.175, .bold))
                    .foregroundStyle(ctx.fg())
                    .monospacedDigit()
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(ctx.fg().opacity(0.14))
                    Capsule()
                        .fill(LinearGradient(colors: [color.opacity(0.75), color], startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(geo.size.height, geo.size.width * value))
                }
            }
            .frame(height: ctx.u * 0.085)
        }
    }
}

// MARK: - Batería

struct BatteryWidget: View {
    let ctx: WidgetContext
    @ObservedObject private var stats = SystemStats.shared

    private var color: Color {
        guard let level = stats.battery else { return Palette.up }
        if stats.isCharging { return Palette.up }
        return level > 0.5 ? Palette.up : (level > 0.2 ? Color(red: 1.0, green: 0.80, blue: 0.0) : Palette.down)
    }

    private var status: String {
        guard stats.battery != nil else { return "Corriente" }
        if stats.isCharging { return "Cargando" }
        return stats.isPluggedIn ? "Conectado" : "En batería"
    }

    private var detail: String {
        guard stats.battery != nil else { return "Este Mac no tiene batería" }
        if let minutes = stats.batteryMinutes { return "Quedan " + ClaudeUsage.duration(TimeInterval(minutes * 60)) }
        return stats.isPluggedIn ? "Enchufado a la corriente" : "Calculando tiempo restante…"
    }

    var body: some View {
        ZStack {
            ctx.surface(WidgetContext.dark)
            if ctx.span == 1 {
                ring.padding(ctx.u * 0.1)
            } else {
                HStack(spacing: ctx.u * 0.14) {
                    ring.frame(width: ctx.u * 0.78, height: ctx.u * 0.78)
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Batería")
                            .font(ctx.font(0.17, .heavy))
                            .foregroundStyle(ctx.fg2())
                        Text(status)
                            .font(ctx.font(0.215, .bold))
                            .foregroundStyle(ctx.fg())
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                        if ctx.span >= 3 {
                            Text(detail)
                                .font(ctx.font(0.15, .semibold, .default))
                                .foregroundStyle(ctx.fg2())
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, ctx.u * 0.12)
            }
        }
        .widgetPolling(stats.polling, key: .battery)
    }

    private var ring: some View {
        ZStack {
            Ring(value: stats.battery ?? 1, color: color, track: ctx.fg().opacity(0.14), lineWidth: ctx.u * 0.09)
            if let level = stats.battery {
                VStack(spacing: -ctx.u * 0.03) {
                    if stats.isCharging {
                        Image(systemName: "bolt.fill")
                            .font(.system(size: ctx.u * 0.13, weight: .bold))
                            .foregroundStyle(color)
                    }
                    Text("\(Int((level * 100).rounded()))")
                        .font(ctx.font(0.27, .bold))
                        .foregroundStyle(ctx.fg())
                        .monospacedDigit()
                }
            } else {
                Image(systemName: "powerplug.fill")
                    .font(.system(size: ctx.u * 0.26, weight: .bold))
                    .foregroundStyle(ctx.fg())
            }
        }
    }
}
