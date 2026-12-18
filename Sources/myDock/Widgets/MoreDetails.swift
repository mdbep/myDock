import AppKit
import SwiftUI
import UniformTypeIdentifiers

// MARK: - Piezas comunes de los popovers

/// Fila "título — valor" de los detalles.
struct DetailRow: View {
    let title: String
    let value: String
    var symbol: String?
    var tint: Color = .secondary

    var body: some View {
        HStack(spacing: 6) {
            if let symbol { Image(systemName: symbol).foregroundStyle(tint).frame(width: 16) }
            Text(title).foregroundStyle(.secondary)
            Spacer(minLength: 8)
            Text(value).fontWeight(.medium).monospacedDigit().lineLimit(1)
        }
        .font(.system(size: 12.5))
    }
}

struct DetailNote: View {
    let text: String
    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.caption2)
            .foregroundStyle(.tertiary)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// Campo de texto con el mismo aspecto que los buscadores de los otros widgets.
struct DetailField: View {
    let placeholder: String
    @Binding var text: String
    var symbol = "pencil"

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: symbol).foregroundStyle(.secondary)
            TextField(placeholder, text: $text).textFieldStyle(.plain)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 6)
        .background(.quaternary.opacity(0.6), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

/// Círculos de color seleccionables.
struct SwatchRow: View {
    let colors: [(id: String, color: Color)]
    @Binding var selection: String

    var body: some View {
        HStack(spacing: 8) {
            ForEach(colors, id: \.id) { item in
                Button { selection = item.id } label: {
                    Circle()
                        .fill(item.color.gradient)
                        .frame(width: 22, height: 22)
                        .overlay(Circle().strokeBorder(.primary.opacity(0.15), lineWidth: 0.5))
                        .overlay {
                            if selection == item.id {
                                Image(systemName: "checkmark").font(.system(size: 10, weight: .heavy)).foregroundStyle(.white)
                                    .shadow(color: .black.opacity(0.4), radius: 1)
                            }
                        }
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
            }
        }
    }
}

@MainActor
enum SystemPanes {
    static func open(_ string: String) {
        if let url = URL(string: string) { NSWorkspace.shared.open(url) }
    }

    static func openApp(_ path: String) {
        NSWorkspace.shared.openApplication(at: URL(fileURLWithPath: path), configuration: .init())
    }

    /// Panel de abrir archivo. El popover se cierra antes para que no quede debajo.
    static func choose(types: [UTType]?, directories: Bool = false, completion: @escaping (URL) -> Void) {
        PopoverPresenter.shared.close()
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = directories
        panel.allowsMultipleSelection = false
        if let types { panel.allowedContentTypes = types }
        NSApp.activate(ignoringOtherApps: true)
        if panel.runModal() == .OK, let url = panel.url { completion(url) }
    }
}

// MARK: - Reloj mundial

struct WorldClockDetail: View {
    @Binding var config: WidgetConfig

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            TimelineView(.periodic(from: .now, by: 10)) { timeline in
                VStack(spacing: 6) {
                    ForEach(Array(config.zones.enumerated()), id: \.offset) { index, zone in
                        HStack(spacing: 8) {
                            let hour = WorldCities.hour(timeline.date, zone: zone)
                            Image(systemName: hour >= 7 && hour < 20 ? "sun.max.fill" : "moon.fill")
                                .foregroundStyle(hour >= 7 && hour < 20 ? .orange : .indigo)
                                .frame(width: 18)
                            VStack(alignment: .leading, spacing: 0) {
                                Text(WorldCities.name(zone)).fontWeight(.medium)
                                Text(WorldCities.offset(zone, at: timeline.date)).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(WorldCities.time(timeline.date, zone: zone, use24h: config.use24h))
                                .font(.system(size: 19, weight: .semibold, design: .rounded))
                                .monospacedDigit()
                            Button {
                                withAnimation(.dockSettle) { _ = config.zones.remove(at: index) }
                            } label: {
                                Image(systemName: "minus.circle.fill").foregroundStyle(.tertiary)
                            }
                            .buttonStyle(.plain)
                            .help("Quitar ciudad")
                        }
                    }
                }
            }
            if config.zones.isEmpty {
                Text("Añade hasta cuatro ciudades.").foregroundStyle(.secondary)
            }
            HStack {
                Menu {
                    ForEach(WorldCities.all.filter { !config.zones.contains($0.id) }, id: \.id) { city in
                        Button(city.name) { withAnimation(.dockSettle) { config.zones.append(city.id) } }
                    }
                } label: {
                    Label("Añadir ciudad", systemImage: "plus")
                }
                .fixedSize()
                .disabled(config.zones.count >= 4)
                Spacer()
                Toggle("24 h", isOn: $config.use24h).toggleStyle(.switch)
            }
            .controlSize(.small)
            DetailNote("El widget muestra tantas ciudades como huecos ocupa: una en compacto, cuatro en extra ancho.")
        }
    }
}

// MARK: - Agenda

struct EventsDetail: View {
    @ObservedObject private var agenda = Agenda.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            switch agenda.access {
            case .unknown:
                Text("Conecta tu calendario para ver aquí tus próximos eventos. myDock solo los lee; nunca salen de tu Mac.")
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Conectar calendario") {
                    NSApp.activate(ignoringOtherApps: true)
                    agenda.requestAccess()
                }
                .buttonStyle(.borderedProminent)
            case .denied:
                Text("myDock no tiene permiso para leer el calendario. Actívalo en Ajustes del Sistema → Privacidad y seguridad → Calendarios.")
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Abrir Ajustes del Sistema") {
                    SystemPanes.open("x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars")
                }
            case .granted:
                if agenda.events.isEmpty {
                    Label("No tienes eventos en las próximas dos semanas.", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.secondary)
                } else {
                    TimelineView(.everyMinute) { timeline in
                        VStack(alignment: .leading, spacing: 8) {
                            ForEach(agenda.events.prefix(7)) { event in
                                HStack(spacing: 8) {
                                    Capsule().fill(event.color).frame(width: 4, height: 30)
                                    VStack(alignment: .leading, spacing: 0) {
                                        Text(event.title).fontWeight(.medium).lineLimit(1)
                                        Text(subtitle(event)).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                                    }
                                    Spacer(minLength: 6)
                                    Text(Agenda.when(event, now: timeline.date))
                                        .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                                        .foregroundStyle(event.start <= timeline.date ? .red : .secondary)
                                        .fixedSize()
                                }
                            }
                        }
                    }
                }
                Button("Abrir Calendario") { SystemPanes.openApp("/System/Applications/Calendar.app") }
                    .controlSize(.small)
            }
        }
        .widgetPolling(agenda.polling, key: .events)
    }

    private func subtitle(_ event: AgendaEvent) -> String {
        let day = Dates.string(event.start, "EEEE d").firstUppercased
        let time = event.allDay ? "Todo el día" : "\(Dates.string(event.start, "H:mm")) – \(Dates.string(event.end, "H:mm"))"
        return event.location.isEmpty ? "\(day) · \(time)" : "\(day) · \(time) · \(event.location)"
    }
}

