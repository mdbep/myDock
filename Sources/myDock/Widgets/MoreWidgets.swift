import SwiftUI
import ImageIO

// MARK: - Piezas comunes

extension String {
    /// Solo la primera letra en mayúscula ("viernes 1 de enero" → "Viernes 1 de enero").
    var firstUppercased: String { prefix(1).uppercased() + dropFirst() }
}

extension WidgetContext {
    /// Rótulo pequeño en mayúsculas ("CPU", "HOY"…).
    func caption(_ text: String, size: CGFloat = 0.15, color: Color? = nil) -> some View {
        Text(text.uppercased())
            .font(font(size, .heavy))
            .tracking(u * 0.008)
            .foregroundStyle(color ?? fg2())
            .lineLimit(1)
            .minimumScaleFactor(0.7)
    }

    func value(_ text: String, size: CGFloat = 0.3, weight: Font.Weight = .bold) -> some View {
        Text(text)
            .font(font(size, weight))
            .foregroundStyle(fg())
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.55)
    }
}

/// Barra fina de progreso.
struct MiniBar: View {
    let value: Double
    let color: Color
    let track: Color

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(track)
                Capsule()
                    .fill(LinearGradient(colors: [color.opacity(0.75), color], startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(geo.size.height, geo.size.width * min(max(value, 0), 1)))
            }
        }
    }
}

// MARK: - Reloj mundial

enum WorldCities {
    static let all: [(id: String, name: String)] = [
        ("Europe/Madrid", "Madrid"), ("Atlantic/Canary", "Canarias"), ("Europe/London", "Londres"), ("Europe/Lisbon", "Lisboa"),
        ("Europe/Paris", "París"), ("Europe/Berlin", "Berlín"), ("Europe/Rome", "Roma"), ("Europe/Amsterdam", "Ámsterdam"),
        ("Europe/Athens", "Atenas"), ("Europe/Istanbul", "Estambul"), ("Europe/Moscow", "Moscú"),
        ("America/New_York", "Nueva York"), ("America/Chicago", "Chicago"), ("America/Denver", "Denver"),
        ("America/Los_Angeles", "Los Ángeles"), ("America/Toronto", "Toronto"), ("America/Mexico_City", "Ciudad de México"),
        ("America/Bogota", "Bogotá"), ("America/Lima", "Lima"), ("America/Santiago", "Santiago"),
        ("America/Argentina/Buenos_Aires", "Buenos Aires"), ("America/Sao_Paulo", "São Paulo"), ("America/Caracas", "Caracas"),
        ("Africa/Casablanca", "Casablanca"), ("Africa/Cairo", "El Cairo"), ("Africa/Johannesburg", "Johannesburgo"),
        ("Asia/Dubai", "Dubái"), ("Asia/Kolkata", "Bombay"), ("Asia/Bangkok", "Bangkok"), ("Asia/Singapore", "Singapur"),
        ("Asia/Hong_Kong", "Hong Kong"), ("Asia/Shanghai", "Shanghái"), ("Asia/Seoul", "Seúl"), ("Asia/Tokyo", "Tokio"),
        ("Australia/Sydney", "Sídney"), ("Pacific/Auckland", "Auckland"), ("Pacific/Honolulu", "Honolulu"), ("UTC", "UTC"),
    ]

    static func name(_ id: String) -> String {
        if let known = all.first(where: { $0.id == id }) { return known.name }
        return (id.split(separator: "/").last.map(String.init) ?? id).replacingOccurrences(of: "_", with: " ")
    }

    private static let codes: [String: String] = [
        "Europe/Madrid": "MAD", "Atlantic/Canary": "CAN", "Europe/London": "LON", "Europe/Lisbon": "LIS", "Europe/Paris": "PAR",
        "Europe/Berlin": "BER", "Europe/Rome": "ROM", "Europe/Amsterdam": "AMS", "Europe/Athens": "ATH", "Europe/Istanbul": "IST",
        "Europe/Moscow": "MOS", "America/New_York": "NYC", "America/Chicago": "CHI", "America/Denver": "DEN",
        "America/Los_Angeles": "LAX", "America/Toronto": "TOR", "America/Mexico_City": "MEX", "America/Bogota": "BOG",
        "America/Lima": "LIM", "America/Santiago": "SCL", "America/Argentina/Buenos_Aires": "BUE", "America/Sao_Paulo": "SAO",
        "America/Caracas": "CCS", "Africa/Casablanca": "CAS", "Africa/Cairo": "CAI", "Africa/Johannesburg": "JNB",
        "Asia/Dubai": "DXB", "Asia/Kolkata": "BOM", "Asia/Bangkok": "BKK", "Asia/Singapore": "SIN", "Asia/Hong_Kong": "HKG",
        "Asia/Shanghai": "SHA", "Asia/Seoul": "SEL", "Asia/Tokyo": "TYO", "Australia/Sydney": "SYD", "Pacific/Auckland": "AKL",
        "Pacific/Honolulu": "HNL", "UTC": "UTC",
    ]

