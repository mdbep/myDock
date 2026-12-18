import AppKit
import AudioToolbox
import CoreAudio
import EventKit
import IOKit.pwr_mgt
import SwiftUI

// MARK: - Sonido

/// Volumen y silencio de la salida de audio por defecto.
@MainActor
final class VolumeControl: ObservableObject {
    static let shared = VolumeControl()

    @Published private(set) var level = 0.0      // 0...1
    @Published private(set) var muted = false
    @Published private(set) var deviceName = ""
    /// Algunas salidas (HDMI, ciertos monitores) no dejan cambiar el volumen.
    @Published private(set) var adjustable = true

    lazy var polling = WidgetPolling<WidgetKind>(interval: 1.5) { [weak self] _ in self?.refresh() }

    private func address(_ selector: AudioObjectPropertySelector, output: Bool = true) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(
            mSelector: selector,
            mScope: output ? kAudioDevicePropertyScopeOutput : kAudioObjectPropertyScopeGlobal,
            mElement: kAudioObjectPropertyElementMain
        )
    }

    private var device: AudioDeviceID? {
        var id = AudioDeviceID(0)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        var addr = address(kAudioHardwarePropertyDefaultOutputDevice, output: false)
        let status = AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &size, &id)
        return status == noErr && id != 0 ? id : nil
    }

    func refresh() {
        guard let device else {
            if adjustable { adjustable = false }
            return
        }
        var volume = Float32(0)
        var size = UInt32(MemoryLayout<Float32>.size)
        var addr = address(kAudioHardwareServiceDeviceProperty_VirtualMainVolume)
        let canRead = AudioObjectHasProperty(device, &addr)
            && AudioObjectGetPropertyData(device, &addr, 0, nil, &size, &volume) == noErr
        if adjustable != canRead { adjustable = canRead }
        if canRead, abs(Double(volume) - level) > 0.004 { level = Double(volume) }

        var mute = UInt32(0)
        size = UInt32(MemoryLayout<UInt32>.size)
        addr = address(kAudioDevicePropertyMute)
        if AudioObjectHasProperty(device, &addr), AudioObjectGetPropertyData(device, &addr, 0, nil, &size, &mute) == noErr {
            if muted != (mute != 0) { muted = mute != 0 }
        }

        var name: Unmanaged<CFString>?
        size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        addr = address(kAudioObjectPropertyName, output: false)
        if AudioObjectGetPropertyData(device, &addr, 0, nil, &size, &name) == noErr, let name {
            let string = name.takeRetainedValue() as String
            if deviceName != string { deviceName = string }
        }
    }

    func setLevel(_ value: Double) {
        guard let device else { return }
        var volume = Float32(min(max(value, 0), 1))
        var addr = address(kAudioHardwareServiceDeviceProperty_VirtualMainVolume)
        if AudioObjectSetPropertyData(device, &addr, 0, nil, UInt32(MemoryLayout<Float32>.size), &volume) == noErr {
            level = Double(volume)
            if muted, volume > 0 { setMuted(false) }
        }
    }

    func setMuted(_ value: Bool) {
        guard let device else { return }
        var mute: UInt32 = value ? 1 : 0
        var addr = address(kAudioDevicePropertyMute)
        if AudioObjectSetPropertyData(device, &addr, 0, nil, UInt32(MemoryLayout<UInt32>.size), &mute) == noErr {
            muted = value
        }
    }

    func toggleMute() { setMuted(!muted) }

    var symbol: String {
        if muted || level < 0.005 { return "speaker.slash.fill" }
        return level < 0.34 ? "speaker.wave.1.fill" : (level < 0.67 ? "speaker.wave.2.fill" : "speaker.wave.3.fill")
    }
}

// MARK: - Cafeína

/// Mantiene el Mac despierto mientras está activa.
@MainActor
final class Caffeine: ObservableObject {
    static let shared = Caffeine()

    @Published private(set) var active = false
    @Published private(set) var since: Date?
    private var assertion = IOPMAssertionID(0)

    func toggle() { active ? stop() : start() }

    func start() {
        guard !active else { return }
        var id = IOPMAssertionID(0)
        let result = IOPMAssertionCreateWithName(
            kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString,
            IOPMAssertionLevel(kIOPMAssertionLevelOn),
            "myDock: Cafeína activada" as CFString, &id
        )
        guard result == kIOReturnSuccess else { return }
        assertion = id
        active = true
        since = Date()
    }

    func stop() {
        guard active else { return }
        IOPMAssertionRelease(assertion)
        assertion = 0
        active = false
        since = nil
    }
}

