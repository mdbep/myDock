import Foundation
import SwiftUI

/// Consumo de Claude Code, calculado en local a partir de sus transcripciones
/// (`~/.claude/projects`). No usa la red ni credenciales: solo suma los tokens
/// que cada respuesta declara. Las ventanas de 5 horas se reconstruyen igual que
/// lo hace Claude Code: la ventana empieza en la hora en punto del primer mensaje.
@MainActor
final class ClaudeUsage: ObservableObject {
    static let shared = ClaudeUsage()

    struct Summary: Equatable {
        var available = false
        /// Ventana de 5 h en curso (nil si no hay actividad reciente).
        var windowStart: Date?
        var windowEnd: Date?
        var windowTokens = 0
        var windowCost = 0.0
        var windowMessages = 0
        var todayTokens = 0
        var todayCost = 0.0
        var weekTokens = 0
        var weekCost = 0.0
        var lastActivity: Date?
        var topModel = ""
        /// Tokens por hora de las últimas 24 h, para la gráfica.
        var hourly: [Double] = []
    }

    @Published private(set) var summary = Summary()
    @Published private(set) var loading = false

    private var busy = false
    lazy var polling = WidgetPolling<WidgetKind>(interval: 60) { [weak self] _ in self?.refresh() }

    func refresh() {
        guard !busy else { return }
        busy = true
        if !summary.available { loading = true }
        Task.detached(priority: .utility) {
            let started = Date()
            let result = await ClaudeUsageReader.shared.summarize()
            let line = "claude-usage \(String(format: "%.1f", Date().timeIntervalSince(started))) s · ventana \(result.windowTokens) · hoy \(result.todayTokens) · semana \(result.weekTokens) · mensajes \(result.windowMessages)"
            await MainActor.run {
                Debug.log(line)
                if self.summary != result { self.summary = result }
                self.loading = false
                self.busy = false
            }
        }
    }

    // MARK: Formato

    static func tokens(_ value: Int) -> String {
        let v = Double(value)
        switch v {
        case 1_000_000_000...: return String(format: "%.1f B", v / 1_000_000_000).replacingOccurrences(of: ".", with: ",")
        case 1_000_000...: return String(format: v >= 10_000_000 ? "%.0f M" : "%.1f M", v / 1_000_000).replacingOccurrences(of: ".", with: ",")
        case 1_000...: return String(format: "%.0f k", v / 1_000)
        default: return "\(value)"
        }
    }

    static func cost(_ value: Double) -> String {
        String(format: value >= 100 ? "%.0f $" : "%.2f $", value).replacingOccurrences(of: ".", with: ",")
    }

    /// "2 h 14 min", "38 min".
    static func duration(_ seconds: TimeInterval) -> String {
        let minutes = max(0, Int(seconds / 60))
        return minutes >= 60 ? "\(minutes / 60) h \(minutes % 60) min" : "\(minutes) min"
    }

    static func short(_ seconds: TimeInterval) -> String {
        let minutes = max(0, Int(seconds / 60))
        return minutes >= 60 ? String(format: "%d:%02d", minutes / 60, minutes % 60) : "\(minutes)m"
    }

    static func modelName(_ id: String) -> String {
        let parts = id.replacingOccurrences(of: "claude-", with: "").split(separator: "-")
        guard let family = parts.first else { return id }
        let version = parts.dropFirst().prefix(2).filter { $0.count <= 2 && Int($0) != nil }.joined(separator: ".")
        return family.capitalized + (version.isEmpty ? "" : " " + version)
    }
}