    /// Código de tres letras para los tamaños pequeños.
    static func code(_ id: String) -> String {
        codes[id] ?? String(name(id).prefix(3)).uppercased()
    }

    @MainActor static func time(_ date: Date, zone id: String, use24h: Bool) -> String {
        Dates.string(date, use24h ? "HH:mm" : "h:mm", zone: TimeZone(identifier: id) ?? .current)
    }

    static func hour(_ date: Date, zone id: String) -> Int {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: id) ?? .current
        return calendar.component(.hour, from: date)
    }

    /// "+6 h", "−3 h", "misma hora".
    static func offset(_ id: String, at date: Date = Date()) -> String {
        let seconds = (TimeZone(identifier: id)?.secondsFromGMT(for: date) ?? 0) - TimeZone.current.secondsFromGMT(for: date)
        if seconds == 0 { return "misma hora" }
        let hours = Double(seconds) / 3600
        let text = hours == hours.rounded() ? String(format: "%.0f", abs(hours)) : String(format: "%.1f", abs(hours)).replacingOccurrences(of: ".", with: ",")
        return (hours > 0 ? "+" : "−") + text + " h"
    }
}

struct WorldClockWidget: View {
    let config: WidgetConfig
    let ctx: WidgetContext

    var body: some View {
        TimelineView(.everyMinute) { timeline in
            let zones = Array(config.zones.prefix(max(ctx.span, 1)))
            ZStack {
                ctx.surface([Color(red: 0.10, green: 0.16, blue: 0.32), Color(red: 0.04, green: 0.06, blue: 0.16)])
                if zones.isEmpty {
                    ctx.caption("Añade una ciudad", size: 0.17)
                } else {
                    HStack(spacing: 0) {
                        ForEach(Array(zones.enumerated()), id: \.offset) { index, zone in
                            if index > 0 {
                                Capsule().fill(ctx.fg().opacity(0.14)).frame(width: 1, height: ctx.u * 0.5)
                            }
                            city(zone, date: timeline.date)
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .padding(.horizontal, ctx.u * 0.06)
                }
            }
        }
    }

    private func city(_ zone: String, date: Date) -> some View {
        let hour = WorldCities.hour(date, zone: zone)
        let day = hour >= 7 && hour < 20
        return VStack(spacing: -ctx.u * 0.01) {
            HStack(spacing: ctx.u * 0.04) {
                Image(systemName: day ? "sun.max.fill" : "moon.fill")
                    .font(.system(size: ctx.u * 0.13, weight: .bold))
                    .foregroundStyle(day ? Color.yellow : Color(red: 0.72, green: 0.78, blue: 1.0))
                ctx.caption(ctx.span <= 2 ? WorldCities.code(zone) : WorldCities.name(zone), size: 0.145, color: ctx.fg().opacity(0.72))
            }
            ctx.value(WorldCities.time(date, zone: zone, use24h: config.use24h), size: ctx.span == 1 ? 0.33 : 0.36, weight: .semibold)
        }
        .padding(.horizontal, ctx.u * 0.05)
    }
}

// MARK: - Agenda

struct EventsWidget: View {
    let ctx: WidgetContext
    @ObservedObject private var agenda = Agenda.shared

    var body: some View {
        TimelineView(.everyMinute) { timeline in
            ZStack {
                ctx.surface(WidgetContext.light)
                switch agenda.access {
                case .granted:
                    if agenda.events.isEmpty {
                        message("checkmark.circle.fill", "Sin eventos próximos", .green)
                    } else if ctx.span == 2 {
                        single(agenda.events[0], now: timeline.date)
                    } else {
                        VStack(alignment: .leading, spacing: ctx.u * 0.07) {
                            ForEach(agenda.events.prefix(2)) { row($0, now: timeline.date) }
                        }
                        .padding(.horizontal, ctx.u * 0.16)
                    }
                case .unknown:
                    message("calendar.badge.plus", "Pulsa para conectar tu calendario", .red)
                case .denied:
                    message("lock.fill", "Sin acceso al calendario", .gray)
                }
            }
        }
        .widgetPolling(agenda.polling, key: .events)
    }

    private func message(_ symbol: String, _ text: String, _ color: Color) -> some View {
        HStack(spacing: ctx.u * 0.1) {
            Image(systemName: symbol)
                .font(.system(size: ctx.u * 0.32, weight: .semibold))
                .foregroundStyle(ctx.vivid ? color : ctx.fg())
            Text(text)
                .font(ctx.font(0.17, .semibold, .default))
                .foregroundStyle(ctx.fg(.black).opacity(0.8))
                .lineLimit(2)
                .minimumScaleFactor(0.7)
                .multilineTextAlignment(.leading)
        }
        .padding(.horizontal, ctx.u * 0.14)
    }

    private func single(_ event: AgendaEvent, now: Date) -> some View {
        HStack(spacing: ctx.u * 0.09) {
            Capsule().fill(event.color).frame(width: ctx.u * 0.065, height: ctx.u * 0.58)
            VStack(alignment: .leading, spacing: 0) {
                Text(Agenda.when(event, now: now).uppercased())
                    .font(ctx.font(0.15, .heavy))
                    .foregroundStyle(ctx.vivid ? event.color : ctx.fg2())
                Text(event.title)
                    .font(ctx.font(0.2, .semibold, .default))
                    .foregroundStyle(ctx.fg(.black))
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, ctx.u * 0.14)
    }

    private func row(_ event: AgendaEvent, now: Date) -> some View {
        HStack(spacing: ctx.u * 0.08) {
            Capsule().fill(event.color).frame(width: ctx.u * 0.055, height: ctx.u * 0.27)
            Text(event.title)
                .font(ctx.font(0.19, .semibold, .default))
                .foregroundStyle(ctx.fg(.black))
                .lineLimit(1)
            Spacer(minLength: ctx.u * 0.04)
            Text(Agenda.when(event, now: now))
                .font(ctx.font(0.16, .bold))
                .foregroundStyle(ctx.fg(.black).opacity(0.5))
                .lineLimit(1)
                .fixedSize()
        }
    }
}

// MARK: - Cuenta atrás

struct CountdownWidget: View {
    let config: WidgetConfig
    let ctx: WidgetContext

    static func parts(to target: Date, now: Date = Date()) -> (number: String, unit: String, past: Bool) {
        let calendar = Calendar.current
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: now), to: calendar.startOfDay(for: target)).day ?? 0
        if days == 0 {
            let seconds = target.timeIntervalSince(now)
            if seconds > 3600 { return ("\(Int(seconds / 3600))", Int(seconds / 3600) == 1 ? "hora" : "horas", false) }
            if seconds > 60 { return ("\(Int(seconds / 60))", "min", false) }
            return ("¡Hoy!", "", false)
        }
        return ("\(abs(days))", abs(days) == 1 ? "día" : "días", days < 0)
    }

    var body: some View {
        TimelineView(.everyMinute) { timeline in
            let target = Date(timeIntervalSince1970: config.countdownDate)
            let parts = Self.parts(to: target, now: timeline.date)
            let title = config.countdownTitle.isEmpty ? "Cuenta atrás" : config.countdownTitle
            ZStack {
                ctx.surface([Color(red: 0.55, green: 0.30, blue: 0.95), Color(red: 0.30, green: 0.14, blue: 0.62)])
                if ctx.span == 1 {
                    VStack(spacing: -ctx.u * 0.03) {
                        ctx.value(parts.number, size: parts.unit.isEmpty ? 0.26 : 0.42)
                        if !parts.unit.isEmpty { ctx.caption(parts.past ? "hace" : parts.unit, size: 0.15, color: ctx.fg().opacity(0.75)) }
                    }
                    .padding(.horizontal, ctx.u * 0.06)
                } else {
                    HStack(spacing: ctx.u * 0.12) {
                        VStack(spacing: -ctx.u * 0.04) {
                            ctx.value(parts.number, size: parts.unit.isEmpty ? 0.3 : 0.48)
                            if !parts.unit.isEmpty { ctx.caption(parts.unit, size: 0.15, color: ctx.fg().opacity(0.75)) }
                        }
                        .fixedSize()
                        VStack(alignment: .leading, spacing: ctx.u * 0.01) {
                            ctx.caption(parts.past ? "Hace" : "Faltan para", size: 0.14, color: ctx.fg().opacity(0.65))
                            Text(title)
                                .font(ctx.font(0.21, .bold, .default))
                                .foregroundStyle(ctx.fg())
                                .lineLimit(ctx.span >= 3 ? 1 : 2)
                                .minimumScaleFactor(0.75)
                            if ctx.span >= 3 {
                                Text(Dates.string(target, "EEEE d 'de' MMMM yyyy").firstUppercased)
                                    .font(ctx.font(0.155, .medium, .default))
                                    .foregroundStyle(ctx.fg().opacity(0.7))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)
                            }
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, ctx.u * 0.16)
                }
            }
        }
    }
}

// MARK: - Temporizador

struct TimerWidget: View {
    let config: WidgetConfig
    let ctx: WidgetContext
    var itemID: UUID?
    @ObservedObject private var center = TimerCenter.shared