// MARK: - Portapapeles

/// Historial en memoria de los últimos textos copiados. No se guarda en disco.
@MainActor
final class ClipboardHistory: ObservableObject {
    static let shared = ClipboardHistory()

    struct Clip: Identifiable, Equatable {
        let id = UUID()
        var text: String
        var date = Date()
    }

    @Published private(set) var clips: [Clip] = []
    private var lastChange: Int?
    private let limit = 30

    lazy var polling = WidgetPolling<WidgetKind>(interval: 0.8) { [weak self] _ in self?.poll() }

    private func poll() {
        let board = NSPasteboard.general
        guard board.changeCount != lastChange else { return }
        lastChange = board.changeCount
        capture()
    }

    private func capture() {
        let board = NSPasteboard.general
        // Los gestores de contraseñas marcan así lo que no debe guardarse.
        let secret = ["org.nspasteboard.ConcealedType", "org.nspasteboard.TransientType", "com.agilebits.onepassword"]
        if let types = board.types, types.contains(where: { secret.contains($0.rawValue) }) { return }
        guard let text = board.string(forType: .string)?.trimmingCharacters(in: .whitespacesAndNewlines),
              !text.isEmpty else { return }
        let clipped = String(text.prefix(4000))
        clips.removeAll { $0.text == clipped }
        clips.insert(Clip(text: clipped), at: 0)
        if clips.count > limit { clips.removeLast(clips.count - limit) }
    }

    func copy(_ clip: Clip) {
        let board = NSPasteboard.general
        board.clearContents()
        board.setString(clip.text, forType: .string)
        lastChange = board.changeCount
        clips.removeAll { $0.id == clip.id }
        clips.insert(Clip(text: clip.text), at: 0)
    }

    func remove(_ clip: Clip) { clips.removeAll { $0.id == clip.id } }
    func clear() { clips.removeAll() }
}

// MARK: - Temporizador

/// Un temporizador por widget. Sobrevive mientras la app esté abierta.
@MainActor
final class TimerCenter: ObservableObject {
    static let shared = TimerCenter()

    struct State: Equatable {
        var duration: TimeInterval
        /// Si está en marcha, cuándo termina.
        var end: Date?
        /// Si está en pausa, lo que queda.
        var remaining: TimeInterval
        var finished = false

        var isRunning: Bool { end != nil }

        func left(at date: Date) -> TimeInterval {
            if let end { return max(0, end.timeIntervalSince(date)) }
            return remaining
        }

        func progress(at date: Date) -> Double {
            duration > 0 ? 1 - left(at: date) / duration : 0
        }
    }

    @Published private(set) var states: [UUID: State] = [:]
    private var alarms: [UUID: Timer] = [:]

    func state(for id: UUID?, minutes: Int) -> State {
        let duration = TimeInterval(max(minutes, 1) * 60)
        guard let id, let state = states[id] else { return State(duration: duration, remaining: duration) }
        return state
    }

    func toggle(_ id: UUID, minutes: Int) {
        var state = state(for: id, minutes: minutes)
        if state.isRunning {
            state.remaining = state.left(at: Date())
            state.end = nil
            alarms[id]?.invalidate()
            alarms[id] = nil
        } else {
            if state.finished || state.remaining <= 0 {
                state = State(duration: TimeInterval(max(minutes, 1) * 60), remaining: TimeInterval(max(minutes, 1) * 60))
            }
            state.end = Date().addingTimeInterval(state.remaining)
            schedule(id, at: state.end!)
        }
        states[id] = state
        Debug.log("timer-toggle running=\(state.isRunning)")
    }

    func reset(_ id: UUID, minutes: Int) {
        alarms[id]?.invalidate()
        alarms[id] = nil
        let duration = TimeInterval(max(minutes, 1) * 60)
        states[id] = State(duration: duration, remaining: duration)
    }

    private func schedule(_ id: UUID, at date: Date) {
        alarms[id]?.invalidate()
        let timer = Timer(fire: date, interval: 0, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.finish(id) }
        }
        RunLoop.main.add(timer, forMode: .common)
        alarms[id] = timer
    }

    private func finish(_ id: UUID) {
        guard var state = states[id] else { return }
        state.end = nil
        state.remaining = 0
        state.finished = true
        states[id] = state
        alarms[id] = nil
        NSSound(named: "Glass")?.play()
        NSApp.requestUserAttention(.informationalRequest)
    }

    static func format(_ seconds: TimeInterval) -> String {
        let total = Int(seconds.rounded(.up))
        return total >= 3600
            ? String(format: "%d:%02d:%02d", total / 3600, (total % 3600) / 60, total % 60)
            : String(format: "%d:%02d", total / 60, total % 60)
    }
}

