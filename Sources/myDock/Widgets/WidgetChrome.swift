import SwiftUI

/// Contexto de dibujo de un widget. Todo se mide en función de `u` (alto de la placa),
/// así el widget se ve nítido a cualquier tamaño y durante la magnificación.
struct WidgetContext {
    let u: CGFloat
    let w: CGFloat
    let span: Int
    let vivid: Bool
    let scheme: ColorScheme

    var pad: CGFloat { u * 0.14 }

    func font(_ ratio: CGFloat, _ weight: Font.Weight = .semibold, _ design: Font.Design = .rounded) -> Font {
        .system(size: max(u * ratio, 5), weight: weight, design: design)
    }

    /// Color principal del texto. En modo cristal se adapta al tema del sistema.
    func fg(_ vividColor: Color = .white) -> Color {
        vivid ? vividColor : (scheme == .dark ? .white : Color(white: 0.08))
    }

    func fg2(_ vividColor: Color = .white) -> Color { fg(vividColor).opacity(0.58) }

    /// Fondo de la placa: degradado propio en "Vívido", translúcido en "Cristal".
    @ViewBuilder
    func surface(_ colors: [Color]) -> some View {
        if vivid {
            LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom)
        } else {
            (scheme == .dark ? Color.white.opacity(0.11) : Color.white.opacity(0.4))
        }
    }

    static let dark = [Color(white: 0.17), Color(white: 0.05)]
    static let light = [Color.white, Color(white: 0.93)]
}

/// La placa de un widget dentro del Dock: mismo tamaño visual y redondeo que un icono de app.
struct WidgetTileView: View {
    let config: WidgetConfig
    let size: CGSize
    var itemID: UUID?

    @ObservedObject private var store = DockStore.shared
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let inset = size.height * 0.095
        let h = max(size.height - inset * 2, 1)
        let w = max(size.width - inset * 2, 1)
        let ctx = WidgetContext(
            u: h, w: w, span: config.span,
            vivid: store.settings.widgetStyle == .vivid, scheme: scheme
        )
        let shape = RoundedRectangle(cornerRadius: h * 0.27, style: .continuous)

        widget(ctx)
            .frame(width: w, height: h)
            .clipShape(shape)
            .overlay {
                shape.strokeBorder(
                    LinearGradient(
                        colors: [.white.opacity(ctx.vivid ? 0.26 : 0.55), .white.opacity(0.03)],
                        startPoint: .top, endPoint: .bottom
                    ),
                    lineWidth: 0.7
                )
            }
            .shadow(color: .black.opacity(0.22), radius: h * 0.05, y: h * 0.035)
            .frame(width: size.width, height: size.height)
    }

    @ViewBuilder
    private func widget(_ ctx: WidgetContext) -> some View {
        switch config.kind {
        case .clock: ClockWidget(config: config, ctx: ctx)
        case .nowPlaying: NowPlayingWidget(ctx: ctx)
        case .crypto, .stock, .fx: QuoteWidget(config: config, ctx: ctx)
        case .weather: WeatherWidget(config: config, ctx: ctx, itemID: itemID)
        case .calendar: CalendarWidget(ctx: ctx)
        case .system: SystemWidget(ctx: ctx)
        case .battery: BatteryWidget(ctx: ctx)
        case .worldClock: WorldClockWidget(config: config, ctx: ctx)
        case .events: EventsWidget(ctx: ctx)
        case .countdown: CountdownWidget(config: config, ctx: ctx)
        case .timer: TimerWidget(config: config, ctx: ctx, itemID: itemID)
        case .claude: ClaudeWidget(config: config, ctx: ctx)
        case .network: NetworkWidget(ctx: ctx)
        case .disk: DiskWidget(ctx: ctx)
        case .volume: VolumeWidget(ctx: ctx)
        case .caffeine: CaffeineWidget(ctx: ctx)
        case .note: NoteWidget(config: config, ctx: ctx)
        case .clipboard: ClipboardWidget(ctx: ctx)
        case .shortcut: ShortcutWidget(config: config, ctx: ctx, itemID: itemID)
        case .photo: PhotoWidget(config: config, ctx: ctx)
        }
    }
}

// MARK: - Piezas compartidas

struct Sparkline: View {
    let values: [Double]
    let color: Color
    var lineWidth: CGFloat = 1.4
    var filled = true

    var body: some View {
        GeometryReader { geo in
            if values.count > 1, let low = values.min(), let high = values.max() {
                let range = max(high - low, .leastNonzeroMagnitude)
                let points = values.enumerated().map { index, value in
                    CGPoint(
                        x: geo.size.width * CGFloat(index) / CGFloat(values.count - 1),
                        y: lineWidth + (geo.size.height - lineWidth * 2) * (1 - CGFloat((value - low) / range))
                    )
                }
                let line = Path { path in
                    path.move(to: points[0])
                    for point in points.dropFirst() { path.addLine(to: point) }
                }
                ZStack {
                    if filled {
                        Path { path in
                            path.addPath(line)
                            path.addLine(to: CGPoint(x: geo.size.width, y: geo.size.height))
                            path.addLine(to: CGPoint(x: 0, y: geo.size.height))
                            path.closeSubpath()
                        }
                        .fill(LinearGradient(colors: [color.opacity(0.32), color.opacity(0)], startPoint: .top, endPoint: .bottom))
                    }
                    line.stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round))
                }
            }
        }
    }
}

struct Ring: View {
    let value: Double
    let color: Color
    let track: Color
    let lineWidth: CGFloat

    var body: some View {
        ZStack {
            Circle().stroke(track, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0.001, min(value, 1)))
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .padding(lineWidth / 2)
    }
}

/// Barras que "bailan" mientras suena la música.
struct Equalizer: View {
    let color: Color
    let playing: Bool
    @State private var phase = false

    var body: some View {
        GeometryReader { geo in
            HStack(alignment: .bottom, spacing: geo.size.width * 0.14) {
                ForEach(0..<3, id: \.self) { index in
                    let low = [0.35, 0.6, 0.25][index]
                    let high = [0.95, 0.5, 0.8][index]
                    Capsule()
                        .fill(color)
                        .frame(height: geo.size.height * (playing ? (phase ? high : low) : 0.25))
                        .animation(
                            playing ? .easeInOut(duration: 0.38 + Double(index) * 0.09).repeatForever(autoreverses: true) : .default,
                            value: phase
                        )
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        }
        .onAppear { phase = playing }
        .onChange(of: playing) { _, new in phase = new }
    }
}

enum Palette {
    static let up = Color(red: 0.20, green: 0.84, blue: 0.42)
    static let down = Color(red: 1.0, green: 0.30, blue: 0.27)
    static let bitcoin = Color(red: 0.97, green: 0.58, blue: 0.10)
}