    private let accent = Color(red: 1.0, green: 0.45, blue: 0.22)

    var body: some View {
        let state = center.state(for: itemID, minutes: config.timerMinutes)
        TimelineView(.periodic(from: .now, by: state.isRunning ? 0.5 : 30)) { timeline in
            let left = state.left(at: timeline.date)
            let color = state.finished ? Palette.up : accent
            ZStack {
                ctx.surface(WidgetContext.dark)
                if ctx.span == 1 {
                    ring(state, timeline.date, color)
                        .overlay { ctx.value(state.finished ? "✓" : TimerCenter.format(left), size: 0.2) .padding(ctx.u * 0.17) }
                        .padding(ctx.u * 0.1)
                } else {
                    HStack(spacing: ctx.u * 0.12) {
                        if ctx.span >= 3 {
                            ring(state, timeline.date, color)
                                .overlay {
                                    Image(systemName: state.finished ? "checkmark" : "timer")
                                        .font(.system(size: ctx.u * 0.22, weight: .bold))
                                        .foregroundStyle(color)
                                }
                                .frame(width: ctx.u * 0.72, height: ctx.u * 0.72)
                        }
                        VStack(alignment: .leading, spacing: -ctx.u * 0.02) {
                            ctx.caption(state.finished ? "¡Tiempo!" : (state.isRunning ? "En marcha" : "\(config.timerMinutes) min"), size: 0.145, color: state.isRunning || state.finished ? color : nil)
                            ctx.value(TimerCenter.format(left), size: 0.36, weight: .semibold)
                            if ctx.span == 2 {
                                MiniBar(value: state.finished ? 1 : state.progress(at: timeline.date), color: color, track: ctx.fg().opacity(0.14))
                                    .frame(height: ctx.u * 0.05)
                                    .padding(.top, ctx.u * 0.05)
                            }
                        }
                        Spacer(minLength: 0)
                        if ctx.span >= 3, let itemID {
                            button("arrow.counterclockwise", filled: false) { center.reset(itemID, minutes: config.timerMinutes) }
                        }
                        if let itemID {
                            button(state.isRunning ? "pause.fill" : "play.fill", filled: true) { center.toggle(itemID, minutes: config.timerMinutes) }
                        }
                    }
                    .padding(.leading, ctx.u * 0.13)
                    .padding(.trailing, ctx.u * 0.14)
                }
            }
        }
    }