// MARK: - Agenda

struct AgendaEvent: Identifiable, Equatable {
    var id: String
    var title: String
    var start: Date
    var end: Date
    var allDay: Bool
    var color: Color
    var location: String
}

/// Próximos eventos del calendario del sistema (EventKit).
@MainActor
final class Agenda: ObservableObject {
    static let shared = Agenda()

    enum Access { case unknown, granted, denied }

    @Published private(set) var access = Access.unknown
    @Published private(set) var events: [AgendaEvent] = []

    private let store = EKEventStore()
    private var observer: NSObjectProtocol?

    lazy var polling = WidgetPolling<WidgetKind>(interval: 120, onStop: { [weak self] in
        if let observer = self?.observer { NotificationCenter.default.removeObserver(observer) }
        self?.observer = nil
    }) { [weak self] _ in
        guard let self else { return }
        if self.observer == nil {
            self.observer = NotificationCenter.default.addObserver(forName: .EKEventStoreChanged, object: self.store, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.refresh() }
            }
        }
        self.refresh()
    }

    private func updateAccess() {
        let new: Access = switch EKEventStore.authorizationStatus(for: .event) {
        case .fullAccess: .granted
        case .notDetermined: .unknown
        default: .denied
        }
        if new != access { access = new }
    }

    func requestAccess() {
        store.requestFullAccessToEvents { [weak self] _, _ in
            Task { @MainActor in
                self?.updateAccess()
                self?.refresh()
            }
        }
    }

    func refresh() {
        updateAccess()
        guard access == .granted else {
            if !events.isEmpty { events = [] }
            return
        }
        let now = Date()
        let predicate = store.predicateForEvents(withStart: now.addingTimeInterval(-3600 * 12), end: now.addingTimeInterval(3600 * 24 * 14), calendars: nil)
        let list = store.events(matching: predicate)
            .filter { $0.endDate > now }
            .sorted { $0.startDate < $1.startDate }
            .prefix(12)
            .map { event in
                AgendaEvent(
                    id: (event.eventIdentifier ?? UUID().uuidString) + "\(event.startDate.timeIntervalSince1970)",
                    title: event.title ?? "Sin título", start: event.startDate, end: event.endDate,
                    allDay: event.isAllDay, color: Color(nsColor: event.calendar.color),
                    location: event.location ?? ""
                )
            }
        if list != events { events = Array(list) }
    }

    /// "Ahora", "En 25 min", "14:30", "Mañana 9:00", "Vie 10:00".
    static func when(_ event: AgendaEvent, now: Date = Date()) -> String {
        let calendar = Calendar.current
        if event.allDay {
            if calendar.isDateInToday(event.start) || event.start < now { return "Hoy" }
            if calendar.isDateInTomorrow(event.start) { return "Mañana" }
            return Dates.string(event.start, "EEE d").replacingOccurrences(of: ".", with: "").capitalized
        }
        if event.start <= now { return "Ahora" }
        let minutes = Int(event.start.timeIntervalSince(now) / 60)
        if minutes < 60 { return "En \(max(minutes, 1)) min" }
        let time = Dates.string(event.start, "H:mm")
        if calendar.isDateInToday(event.start) { return time }
        if calendar.isDateInTomorrow(event.start) { return "Mañana \(time)" }
        return Dates.string(event.start, "EEE").replacingOccurrences(of: ".", with: "").capitalized + " " + time
    }
}

// MARK: - Atajos

/// Lista y ejecuta atajos de la app Atajos, o abre una web / carpeta / app.
@MainActor
final class QuickActions: ObservableObject {
    static let shared = QuickActions()

    @Published private(set) var shortcuts: [String] = []
    @Published private(set) var running: Set<UUID> = []
    private var loaded = false

    func loadShortcuts() {
        guard !loaded else { return }
        loaded = true
        Task.detached {
            let output = Self.shell("/usr/bin/shortcuts", ["list"])
            let names = output.split(separator: "\n").map(String.init).filter { !$0.isEmpty }.sorted {
                $0.localizedStandardCompare($1) == .orderedAscending
            }
            await MainActor.run { self.shortcuts = names }
        }
    }