/// Lee y cachea las transcripciones fuera del hilo principal.
actor ClaudeUsageReader {
    static let shared = ClaudeUsageReader()

    private struct Entry {
        var time: Date
        var tokens: Int      // entrada + salida + escritura de caché
        var cost: Double
        var model: String
        var key: String
    }

    private struct CachedFile {
        var modified: Date
        var size: Int
        var entries: [Entry]
    }

    private var cache: [String: CachedFile] = [:]
    private let window: TimeInterval = 5 * 3600

    private static let formatter: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

    /// Precio orientativo por millón de tokens (entrada, salida) según la familia del modelo.
    private static func price(_ model: String) -> (input: Double, output: Double) {
        let m = model.lowercased()
        if m.contains("fable") || m.contains("mythos") { return m.contains("5-2") ? (8, 40) : (10, 50) }
        if m.contains("opus") { return m.contains("5-5") ? (4, 20) : (5, 25) }
        if m.contains("sonnet") { return m.contains("sonnet-5") ? (2, 10) : (3, 15) }
        if m.contains("haiku") { return m.contains("haiku-5") ? (0.1, 0.5) : (1, 5) }
        return (3, 15)
    }

    func summarize() -> ClaudeUsage.Summary {
        let now = Date()
        let cutoff = now.addingTimeInterval(-8 * 24 * 3600)
        let home = FileManager.default.homeDirectoryForCurrentUser
        let roots = [home.appendingPathComponent(".claude/projects"), home.appendingPathComponent(".config/claude/projects")]

        var summary = ClaudeUsage.Summary()
        var live = Set<String>()
        var entries: [Entry] = []

        for root in roots {
            guard let walker = FileManager.default.enumerator(
                at: root, includingPropertiesForKeys: [.contentModificationDateKey, .fileSizeKey], options: [.skipsHiddenFiles]
            ) else { continue }
            summary.available = true
            for case let url as URL in walker where url.pathExtension == "jsonl" {
                guard let values = try? url.resourceValues(forKeys: [.contentModificationDateKey, .fileSizeKey]),
                      let modified = values.contentModificationDate, modified > cutoff else { continue }
                let size = values.fileSize ?? 0
                live.insert(url.path)
                if let cached = cache[url.path], cached.modified == modified, cached.size == size {
                    entries.append(contentsOf: cached.entries)
                } else {
                    let parsed = Self.parse(url, since: cutoff)
                    cache[url.path] = CachedFile(modified: modified, size: size, entries: parsed)
                    entries.append(contentsOf: parsed)
                }
            }
        }
        cache = cache.filter { live.contains($0.key) }
        guard !entries.isEmpty else { return summary }

        // Una misma respuesta puede aparecer en varios archivos (sesiones reanudadas).
        var seen = Set<String>()
        entries = entries.filter { seen.insert($0.key).inserted }.sorted { $0.time < $1.time }

        // Ventanas de 5 h.
        var start: Date?
        var last: Date?
        var windowEntries: [Entry] = []
        for entry in entries {
            if let s = start, let l = last, entry.time < s.addingTimeInterval(window), entry.time.timeIntervalSince(l) < window {
                windowEntries.append(entry)
            } else {
                start = Self.floorToHour(entry.time)
                windowEntries = [entry]
            }
            last = entry.time
        }
        if let start, now < start.addingTimeInterval(window) {
            summary.windowStart = start
            summary.windowEnd = start.addingTimeInterval(window)
            summary.windowTokens = windowEntries.reduce(0) { $0 + $1.tokens }
            summary.windowCost = windowEntries.reduce(0) { $0 + $1.cost }
            summary.windowMessages = windowEntries.count
        }

        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now)
        let week = now.addingTimeInterval(-7 * 24 * 3600)
        var models: [String: Int] = [:]
        var hourly = [Double](repeating: 0, count: 24)
        for entry in entries {
            if entry.time >= today {
                summary.todayTokens += entry.tokens
                summary.todayCost += entry.cost
            }
            if entry.time >= week {
                summary.weekTokens += entry.tokens
                summary.weekCost += entry.cost
                models[entry.model, default: 0] += entry.tokens
            }
            let hoursAgo = Int(now.timeIntervalSince(entry.time) / 3600)
            if hoursAgo >= 0 && hoursAgo < 24 { hourly[23 - hoursAgo] += Double(entry.tokens) }
        }
        summary.hourly = hourly
        summary.lastActivity = entries.last?.time
        summary.topModel = models.max { $0.value < $1.value }?.key ?? ""
        return summary
    }

    private static func floorToHour(_ date: Date) -> Date {
        Date(timeIntervalSince1970: (date.timeIntervalSince1970 / 3600).rounded(.down) * 3600)
    }

    private static func parse(_ url: URL, since cutoff: Date) -> [Entry] {
        guard let data = try? Data(contentsOf: url, options: .mappedIfSafe) else { return [] }
        let marker = Data("\"usage\"".utf8)
        var result: [Entry] = []
        data.withUnsafeBytes { (buffer: UnsafeRawBufferPointer) in
            guard let base = buffer.baseAddress else { return }
            var lineStart = 0
            let count = buffer.count
            while lineStart < count {
                let remaining = count - lineStart
                let newline = memchr(base + lineStart, 0x0A, remaining)
                let lineEnd = newline.map { base.distance(to: UnsafeRawPointer($0)) } ?? count
                if lineEnd > lineStart {
                    // Cada línea puede pesar megas (adjuntos): se libera al momento para no acumular memoria.
                    autoreleasepool {
                        let line = Data(bytesNoCopy: UnsafeMutableRawPointer(mutating: base + lineStart), count: lineEnd - lineStart, deallocator: .none)
                        if line.range(of: marker) != nil, let entry = entry(from: line, cutoff: cutoff) {
                            result.append(entry)
                        }
                    }
                }
                lineStart = lineEnd + 1
            }
        }
        return result
    }

    private static func entry(from line: Data, cutoff: Date) -> Entry? {
        guard let root = try? JSONSerialization.jsonObject(with: line) as? [String: Any],
              let message = root["message"] as? [String: Any],
              let usage = message["usage"] as? [String: Any],
              let stamp = root["timestamp"] as? String,
              let time = formatter.date(from: stamp), time > cutoff else { return nil }
        let model = message["model"] as? String ?? ""
        if model == "<synthetic>" { return nil }
        func number(_ key: String) -> Int { (usage[key] as? NSNumber)?.intValue ?? 0 }
        let input = number("input_tokens"), output = number("output_tokens")
        let write = number("cache_creation_input_tokens"), read = number("cache_read_input_tokens")
        guard input + output + write + read > 0 else { return nil }
        let p = price(model)
        let cost = (Double(input) * p.input + Double(output) * p.output
                    + Double(write) * p.input * 1.25 + Double(read) * p.input * 0.1) / 1_000_000
        let id = (message["id"] as? String ?? "") + "|" + (root["requestId"] as? String ?? stamp)
        return Entry(time: time, tokens: input + output + write, cost: cost, model: model, key: id)
    }
}