    private func ring(_ state: TimerCenter.State, _ date: Date, _ color: Color) -> some View {
        Ring(value: state.finished ? 1 : state.progress(at: date), color: color, track: ctx.fg().opacity(0.14), lineWidth: ctx.u * 0.085)
    }

    private func button(_ symbol: String, filled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: ctx.u * 0.2, weight: .bold))
                .foregroundStyle(ctx.fg())
                .contentTransition(.symbolEffect(.replace))
                .frame(width: ctx.u * 0.48, height: ctx.u * 0.48)
                .background(ctx.fg().opacity(filled ? 0.16 : 0.07), in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(PressScaleStyle())
    }
}

// MARK: - Uso de Claude

struct ClaudeWidget: View {
    let config: WidgetConfig
    let ctx: WidgetContext
    @ObservedObject private var usage = ClaudeUsage.shared

    private let accent = Color(red: 0.93, green: 0.55, blue: 0.40)

    var body: some View {
        TimelineView(.everyMinute) { timeline in
            let s = usage.summary
            let now = timeline.date
            let active = s.windowEnd.map { $0 > now } ?? false
            let remaining = active ? s.windowEnd!.timeIntervalSince(now) : 0
            let limit = Int(config.claudeLimit * 1_000_000)
            // Con tope: lo gastado. Sin tope: el tiempo consumido de la ventana.
            let fraction = !active ? 0 : (limit > 0 ? Double(s.windowTokens) / Double(limit) : 1 - remaining / (5 * 3600))
            let color = limit > 0 && fraction > 0.85 ? Palette.down : accent

            ZStack {
                ctx.surface([Color(red: 0.24, green: 0.17, blue: 0.14), Color(red: 0.09, green: 0.07, blue: 0.06)])
                if !s.available {
                    HStack(spacing: ctx.u * 0.1) {
                        Image(systemName: "sparkle").font(.system(size: ctx.u * 0.3, weight: .bold)).foregroundStyle(accent)
                        if ctx.span > 1 {
                            Text(usage.loading ? "Leyendo uso…" : "Claude Code no está instalado")
                                .font(ctx.font(0.17, .semibold, .default)).foregroundStyle(ctx.fg().opacity(0.8))
                                .lineLimit(2).minimumScaleFactor(0.7)
                        }
                    }
                    .padding(.horizontal, ctx.u * 0.12)
                } else if ctx.span == 1 {
                    ZStack {
                        Ring(value: fraction, color: color, track: ctx.fg().opacity(0.14), lineWidth: ctx.u * 0.085)
                        VStack(spacing: -ctx.u * 0.02) {
                            Image(systemName: "sparkle").font(.system(size: ctx.u * 0.13, weight: .heavy)).foregroundStyle(accent)
                            ctx.value(active ? (limit > 0 ? "\(max(0, 100 - Int(fraction * 100)))%" : ClaudeUsage.short(remaining)) : "libre", size: active ? 0.2 : 0.16)
                        }
                        .padding(ctx.u * 0.15)
                    }
                    .padding(ctx.u * 0.1)
                } else {
                    HStack(spacing: ctx.u * 0.14) {
                        main(s, active: active, remaining: remaining, fraction: fraction, color: color, limit: limit)
                        if ctx.span >= 3 {
                            Capsule().fill(ctx.fg().opacity(0.13)).frame(width: 1, height: ctx.u * 0.56)
                            VStack(alignment: .leading, spacing: -ctx.u * 0.01) {
                                ctx.caption("Hoy", size: 0.14)
                                ctx.value(ClaudeUsage.tokens(s.todayTokens), size: 0.25)
                                Text("≈ " + ClaudeUsage.cost(s.todayCost))
                                    .font(ctx.font(0.15, .semibold)).foregroundStyle(ctx.fg2()).lineLimit(1)
                            }
                            .fixedSize()
                        }
                        if ctx.span >= 4 {
                            VStack(alignment: .leading, spacing: ctx.u * 0.03) {
                                ctx.caption("24 h", size: 0.13)
                                Sparkline(values: s.hourly, color: accent, lineWidth: max(1, ctx.u * 0.028))
                            }
                            .padding(.vertical, ctx.u * 0.14)
                        }
                    }
                    .padding(.horizontal, ctx.u * 0.16)
                }
            }
        }
        .widgetPolling(usage.polling, key: .claude)
    }