    nonisolated static func shell(_ path: String, _ arguments: [String]) -> String {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: path)
        task.arguments = arguments
        let pipe = Pipe()
        task.standardOutput = pipe
        task.standardError = FileHandle.nullDevice
        guard (try? task.run()) != nil else { return "" }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        task.waitUntilExit()
        return String(data: data, encoding: .utf8) ?? ""
    }

    /// Devuelve `false` si la acción no está configurada.
    @discardableResult
    func run(_ config: WidgetConfig, id: UUID?) -> Bool {
        let value = config.actionValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return false }
        switch config.actionKind {
        case "shortcut":
            let token = id ?? UUID()
            running.insert(token)
            Task.detached {
                _ = Self.shell("/usr/bin/shortcuts", ["run", value])
                await MainActor.run { _ = self.running.remove(token) }
            }
        case "path":
            NSWorkspace.shared.open(URL(fileURLWithPath: (value as NSString).expandingTildeInPath))
        default:
            let string = value.contains("://") || value.hasPrefix("mailto:") ? value : "https://\(value)"
            guard let url = URL(string: string) else { return false }
            NSWorkspace.shared.open(url)
        }
        return true
    }

    static let colors: [(id: String, color: Color)] = [
        ("blue", Color(red: 0.2, green: 0.5, blue: 1.0)), ("purple", Color(red: 0.6, green: 0.35, blue: 0.95)),
        ("pink", Color(red: 1.0, green: 0.3, blue: 0.55)), ("red", Color(red: 1.0, green: 0.27, blue: 0.23)),
        ("orange", Color(red: 1.0, green: 0.58, blue: 0.1)), ("green", Color(red: 0.2, green: 0.78, blue: 0.4)),
        ("teal", Color(red: 0.15, green: 0.7, blue: 0.75)), ("graphite", Color(white: 0.3)),
    ]

    static func color(_ id: String) -> Color {
        colors.first { $0.id == id }?.color ?? colors[0].color
    }

    static let symbols = [
        "bolt.fill", "star.fill", "heart.fill", "house.fill", "globe", "link", "envelope.fill", "message.fill",
        "folder.fill", "doc.fill", "terminal.fill", "gearshape.fill", "camera.fill", "play.fill", "cart.fill",
        "lightbulb.fill", "moon.fill", "paperplane.fill", "magnifyingglass", "lock.fill", "wand.and.stars", "flame.fill",
        "book.fill", "briefcase.fill",
    ]
}

// MARK: - Globos de aviso

/// Los globos rojos de las apps (mensajes sin leer, etc.), leídos de LaunchServices.
@MainActor
final class AppBadges: ObservableObject {
    static let shared = AppBadges()

    @Published private(set) var labels: [String: String] = [:]   // bundle id → texto del globo
    private var timer: Timer?

    private typealias CreateASN = @convention(c) (CFAllocator?, pid_t) -> Unmanaged<CFTypeRef>?
    private typealias CopyItem = @convention(c) (Int32, CFTypeRef, CFString) -> Unmanaged<CFTypeRef>?

    /// LaunchServices no ofrece esto en su API pública; si algún día desaparece, simplemente no hay globos.
    private static let functions: (create: CreateASN, copy: CopyItem)? = {
        guard let handle = dlopen("/System/Library/Frameworks/CoreServices.framework/CoreServices", RTLD_LAZY),
              let create = dlsym(handle, "_LSASNCreateWithPid"),
              let copy = dlsym(handle, "_LSCopyApplicationInformationItem") else { return nil }
        return (unsafeBitCast(create, to: CreateASN.self), unsafeBitCast(copy, to: CopyItem.self))
    }()

    func start() {
        guard timer == nil, Self.functions != nil else { return }
        refresh()
        let timer = Timer(timeInterval: 2.5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
        timer.tolerance = 0.5
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        if !labels.isEmpty { labels = [:] }
    }

    private func refresh() {
        guard let functions = Self.functions else { return }
        var found: [String: String] = [:]
        for app in NSWorkspace.shared.runningApplications where app.activationPolicy == .regular {
            guard let id = app.bundleIdentifier,
                  let asn = functions.create(nil, app.processIdentifier)?.takeRetainedValue(),
                  let info = functions.copy(-2, asn, "StatusLabel" as CFString)?.takeRetainedValue() as? [String: Any],
                  let label = info["label"] as? String, !label.isEmpty else { continue }
            found[id] = label
        }
        if found != labels { withAnimation(.dockSnappy) { labels = found } }
    }

    func label(for url: URL) -> String? {
        guard !labels.isEmpty, let id = AppCatalog.bundleID(for: url) else { return nil }
        return labels[id]
    }
}
