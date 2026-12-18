import SwiftUI

@MainActor
enum Dates {
    private struct Key: Hashable {
        let format: String
        let zone: TimeZone
    }

    private static var formatters: [Key: DateFormatter] = [:]

    static func string(_ date: Date, _ format: String, zone: TimeZone = .current) -> String {
        let key = Key(format: format, zone: zone)
        if let formatter = formatters[key] { return formatter.string(from: date) }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "es_ES")
        formatter.timeZone = zone
        formatter.dateFormat = format
        formatters[key] = formatter
        return formatter.string(from: date)
    }

    static func time(_ date: Date, config: WidgetConfig) -> String {
        string(date, config.use24h ? "HH:mm" : "h:mm")
    }

    /// "MIÉ 16 DIC"
    static func shortDate(_ date: Date) -> String {
        string(date, "EEE d MMM").replacingOccurrences(of: ".", with: "").uppercased()
    }
}

// MARK: - Reloj

struct ClockWidget: View {
    let config: WidgetConfig
    let ctx: WidgetContext

    private let accent = Color(red: 1.0, green: 0.62, blue: 0.04)

    var body: some View {
        if config.analog || (config.showSeconds && ctx.span > 1) {
            TimelineView(.periodic(from: .now, by: 1)) { clock($0.date) }
        } else {
            TimelineView(.everyMinute) { clock($0.date) }
        }
    }

    private func clock(_ date: Date) -> some View {
        ZStack {
            ctx.surface(WidgetContext.dark)
            switch ctx.span {
            case 1: compact(date)
            case 2: medium(date)
            default: wide(date)
            }
        }
    }

    private func face(_ date: Date) -> some View {
        AnalogFace(date: date, fg: ctx.fg(), accent: accent, showSeconds: config.showSeconds)
            .aspectRatio(1, contentMode: .fit)
            .padding(ctx.u * 0.09)
    }

    @ViewBuilder
    private func compact(_ date: Date) -> some View {
        if config.analog {
            face(date)
        } else {
            VStack(spacing: -ctx.u * 0.08) {
                Text(Dates.string(date, config.use24h ? "HH" : "h"))
                    .font(ctx.font(0.42, .bold))
                    .foregroundStyle(ctx.fg())
                Text(Dates.string(date, "mm"))
                    .font(ctx.font(0.42, .regular))
                    .foregroundStyle(accent)
            }
            .monospacedDigit()
        }
    }

    @ViewBuilder
    private func medium(_ date: Date) -> some View {
        if config.analog {
            HStack(spacing: ctx.u * 0.06) {
                face(date)
                VStack(alignment: .leading, spacing: -ctx.u * 0.03) {
                    Text(Dates.string(date, "EEE").replacingOccurrences(of: ".", with: "").uppercased())
                        .font(ctx.font(0.2, .bold))
                        .foregroundStyle(accent)
                    Text(Dates.string(date, "d"))
                        .font(ctx.font(0.46, .semibold))
                        .foregroundStyle(ctx.fg())
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, ctx.u * 0.06)
        } else {
            VStack(spacing: -ctx.u * 0.02) {
                timeText(date, size: config.showSeconds ? 0.42 : 0.54)
                Text(Dates.shortDate(date))
                    .font(ctx.font(0.185, .bold))
                    .tracking(ctx.u * 0.012)
                    .foregroundStyle(accent)
            }
        }
    }

    private func wide(_ date: Date) -> some View {
        HStack(spacing: ctx.u * 0.16) {
            if config.analog {
                face(date)
            } else {
                timeText(date, size: 0.56)
            }
            Capsule()
                .fill(ctx.fg().opacity(0.16))
                .frame(width: 1, height: ctx.u * 0.5)
            VStack(alignment: .leading, spacing: ctx.u * 0.02) {
                Text(Dates.string(date, "EEEE").capitalized)
                    .font(ctx.font(0.22, .bold))
                    .foregroundStyle(accent)
                Text(Dates.string(date, "d 'de' MMMM"))
                    .font(ctx.font(0.2, .medium))
                    .foregroundStyle(ctx.fg().opacity(0.8))
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            if ctx.span >= 4 {
                Capsule()
                    .fill(ctx.fg().opacity(0.16))
                    .frame(width: 1, height: ctx.u * 0.5)
                VStack(alignment: .leading, spacing: ctx.u * 0.02) {
                    Text("Semana \(Calendar(identifier: .iso8601).component(.weekOfYear, from: date))")
                        .font(ctx.font(0.2, .bold))
                        .foregroundStyle(ctx.fg())
                    Text("Día \(Calendar.current.ordinality(of: .day, in: .year, for: date) ?? 1) del año")
                        .font(ctx.font(0.17, .medium))
                        .foregroundStyle(ctx.fg().opacity(0.6))
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            }
            if config.analog { Spacer(minLength: 0) }
        }
        .padding(.horizontal, ctx.u * 0.14)
    }

    private func timeText(_ date: Date, size: CGFloat) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: ctx.u * 0.03) {
            Text(Dates.time(date, config: config))
                .font(ctx.font(size, .semibold))
                .foregroundStyle(ctx.fg())
            if config.showSeconds {
                Text(Dates.string(date, "ss"))
                    .font(ctx.font(size * 0.5, .semibold))
                    .foregroundStyle(accent)
            }
        }
        .monospacedDigit()
        .lineLimit(1)
        .fixedSize()
    }
}

struct AnalogFace: View {
    let date: Date
    let fg: Color
    let accent: Color
    let showSeconds: Bool