    private func main(_ s: ClaudeUsage.Summary, active: Bool, remaining: TimeInterval, fraction: Double, color: Color, limit: Int) -> some View {
        VStack(alignment: .leading, spacing: ctx.u * 0.035) {
            HStack(spacing: ctx.u * 0.05) {
                Image(systemName: "sparkle").font(.system(size: ctx.u * 0.14, weight: .heavy)).foregroundStyle(accent)
                ctx.caption(active ? "Ventana de 5 h" : "Claude", size: 0.14, color: ctx.vivid ? accent : nil)
                Spacer(minLength: 0)
                if active, limit > 0 {
                    ctx.caption("\(max(0, 100 - Int(fraction * 100))) % libre", size: 0.14, color: ctx.fg().opacity(0.8))
                }
            }
            HStack(alignment: .firstTextBaseline, spacing: ctx.u * 0.05) {
                ctx.value(active ? ClaudeUsage.tokens(s.windowTokens) : "Sin uso", size: active ? 0.3 : 0.24)
                if active { ctx.caption("tokens", size: 0.13) }
            }
            MiniBar(value: fraction, color: color, track: ctx.fg().opacity(0.14))
                .frame(height: ctx.u * 0.07)
            Text(active ? "Se reinicia en \(ClaudeUsage.duration(remaining))" : "Ventana nueva al primer mensaje")
                .font(ctx.font(0.14, .semibold, .default))
                .foregroundStyle(ctx.fg2())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: ctx.span == 2 ? .infinity : ctx.u * 1.75, alignment: .leading)
    }
}

// MARK: - Red

struct NetworkWidget: View {
    let ctx: WidgetContext
    @ObservedObject private var stats = SystemStats.shared

    private let down = Color(red: 0.30, green: 0.78, blue: 1.0)
    private let up = Color(red: 1.0, green: 0.62, blue: 0.30)

    var body: some View {
        ZStack {
            ctx.surface(WidgetContext.dark)
            if ctx.span == 1 {
                VStack(alignment: .leading, spacing: ctx.u * 0.05) {
                    line("arrow.down", stats.download, down, size: 0.165)
                    line("arrow.up", stats.upload, up, size: 0.165)
                }
                .padding(.horizontal, ctx.u * 0.09)
            } else {
                HStack(spacing: ctx.u * 0.12) {
                    VStack(alignment: .leading, spacing: ctx.u * 0.05) {
                        line("arrow.down", stats.download, down, size: 0.215)
                        line("arrow.up", stats.upload, up, size: 0.215)
                    }
                    .fixedSize()
                    if ctx.span >= 3 {
                        Sparkline(values: stats.downloadHistory.count > 1 ? stats.downloadHistory : [0, 0], color: down, lineWidth: max(1, ctx.u * 0.028))
                            .padding(.vertical, ctx.u * 0.18)
                    } else {
                        Spacer(minLength: 0)
                    }
                }
                .padding(.horizontal, ctx.u * 0.16)
            }
        }
        .widgetPolling(stats.polling, key: .network)
    }

    private func line(_ symbol: String, _ value: Double, _ color: Color, size: CGFloat) -> some View {
        HStack(spacing: ctx.u * 0.05) {
            Image(systemName: symbol)
                .font(.system(size: ctx.u * size * 0.85, weight: .heavy))
                .foregroundStyle(color)
            Text(SystemStats.speed(value))
                .font(ctx.font(size, .bold))
                .foregroundStyle(ctx.fg())
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
    }
}

// MARK: - Disco

struct DiskWidget: View {
    let ctx: WidgetContext
    @ObservedObject private var stats = SystemStats.shared