// MARK: - Cuenta atrás

struct CountdownDetail: View {
    @Binding var config: WidgetConfig

    private var date: Binding<Date> {
        Binding(
            get: { Date(timeIntervalSince1970: config.countdownDate) },
            set: { config.countdownDate = $0.timeIntervalSince1970 }
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            TimelineView(.everyMinute) { timeline in
                let parts = CountdownWidget.parts(to: date.wrappedValue, now: timeline.date)
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(parts.number).font(.system(size: 40, weight: .bold, design: .rounded)).monospacedDigit()
                    Text(parts.unit).font(.title3).foregroundStyle(.secondary)
                    Spacer()
                    Text(parts.past ? "han pasado" : "faltan").foregroundStyle(.tertiary)
                }
            }
            DetailField(placeholder: "¿Qué esperas? (viaje, entrega…)", text: $config.countdownTitle)
            DatePicker("Fecha", selection: date, displayedComponents: [.date, .hourAndMinute])
                .controlSize(.small)
            HStack(spacing: 6) {
                preset("Año nuevo") { Self.next(month: 1, day: 1) }
                preset("Navidad") { Self.next(month: 12, day: 25) }
                preset("En 30 días") { Calendar.current.startOfDay(for: Date()).addingTimeInterval(30 * 86400) }
            }
            .controlSize(.small)
        }
    }

    private func preset(_ title: String, _ target: @escaping () -> Date) -> some View {
        Button(title) {
            config.countdownTitle = title == "En 30 días" ? config.countdownTitle : title
            config.countdownDate = target().timeIntervalSince1970
        }
    }

    static func next(month: Int, day: Int) -> Date {
        let calendar = Calendar.current
        return calendar.nextDate(
            after: Date(), matching: DateComponents(month: month, day: day, hour: 0), matchingPolicy: .nextTime
        ) ?? Date()
    }
}