    var body: some View {
        Canvas { context, size in
            let radius = min(size.width, size.height) / 2
            let center = CGPoint(x: size.width / 2, y: size.height / 2)

            func point(_ angle: Double, _ length: CGFloat) -> CGPoint {
                CGPoint(x: center.x + CGFloat(sin(angle)) * length, y: center.y - CGFloat(cos(angle)) * length)
            }
            func hand(_ angle: Double, from: CGFloat = 0, length: CGFloat, width: CGFloat, color: Color) {
                var path = Path()
                path.move(to: point(angle, from))
                path.addLine(to: point(angle, length))
                context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round))
            }

            for tick in 0..<12 {
                let angle = Double(tick) / 12 * 2 * .pi
                let major = tick % 3 == 0
                hand(angle, from: radius * (major ? 0.78 : 0.86), length: radius * 0.95,
                     width: radius * (major ? 0.07 : 0.045), color: fg.opacity(major ? 0.9 : 0.4))
            }

            let parts = Calendar.current.dateComponents([.hour, .minute, .second], from: date)
            let seconds = Double(parts.second ?? 0)
            let minutes = Double(parts.minute ?? 0) + seconds / 60
            let hours = Double((parts.hour ?? 0) % 12) + minutes / 60

            hand(hours / 12 * 2 * .pi, length: radius * 0.5, width: radius * 0.11, color: fg)
            hand(minutes / 60 * 2 * .pi, length: radius * 0.76, width: radius * 0.075, color: fg)
            if showSeconds {
                hand(seconds / 60 * 2 * .pi, from: -radius * 0.14, length: radius * 0.82, width: radius * 0.03, color: accent)
            }
            let dot = radius * 0.09
            context.fill(Path(ellipseIn: CGRect(x: center.x - dot, y: center.y - dot, width: dot * 2, height: dot * 2)), with: .color(accent))
        }
    }
}

// MARK: - Calendario

struct CalendarWidget: View {
    let ctx: WidgetContext

    private let red = Color(red: 1.0, green: 0.23, blue: 0.19)

    var body: some View {
        TimelineView(.everyMinute) { timeline in
            let date = timeline.date
            ZStack {
                ctx.surface(WidgetContext.light)
                if ctx.span == 1 {
                    day(date)
                } else if ctx.span >= 3 {
                    HStack(spacing: ctx.u * 0.16) {
                        day(date)
                        VStack(alignment: .leading, spacing: ctx.u * 0.04) {
                            Text(Dates.string(date, "MMMM yyyy").capitalized)
                                .font(ctx.font(0.18, .bold))
                                .foregroundStyle(ctx.fg(.black))
                                .lineLimit(1)
                            weekRow(date)
                        }
                    }
                    .padding(.horizontal, ctx.u * 0.16)
                } else {
                    HStack(spacing: ctx.u * 0.14) {
                        day(date)
                        VStack(alignment: .leading, spacing: ctx.u * 0.07) {
                            Text(Dates.string(date, "MMMM").capitalized)
                                .font(ctx.font(0.23, .bold))
                                .foregroundStyle(ctx.fg(.black))
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                            weekStrip(date)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, ctx.u * 0.16)
                }
            }
        }
    }

    private func day(_ date: Date) -> some View {
        VStack(spacing: -ctx.u * 0.07) {
            Text(Dates.string(date, "EEE").replacingOccurrences(of: ".", with: "").uppercased())
                .font(ctx.font(0.2, .bold))
                .foregroundStyle(ctx.vivid ? red : ctx.fg().opacity(0.75))
            Text(Dates.string(date, "d"))
                .font(ctx.font(0.56, .medium))
                .foregroundStyle(ctx.fg(.black))
        }
        .fixedSize()
    }

    /// La semana en curso con letra y número de cada día.
    private func weekRow(_ date: Date) -> some View {
        var calendar = Calendar(identifier: .gregorian)
        calendar.firstWeekday = 2
        let weekday = (calendar.component(.weekday, from: date) + 5) % 7
        let letters = ["L", "M", "X", "J", "V", "S", "D"]
        return HStack(spacing: 0) {
            ForEach(0..<7, id: \.self) { index in
                let day = calendar.date(byAdding: .day, value: index - weekday, to: date) ?? date
                let isToday = index == weekday
                VStack(spacing: ctx.u * 0.01) {
                    Text(letters[index])
                        .font(ctx.font(0.12, .heavy))
                        .foregroundStyle(ctx.fg(.black).opacity(index >= 5 ? 0.35 : 0.5))
                    Text("\(calendar.component(.day, from: day))")
                        .font(ctx.font(0.17, isToday ? .heavy : .semibold))
                        .foregroundStyle(isToday ? Color.white : ctx.fg(.black).opacity(index < weekday ? 0.45 : 0.9))
                        .frame(width: ctx.u * 0.27, height: ctx.u * 0.27)
                        .background(isToday ? red : .clear, in: Circle())
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    /// Los siete días de la semana, con hoy marcado.
    private func weekStrip(_ date: Date) -> some View {
        var calendar = Calendar(identifier: .gregorian)
        calendar.firstWeekday = 2
        let weekday = (calendar.component(.weekday, from: date) + 5) % 7
        return HStack(spacing: ctx.u * 0.045) {
            ForEach(0..<7, id: \.self) { index in
                Capsule()
                    .fill(index == weekday ? red : ctx.fg(.black).opacity(index < weekday ? 0.32 : 0.12))
                    .frame(width: ctx.u * 0.075, height: ctx.u * (index == weekday ? 0.26 : 0.17))
            }
        }
        .frame(height: ctx.u * 0.26)
    }
}