    var body: some View {
        let used = stats.diskTotal > 0 ? 1 - stats.diskFree / stats.diskTotal : 0
        let color: Color = used > 0.9 ? Palette.down : (used > 0.75 ? .yellow : Color(red: 0.55, green: 0.75, blue: 1.0))
        ZStack {
            ctx.surface(WidgetContext.dark)
            if ctx.span == 1 {
                ring(used, color).padding(ctx.u * 0.1)
            } else {
                HStack(spacing: ctx.u * 0.14) {
                    ring(used, color).frame(width: ctx.u * 0.78, height: ctx.u * 0.78)
                    VStack(alignment: .leading, spacing: 0) {
                        ctx.caption("Disco", size: 0.155)
                        ctx.value("\(Int(stats.diskFree)) GB", size: 0.24)
                        Text("de \(Int(stats.diskTotal)) GB")
                            .font(ctx.font(0.145, .semibold, .default)).foregroundStyle(ctx.fg2()).lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, ctx.u * 0.12)
            }
        }
        .widgetPolling(stats.polling, key: .disk)
    }

    private func ring(_ used: Double, _ color: Color) -> some View {
        ZStack {
            Ring(value: used, color: color, track: ctx.fg().opacity(0.14), lineWidth: ctx.u * 0.09)
            VStack(spacing: -ctx.u * 0.03) {
                ctx.value("\(Int(stats.diskFree))", size: 0.24)
                ctx.caption("GB", size: 0.12)
            }
            .padding(ctx.u * 0.16)
        }
    }
}

// MARK: - Sonido

struct VolumeWidget: View {
    let ctx: WidgetContext
    @ObservedObject private var volume = VolumeControl.shared

    private let accent = Color(red: 0.62, green: 0.52, blue: 1.0)

    var body: some View {
        ZStack {
            ctx.surface(WidgetContext.dark)
            if ctx.span == 1 {
                ZStack {
                    Ring(value: volume.muted ? 0 : volume.level, color: accent, track: ctx.fg().opacity(0.14), lineWidth: ctx.u * 0.085)
                    Image(systemName: volume.symbol)
                        .font(.system(size: ctx.u * 0.27, weight: .semibold))
                        .foregroundStyle(ctx.fg().opacity(volume.muted ? 0.5 : 1))
                        .contentTransition(.symbolEffect(.replace))
                }
                .padding(ctx.u * 0.1)
            } else {
                HStack(spacing: ctx.u * 0.1) {
                    Button { volume.toggleMute() } label: {
                        Image(systemName: volume.symbol)
                            .font(.system(size: ctx.u * 0.24, weight: .semibold))
                            .foregroundStyle(ctx.fg().opacity(volume.muted ? 0.5 : 1))
                            .contentTransition(.symbolEffect(.replace))
                            .frame(width: ctx.u * 0.5, height: ctx.u * 0.5)
                            .background(ctx.fg().opacity(0.12), in: Circle())
                            .contentShape(Circle())
                    }
                    .buttonStyle(PressScaleStyle())
                    VStack(alignment: .leading, spacing: ctx.u * 0.07) {
                        HStack {
                            ctx.caption(volume.muted ? "Silencio" : "Volumen", size: 0.14)
                            Spacer(minLength: 0)
                            ctx.caption("\(Int((volume.level * 100).rounded())) %", size: 0.14, color: ctx.fg().opacity(0.85))
                        }
                        slider
                    }
                }
                .padding(.leading, ctx.u * 0.13)
                .padding(.trailing, ctx.u * 0.17)
            }
        }
        .widgetPolling(volume.polling, key: .volume)
    }

    /// Barra arrastrable: el gesto propio tiene prioridad sobre el arrastre de la tesela.
    private var slider: some View {
        GeometryReader { geo in
            MiniBar(value: volume.muted ? 0 : volume.level, color: accent, track: ctx.fg().opacity(0.16))
                .frame(height: ctx.u * 0.1)
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0).onChanged { value in
                        volume.setLevel(Double(value.location.x / max(geo.size.width, 1)))
                    }
                )
        }
        .frame(height: ctx.u * 0.24)
    }
}

// MARK: - Cafeína

struct CaffeineWidget: View {
    let ctx: WidgetContext
    @ObservedObject private var caffeine = Caffeine.shared

    var body: some View {
        TimelineView(.everyMinute) { timeline in
            let on = caffeine.active
            ZStack {
                if on {
                    LinearGradient(colors: [Color(red: 1.0, green: 0.70, blue: 0.25), Color(red: 0.86, green: 0.42, blue: 0.10)], startPoint: .top, endPoint: .bottom)
                } else {
                    ctx.surface(WidgetContext.dark)
                }
                HStack(spacing: ctx.u * 0.1) {
                    Image(systemName: on ? "cup.and.saucer.fill" : "cup.and.saucer")
                        .font(.system(size: ctx.u * (ctx.span == 1 ? 0.4 : 0.36), weight: .semibold))
                        .foregroundStyle(on ? .white : ctx.fg().opacity(0.75))
                        .contentTransition(.symbolEffect(.replace))
                    if ctx.span > 1 {
                        VStack(alignment: .leading, spacing: 0) {
                            Text(on ? "Despierto" : "Cafeína")
                                .font(ctx.font(0.21, .bold)).foregroundStyle(on ? .white : ctx.fg()).lineLimit(1)
                            Text(on ? "desde hace " + ClaudeUsage.duration(timeline.date.timeIntervalSince(caffeine.since ?? timeline.date)) : "Pulsa para activar")
                                .font(ctx.font(0.145, .semibold, .default))
                                .foregroundStyle(on ? Color.white.opacity(0.8) : ctx.fg2())
                                .lineLimit(1).minimumScaleFactor(0.7)
                        }
                        Spacer(minLength: 0)
                    }
                }
                .padding(.horizontal, ctx.span > 1 ? ctx.u * 0.16 : 0)
            }
            .animation(.dockSnappy, value: on)
        }
    }
}