// MARK: - Temporizador

struct TimerDetail: View {
    @Binding var config: WidgetConfig
    let itemID: UUID
    @ObservedObject private var center = TimerCenter.shared

    var body: some View {
        let state = center.state(for: itemID, minutes: config.timerMinutes)
        VStack(spacing: 12) {
            TimelineView(.periodic(from: .now, by: 0.25)) { timeline in
                ZStack {
                    Ring(value: state.finished ? 1 : state.progress(at: timeline.date),
                         color: state.finished ? .green : .orange, track: .primary.opacity(0.1), lineWidth: 9)
                    VStack(spacing: 0) {
                        Text(TimerCenter.format(state.left(at: timeline.date)))
                            .font(.system(size: 34, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                        Text(state.finished ? "¡Tiempo!" : (state.isRunning ? "En marcha" : "En pausa"))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                .frame(width: 150, height: 150)
            }
            HStack(spacing: 10) {
                Button {
                    center.reset(itemID, minutes: config.timerMinutes)
                } label: {
                    Label("Reiniciar", systemImage: "arrow.counterclockwise")
                }
                Button {
                    center.toggle(itemID, minutes: config.timerMinutes)
                } label: {
                    Label(state.isRunning ? "Pausar" : "Empezar", systemImage: state.isRunning ? "pause.fill" : "play.fill")
                        .frame(minWidth: 80)
                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)
                .keyboardShortcut(.defaultAction)
            }
            Divider()
            VStack(alignment: .leading, spacing: 6) {
                Text("Duración").font(.caption).foregroundStyle(.secondary)
                HStack(spacing: 5) {
                    ForEach([5, 10, 15, 25, 45, 60], id: \.self) { minutes in
                        Button("\(minutes)") { setMinutes(minutes) }
                            .buttonStyle(.bordered)
                            .tint(config.timerMinutes == minutes ? .orange : nil)
                    }
                }
                .controlSize(.small)
                Stepper("\(config.timerMinutes) minutos", value: Binding(
                    get: { config.timerMinutes }, set: { setMinutes($0) }
                ), in: 1...600)
                .controlSize(.small)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            DetailNote("Al terminar suena un aviso. 25 minutos es un pomodoro clásico.")
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func setMinutes(_ minutes: Int) {
        config.timerMinutes = minutes
        center.reset(itemID, minutes: minutes)
    }
}

// MARK: - Divisas

struct FXDetail: View {
    @Binding var config: WidgetConfig
    @ObservedObject private var market = Market.shared
    @State private var amount = "100"

    var body: some View {
        let quote = market.quote(for: config)
        let trend = (quote?.changePct ?? 0) >= 0 ? Palette.up : Palette.down
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("1 \(config.fxBase) =").foregroundStyle(.secondary)
                HStack(alignment: .firstTextBaseline) {
                    Text(quote.map { PriceFormat.rate($0.price) + " " + config.fxQuote } ?? "Cargando…")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .contentTransition(.numericText())
                    Spacer()
                    if let quote {
                        Text(PriceFormat.percent(quote.changePct))
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8).padding(.vertical, 3)
                            .background(trend, in: Capsule())
                    }
                }
                Sparkline(values: quote?.spark ?? [], color: trend, lineWidth: 2)
                    .frame(height: 50)
                    .padding(.top, 4)
                QuoteFreshness(config: config, quote: quote, source: "Sesión de hoy · Yahoo Finance")
            }
            Divider()
            HStack(spacing: 8) {
                currencyPicker($config.fxBase)
                Button {
                    let base = config.fxBase
                    config.fxBase = config.fxQuote
                    config.fxQuote = base
                } label: {
                    Image(systemName: "arrow.left.arrow.right")
                }
                .help("Invertir")
                currencyPicker($config.fxQuote)
            }
            .controlSize(.small)
            HStack(spacing: 8) {
                TextField("Cantidad", text: $amount)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 90)
                Text(config.fxBase).foregroundStyle(.secondary)
                Image(systemName: "equal").foregroundStyle(.tertiary)
                Text(converted(quote)).fontWeight(.semibold).monospacedDigit()
                Spacer(minLength: 0)
            }
            DetailNote("Tipo de cambio de mercado · Yahoo Finance. Tu banco puede aplicar otro.")
        }
        .widgetPolling(market.polling, key: Market.key(for: config))
    }

    private func currencyPicker(_ selection: Binding<String>) -> some View {
        Picker("", selection: selection) {
            ForEach(Market.currencies, id: \.code) { Text("\($0.code) · \($0.name)").tag($0.code) }
        }
        .labelsHidden()
        .frame(maxWidth: .infinity)
    }

    private func converted(_ quote: Quote?) -> String {
        guard let quote, let value = Double(amount.replacingOccurrences(of: ",", with: ".")) else { return "—" }
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 2
        formatter.minimumFractionDigits = 2
        return (formatter.string(from: NSNumber(value: value * quote.price)) ?? "—") + " " + config.fxQuote
    }
}

// MARK: - Uso de Claude

struct ClaudeDetail: View {
    @Binding var config: WidgetConfig
    @ObservedObject private var usage = ClaudeUsage.shared

    private let accent = Color(red: 0.85, green: 0.47, blue: 0.34)

    var body: some View {
        let s = usage.summary
        VStack(alignment: .leading, spacing: 12) {
            if !s.available {
                Label(usage.loading ? "Leyendo el historial de Claude Code…" : "No se ha encontrado Claude Code en este Mac.", systemImage: "sparkle")
                    .foregroundStyle(.secondary)
                DetailNote("Este widget lee los registros locales de Claude Code (~/.claude). Instálalo y úsalo para ver aquí tu consumo.")
            } else {
                TimelineView(.everyMinute) { timeline in
                    window(s, now: timeline.date)
                }
                Divider()
                VStack(spacing: 5) {
                    DetailRow(title: "Hoy", value: "\(ClaudeUsage.tokens(s.todayTokens)) · ≈ \(ClaudeUsage.cost(s.todayCost))", symbol: "sun.max", tint: accent)
                    DetailRow(title: "Últimos 7 días", value: "\(ClaudeUsage.tokens(s.weekTokens)) · ≈ \(ClaudeUsage.cost(s.weekCost))", symbol: "calendar", tint: accent)
                    if !s.topModel.isEmpty {
                        DetailRow(title: "Modelo más usado", value: ClaudeUsage.modelName(s.topModel), symbol: "cpu", tint: accent)
                    }
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text("Últimas 24 horas").font(.caption).foregroundStyle(.secondary)
                    Sparkline(values: s.hourly, color: accent, lineWidth: 1.8).frame(height: 40)
                }
                Divider()
                HStack {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Tope por ventana")
                        Text(config.claudeLimit > 0 ? "\(Int(config.claudeLimit)) M de tokens" : "Sin tope: se muestra el tiempo")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Stepper("", value: $config.claudeLimit, in: 0...2000, step: config.claudeLimit >= 100 ? 25 : 5).labelsHidden()
                }
                .controlSize(.small)
                DetailNote("Calculado en tu Mac con los registros de Claude Code; no se envía nada. Anthropic no publica tu cuota restante, así que el tope lo eliges tú. El coste es el equivalente a precios de API, no tu factura.")
            }
        }
        .widgetPolling(usage.polling, key: .claude)
    }

    @ViewBuilder
    private func window(_ s: ClaudeUsage.Summary, now: Date) -> some View {
        let active = s.windowEnd.map { $0 > now } ?? false
        let limit = Int(config.claudeLimit * 1_000_000)
        VStack(alignment: .leading, spacing: 6) {
            Text(active ? "Ventana de 5 horas en curso" : "Sin ventana activa").foregroundStyle(.secondary)
            if active, let end = s.windowEnd {
                let remaining = end.timeIntervalSince(now)
                let fraction = limit > 0 ? Double(s.windowTokens) / Double(limit) : 1 - remaining / (5 * 3600)
                HStack(alignment: .firstTextBaseline) {
                    Text(ClaudeUsage.tokens(s.windowTokens))
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                    Text("tokens").foregroundStyle(.secondary)
                    Spacer()
                    if limit > 0 {
                        Text("\(max(0, 100 - Int(fraction * 100))) % libre")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8).padding(.vertical, 3)
                            .background(fraction > 0.85 ? Color.red : accent, in: Capsule())
                    }
                }
                ProgressView(value: min(max(fraction, 0), 1)).tint(limit > 0 && fraction > 0.85 ? .red : accent)
                HStack {
                    Text("Se reinicia en \(ClaudeUsage.duration(remaining)) (\(Dates.string(end, "H:mm")))")
                    Spacer()
                    Text("\(s.windowMessages) respuestas")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            } else {
                Text("Listo")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                Text("La próxima ventana empieza con tu primer mensaje.").font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}

// MARK: - Red, disco, sonido, cafeína

struct NetworkDetail: View {
    @ObservedObject private var stats = SystemStats.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 18) {
                speed("Descarga", stats.download, "arrow.down.circle.fill", .cyan)
                speed("Subida", stats.upload, "arrow.up.circle.fill", .orange)
            }
            Sparkline(values: stats.downloadHistory.count > 1 ? stats.downloadHistory : [0, 0], color: .cyan, lineWidth: 1.8)
                .frame(height: 46)
            DetailNote("Velocidad de descarga del último minuto, sumando Wi-Fi y Ethernet.")
            Button("Ajustes de red") { SystemPanes.open("x-apple.systempreferences:com.apple.Network-Settings.extension") }
                .controlSize(.small)
        }
        .widgetPolling(stats.polling, key: .network)
    }

    private func speed(_ title: String, _ value: Double, _ symbol: String, _ color: Color) -> some View {
        HStack(spacing: 8) {
            Image(systemName: symbol).font(.system(size: 22)).foregroundStyle(color)
            VStack(alignment: .leading, spacing: 0) {
                Text(title).font(.caption).foregroundStyle(.secondary)
                Text(SystemStats.speed(value)).font(.system(size: 16, weight: .semibold, design: .rounded)).monospacedDigit()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct DiskDetail: View {
    @ObservedObject private var stats = SystemStats.shared

    var body: some View {
        let used = stats.diskTotal > 0 ? 1 - stats.diskFree / stats.diskTotal : 0
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("\(Int(stats.diskFree)) GB").font(.system(size: 32, weight: .bold, design: .rounded))
                Text("libres").foregroundStyle(.secondary)
                Spacer()
                Text("\(Int((used * 100).rounded())) % usado").foregroundStyle(.secondary)
            }
            ProgressView(value: used).tint(used > 0.9 ? .red : (used > 0.75 ? .yellow : .blue))
            DetailRow(title: "Capacidad", value: "\(Int(stats.diskTotal)) GB", symbol: "internaldrive")
            DetailRow(title: "En uso", value: "\(Int(stats.diskTotal - stats.diskFree)) GB", symbol: "chart.pie")
            Button("Gestionar almacenamiento") { SystemPanes.open("x-apple.systempreferences:com.apple.settings.Storage") }
                .controlSize(.small)
        }
        .widgetPolling(stats.polling, key: .disk)
    }
}

struct VolumeDetail: View {
    @ObservedObject private var volume = VolumeControl.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Button { volume.toggleMute() } label: {
                    Image(systemName: volume.symbol)
                        .font(.system(size: 17, weight: .semibold))
                        .contentTransition(.symbolEffect(.replace))
                        .frame(width: 34, height: 34)
                        .background(.quaternary, in: Circle())
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .help(volume.muted ? "Activar sonido" : "Silenciar")
                Slider(value: Binding(get: { volume.muted ? 0 : volume.level }, set: { volume.setLevel($0) }), in: 0...1)
                    .disabled(!volume.adjustable)
                Text("\(Int((volume.level * 100).rounded())) %")
                    .monospacedDigit().foregroundStyle(.secondary).frame(width: 42, alignment: .trailing)
            }
            if !volume.deviceName.isEmpty {
                DetailRow(title: "Salida", value: volume.deviceName, symbol: "hifispeaker")
            }
            if !volume.adjustable {
                DetailNote("Esta salida de audio no permite ajustar el volumen desde el Mac.")
            }
            Button("Ajustes de sonido") { SystemPanes.open("x-apple.systempreferences:com.apple.Sound-Settings.extension") }
                .controlSize(.small)
        }
        .widgetPolling(volume.polling, key: .volume)
    }
}

struct CaffeineDetail: View {
    @ObservedObject private var caffeine = Caffeine.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Toggle(isOn: Binding(get: { caffeine.active }, set: { _ in caffeine.toggle() })) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Mantener el Mac despierto").fontWeight(.medium)
                    Text(caffeine.active ? "La pantalla no se apagará sola." : "El Mac reposa como siempre.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            .toggleStyle(.switch)
            DetailNote("Un clic en el widget lo activa o desactiva. Ideal para presentaciones, descargas largas o mientras trabaja un agente. Se desactiva al salir de myDock.")
        }
    }
}

// MARK: - Nota

struct NoteDetail: View {
    @Binding var config: WidgetConfig

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            TextEditor(text: $config.noteText)
                .font(.system(size: 14))
                .scrollContentBackground(.hidden)
                .padding(8)
                .frame(height: 120)
                .background(.quaternary.opacity(0.6), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                .overlay(alignment: .topLeading) {
                    if config.noteText.isEmpty {
                        Text("Recordatorio, idea, teléfono…")
                            .foregroundStyle(.tertiary)
                            .padding(.horizontal, 13).padding(.vertical, 8)
                            .allowsHitTesting(false)
                    }
                }
            HStack {
                SwatchRow(colors: NoteColors.all.map { ($0.id, $0.colors[1]) }, selection: $config.noteColor)
                Spacer()
                Button {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(config.noteText, forType: .string)
                } label: {
                    Image(systemName: "doc.on.doc")
                }
                .buttonStyle(.borderless)
                .help("Copiar nota")
                .disabled(config.noteText.isEmpty)
            }
        }
    }
}

// MARK: - Portapapeles

struct ClipboardDetail: View {
    @ObservedObject private var history = ClipboardHistory.shared
    @State private var copied: UUID?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if history.clips.isEmpty {
                Text("Todavía no has copiado nada. Lo que copies irá apareciendo aquí.")
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                ScrollView {
                    VStack(spacing: 4) {
                        ForEach(history.clips) { clip in
                            ClipRow(clip: clip, copied: copied == clip.id) {
                                history.copy(clip)
                                copied = history.clips.first?.id
                                Task {
                                    try? await Task.sleep(for: .milliseconds(450))
                                    PopoverPresenter.shared.close()
                                }
                            } remove: {
                                withAnimation(.dockSnappy) { history.remove(clip) }
                            }
                        }
                    }
                }
                .frame(maxHeight: 250)
                HStack {
                    Text("\(history.clips.count) elementos").font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Button("Borrar todo") { withAnimation(.dockSnappy) { history.clear() } }
                        .controlSize(.small)
                }
            }
            DetailNote("Pulsa un elemento para copiarlo de nuevo. El historial vive solo en memoria: no se guarda en disco y se ignoran las contraseñas de los gestores.")
        }
        .widgetPolling(history.polling, key: .clipboard)
    }
}