// MARK: - Nota

enum NoteColors {
    static let all: [(id: String, colors: [Color], ink: Color)] = [
        ("yellow", [Color(red: 1.0, green: 0.93, blue: 0.55), Color(red: 1.0, green: 0.84, blue: 0.32)], Color(red: 0.25, green: 0.18, blue: 0.0)),
        ("pink", [Color(red: 1.0, green: 0.80, blue: 0.86), Color(red: 1.0, green: 0.62, blue: 0.74)], Color(red: 0.32, green: 0.05, blue: 0.14)),
        ("blue", [Color(red: 0.74, green: 0.88, blue: 1.0), Color(red: 0.52, green: 0.76, blue: 1.0)], Color(red: 0.03, green: 0.16, blue: 0.34)),
        ("green", [Color(red: 0.78, green: 0.95, blue: 0.72), Color(red: 0.58, green: 0.86, blue: 0.52)], Color(red: 0.06, green: 0.24, blue: 0.06)),
        ("purple", [Color(red: 0.87, green: 0.80, blue: 1.0), Color(red: 0.72, green: 0.62, blue: 1.0)], Color(red: 0.18, green: 0.08, blue: 0.36)),
        ("dark", [Color(white: 0.2), Color(white: 0.08)], .white),
    ]

    static func style(_ id: String) -> (colors: [Color], ink: Color) {
        let match = all.first { $0.id == id } ?? all[0]
        return (match.colors, match.ink)
    }
}

struct NoteWidget: View {
    let config: WidgetConfig
    let ctx: WidgetContext

    var body: some View {
        let style = NoteColors.style(config.noteColor)
        let text = config.noteText.trimmingCharacters(in: .whitespacesAndNewlines)
        let ink = ctx.vivid ? style.ink : ctx.fg()
        ZStack {
            ctx.surface(style.colors)
            if text.isEmpty {
                HStack(spacing: ctx.u * 0.07) {
                    Image(systemName: "square.and.pencil").font(.system(size: ctx.u * (ctx.span == 1 ? 0.34 : 0.24), weight: .semibold))
                    if ctx.span > 1 { Text("Escribe una nota").font(ctx.font(0.18, .semibold, .default)) }
                }
                .foregroundStyle(ink.opacity(0.55))
            } else {
                Text(text)
                    .font(ctx.font(ctx.span == 1 ? 0.17 : (text.count > 40 ? 0.17 : 0.21), .semibold, .default))
                    .foregroundStyle(ink)
                    .lineLimit(ctx.span == 1 ? 4 : 3)
                    .minimumScaleFactor(0.7)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, ctx.u * (ctx.span == 1 ? 0.1 : 0.16))
                    .padding(.vertical, ctx.u * 0.08)
            }
        }
    }
}

// MARK: - Portapapeles

struct ClipboardWidget: View {
    let ctx: WidgetContext
    @ObservedObject private var history = ClipboardHistory.shared

    private let accent = Color(red: 0.35, green: 0.85, blue: 0.62)

    var body: some View {
        ZStack {
            ctx.surface(WidgetContext.dark)
            if ctx.span == 1 {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: "doc.on.clipboard.fill")
                        .font(.system(size: ctx.u * 0.36, weight: .semibold))
                        .foregroundStyle(ctx.vivid ? accent : ctx.fg())
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    if !history.clips.isEmpty {
                        Text("\(history.clips.count)")
                            .font(ctx.font(0.15, .heavy))
                            .foregroundStyle(.black)
                            .padding(.horizontal, ctx.u * 0.06)
                            .frame(minWidth: ctx.u * 0.24, minHeight: ctx.u * 0.24)
                            .background(accent, in: Capsule())
                            .padding(ctx.u * 0.09)
                    }
                }
            } else {
                HStack(spacing: ctx.u * 0.11) {
                    Image(systemName: "doc.on.clipboard.fill")
                        .font(.system(size: ctx.u * 0.3, weight: .semibold))
                        .foregroundStyle(ctx.vivid ? accent : ctx.fg())
                    VStack(alignment: .leading, spacing: ctx.u * 0.01) {
                        ctx.caption(history.clips.isEmpty ? "Portapapeles" : "Último copiado · \(history.clips.count)", size: 0.135)
                        Text(history.clips.first?.text.replacingOccurrences(of: "\n", with: " ") ?? "Copia algo y aparecerá aquí")
                            .font(ctx.font(0.17, .semibold, .default))
                            .foregroundStyle(ctx.fg().opacity(history.clips.isEmpty ? 0.55 : 1))
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, ctx.u * 0.15)
            }
        }
        .widgetPolling(history.polling, key: .clipboard)
    }
}

// MARK: - Acción rápida

struct ShortcutWidget: View {
    let config: WidgetConfig
    let ctx: WidgetContext
    var itemID: UUID?
    @ObservedObject private var actions = QuickActions.shared

    var body: some View {
        let color = QuickActions.color(config.actionColor)
        let configured = !config.actionValue.trimmingCharacters(in: .whitespaces).isEmpty
        let busy = itemID.map { actions.running.contains($0) } ?? false
        let label = config.actionLabel.isEmpty ? (configured ? defaultLabel : "Configurar") : config.actionLabel
        ZStack {
            ctx.surface([color, color.mix(with: .black, by: 0.35)])
            HStack(spacing: ctx.u * 0.1) {
                ZStack {
                    if busy {
                        ProgressView().controlSize(.small).tint(.white)
                    } else {
                        Image(systemName: configured ? config.actionSymbol : "plus")
                            .font(.system(size: ctx.u * (ctx.span == 1 ? 0.4 : 0.32), weight: .bold))
                            .foregroundStyle(ctx.fg())
                            .shadow(color: .black.opacity(0.2), radius: 2, y: 1)
                    }
                }
                if ctx.span > 1 {
                    Text(label)
                        .font(ctx.font(0.2, .bold, .default))
                        .foregroundStyle(ctx.fg())
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)
                        .multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                }
            }
            .padding(.horizontal, ctx.span > 1 ? ctx.u * 0.17 : 0)
        }
    }

    private var defaultLabel: String {
        switch config.actionKind {
        case "shortcut": config.actionValue
        case "path": (config.actionValue as NSString).lastPathComponent
        default: config.actionValue.replacingOccurrences(of: "https://", with: "").replacingOccurrences(of: "http://", with: "")
        }
    }
}

// MARK: - Foto

@MainActor
enum PhotoCache {
    private static let previews: NSCache<NSString, NSImage> = {
        let cache = NSCache<NSString, NSImage>()
        cache.totalCostLimit = 32 * 1024 * 1024
        return cache
    }()

    static func image(_ path: String) async -> NSImage? {
        guard !path.isEmpty else { return nil }
        if let cached = previews.object(forKey: path as NSString) { return cached }
        guard let preview = await load(URL(fileURLWithPath: path)), !Task.isCancelled else { return nil }
        previews.setObject(preview.image, forKey: path as NSString, cost: preview.cost)
        return preview.image
    }

    @concurrent private static func load(_ url: URL) async -> (image: NSImage, cost: Int)? {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: 1536
        ]
        if let source = CGImageSourceCreateWithURL(url as CFURL, [kCGImageSourceShouldCache: false] as CFDictionary),
           let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) {
            let image = NSImage(cgImage: thumbnail, size: NSSize(width: thumbnail.width, height: thumbnail.height))
            return (image, thumbnail.bytesPerRow * thumbnail.height)
        }
        // Algunos formatos vectoriales solo los abre AppKit.
        guard let image = NSImage(contentsOf: url) else { return nil }
        return (image, max(1, Int(image.size.width * image.size.height * 4)))
    }

    /// Copia la imagen a la carpeta de myDock para que no dependa del archivo original.
    static func store(_ source: URL) -> String? {
        let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("myDock/Photos", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let target = folder.appendingPathComponent(UUID().uuidString + "." + source.pathExtension)
        do {
            try FileManager.default.copyItem(at: source, to: target)
            return target.path
        } catch {
            return nil
        }
    }
}

struct PhotoPreview<Placeholder: View>: View {
    let path: String
    @ViewBuilder let placeholder: () -> Placeholder
    @State private var loadedPath: String?
    @State private var image: NSImage?

    var body: some View {
        Group {
            if path == loadedPath, let image {
                Color.clear.overlay {
                    Image(nsImage: image).resizable().interpolation(.high).aspectRatio(contentMode: .fill)
                }
                .clipped()
            } else {
                placeholder()
            }
        }
        .task(id: path) {
            let preview = await PhotoCache.image(path)
            guard !Task.isCancelled else { return }
            loadedPath = path
            image = preview
        }
    }
}

struct PhotoWidget: View {
    let config: WidgetConfig
    let ctx: WidgetContext

    var body: some View {
        PhotoPreview(path: config.photoPath) {
            ZStack {
                ctx.surface([Color(red: 0.98, green: 0.45, blue: 0.62), Color(red: 0.62, green: 0.25, blue: 0.75)])
                VStack(spacing: ctx.u * 0.03) {
                    Image(systemName: "photo.badge.plus")
                        .font(.system(size: ctx.u * 0.34, weight: .semibold))
                    if ctx.span > 1 { Text("Elige una foto").font(ctx.font(0.16, .semibold, .default)) }
                }
                .foregroundStyle(ctx.fg())
            }
        }
    }
}