private struct ClipRow: View {
    let clip: ClipboardHistory.Clip
    let copied: Bool
    let action: () -> Void
    let remove: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: copied ? "checkmark.circle.fill" : icon)
                    .foregroundStyle(copied ? .green : .secondary)
                    .frame(width: 16)
                Text(clip.text.replacingOccurrences(of: "\n", with: " ⏎ "))
                    .lineLimit(2)
                    .font(.system(size: 12))
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 4)
                if hovering {
                    Button(action: remove) { Image(systemName: "xmark.circle.fill").foregroundStyle(.tertiary) }
                        .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(hovering ? AnyShapeStyle(.quaternary) : AnyShapeStyle(.quaternary.opacity(0.4)), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
    }

    private var icon: String {
        let text = clip.text.lowercased()
        if text.hasPrefix("http://") || text.hasPrefix("https://") { return "link" }
        if text.contains("@"), !text.contains(" ") { return "envelope" }
        return "text.alignleft"
    }
}

// MARK: - Acción rápida

struct ShortcutDetail: View {
    @Binding var config: WidgetConfig
    let itemID: UUID
    @ObservedObject private var actions = QuickActions.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            Picker("", selection: $config.actionKind) {
                Text("Atajo").tag("shortcut")
                Text("Web").tag("url")
                Text("Archivo o app").tag("path")
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .onChange(of: config.actionKind) { _, _ in config.actionValue = "" }

            switch config.actionKind {
            case "shortcut":
                if actions.shortcuts.isEmpty {
                    Text("No tienes atajos todavía. Crea uno en la app Atajos y aparecerá aquí.")
                        .font(.callout).foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Button("Abrir Atajos") { SystemPanes.openApp("/System/Applications/Shortcuts.app") }
                        .controlSize(.small)
                } else {
                    Picker("Atajo", selection: $config.actionValue) {
                        Text("Elegir…").tag("")
                        ForEach(actions.shortcuts, id: \.self) { Text($0).tag($0) }
                    }
                    .controlSize(.small)
                }
            case "path":
                HStack {
                    Text(config.actionValue.isEmpty ? "Nada elegido" : (config.actionValue as NSString).lastPathComponent)
                        .foregroundStyle(config.actionValue.isEmpty ? .secondary : .primary)
                        .lineLimit(1).truncationMode(.middle)
                    Spacer()
                    Button("Elegir…") {
                        let id = itemID
                        SystemPanes.choose(types: nil, directories: true) { url in
                            DockStore.shared.updateWidget(id) { $0.actionValue = url.path }
                        }
                    }
                    .controlSize(.small)
                }
            default:
                DetailField(placeholder: "ejemplo.com o una dirección completa", text: $config.actionValue, symbol: "globe")
            }

            DetailField(placeholder: "Nombre (opcional)", text: $config.actionLabel, symbol: "textformat")

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 8), spacing: 4) {
                ForEach(QuickActions.symbols, id: \.self) { symbol in
                    Button { config.actionSymbol = symbol } label: {
                        Image(systemName: symbol)
                            .font(.system(size: 13, weight: .semibold))
                            .frame(maxWidth: .infinity, minHeight: 26)
                            .foregroundStyle(config.actionSymbol == symbol ? .white : .primary)
                            .background(
                                config.actionSymbol == symbol ? AnyShapeStyle(QuickActions.color(config.actionColor)) : AnyShapeStyle(.quaternary.opacity(0.6)),
                                in: RoundedRectangle(cornerRadius: 6, style: .continuous)
                            )
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            SwatchRow(colors: QuickActions.colors.map { ($0.id, $0.color) }, selection: $config.actionColor)
            HStack(alignment: .top) {
                DetailNote("Un clic en el widget ejecuta la acción. Para volver aquí: clic derecho → Configurar…")
                Spacer(minLength: 8)
                Button("Probar") { actions.run(config, id: itemID) }
                    .controlSize(.small)
                    .fixedSize()
                    .disabled(config.actionValue.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .onAppear { actions.loadShortcuts() }
    }
}

// MARK: - Foto

struct PhotoDetail: View {
    @Binding var config: WidgetConfig
    let itemID: UUID

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            PhotoPreview(path: config.photoPath) {
                ZStack {
                    Rectangle().fill(.quaternary)
                    Image(systemName: "photo").font(.system(size: 30)).foregroundStyle(.tertiary)
                }
            }
            .frame(height: 140)
            .frame(maxWidth: .infinity)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            HStack {
                Button(config.photoPath.isEmpty ? "Elegir foto…" : "Cambiar foto…") {
                    let id = itemID
                    SystemPanes.choose(types: [.image]) { url in
                        guard let stored = PhotoCache.store(url) else { return }
                        DockStore.shared.updateWidget(id) { $0.photoPath = stored }
                    }
                }
                if !config.photoPath.isEmpty {
                    Button("Quitar") {
                        try? FileManager.default.removeItem(atPath: config.photoPath)
                        config.photoPath = ""
                    }
                }
            }
            .controlSize(.small)
            DetailNote("myDock guarda su propia copia, así que puedes mover o borrar el original.")
        }
    }
}
