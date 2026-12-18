import Foundation
import SwiftUI

struct WeatherInfo: Equatable {
    var temperature: Double
    var code: Int
    var isDay: Bool
    var high: Double
    var low: Double
    var days: [Day] = []

    struct Day: Equatable {
        var date: Date
        var code: Int
        var high: Double
        var low: Double
        var symbol: String { WeatherInfo.symbol(code: code, isDay: true) }
    }

    var symbol: String { Self.symbol(code: code, isDay: isDay) }

    static func symbol(code: Int, isDay: Bool) -> String {
        switch code {
        case 0: isDay ? "sun.max.fill" : "moon.stars.fill"
        case 1, 2: isDay ? "cloud.sun.fill" : "cloud.moon.fill"
        case 3: "cloud.fill"
        case 45, 48: "cloud.fog.fill"
        case 51...57: "cloud.drizzle.fill"
        case 61...67, 80...82: "cloud.rain.fill"
        case 71...77, 85, 86: "cloud.snow.fill"
        case 95...99: "cloud.bolt.rain.fill"
        default: "cloud.fill"
        }
    }

    var summary: String {
        switch code {
        case 0: "Despejado"
        case 1, 2: "Parcialmente nublado"
        case 3: "Nublado"
        case 45, 48: "Niebla"
        case 51...57: "Llovizna"
        case 61...67, 80...82: "Lluvia"
        case 71...77, 85, 86: "Nieve"
        case 95...99: "Tormenta"
        default: "—"
        }
    }
}

struct Place: Identifiable, Equatable {
    var id: String { "\(latitude),\(longitude)" }
    var name: String
    var region: String
    var latitude: Double
    var longitude: Double
}

/// Tiempo con Open-Meteo: gratuito, sin clave y sin pedir permiso de localización.
@MainActor
final class WeatherService: ObservableObject {
    static let shared = WeatherService()

    struct Location: Hashable {
        let latitude: Double
        let longitude: Double

        init?(_ config: WidgetConfig) {
            guard !config.city.isEmpty else { return nil }
            latitude = config.latitude
            longitude = config.longitude
        }
    }

    @Published private var data: [Location: WeatherInfo] = [:]
    @Published private(set) var defaultPlace: Place?
    private var loadingDefault = false
    private var resolving = Set<UUID>()
    private var inFlight = Set<Location>()

    private var fetchedAt: [Location: Date] = [:]
    lazy var polling = WidgetPolling<Location>(interval: 900, isFresh: { [weak self] location in
        guard let date = self?.fetchedAt[location] else { return false }
        return Date().timeIntervalSince(date) < 900
    }) { [weak self] locations in
        Task {
            for location in locations { await self?.fetch(location) }
        }
    }

    func info(for config: WidgetConfig) -> WeatherInfo? {
        Location(config).flatMap { data[$0] }
    }

    func loadDefaultPlace() {
        guard defaultPlace == nil, !loadingDefault else { return }
        loadingDefault = true
        Task { _ = await resolveDefaultPlace() }
    }

    private func resolveDefaultPlace() async -> Place {
        if let defaultPlace { return defaultPlace }
        let guess = TimeZone.current.identifier.split(separator: "/").last
            .map { $0.replacingOccurrences(of: "_", with: " ") } ?? "Madrid"
        let place = await search(guess).first
            ?? Place(name: "Madrid", region: "España", latitude: 40.4165, longitude: -3.7026)
        defaultPlace = place
        return place
    }

    /// Si el widget aún no tiene ciudad, se deduce de la zona horaria del Mac.
    func resolveDefaultCity(for itemID: UUID) {
        guard resolving.insert(itemID).inserted else { return }
        Task {
            let place = await resolveDefaultPlace()
            DockStore.shared.updateWidget(itemID) {
                guard $0.city.isEmpty else { return }
                $0.city = place.name
                $0.latitude = place.latitude
                $0.longitude = place.longitude
            }
        }
    }

    private func fetch(_ location: Location) async {
        guard inFlight.insert(location).inserted else { return }
        defer { inFlight.remove(location) }
        let lat = location.latitude, lon = location.longitude
        let string = "https://api.open-meteo.com/v1/forecast?latitude=\(lat)&longitude=\(lon)&current=temperature_2m,weather_code,is_day&daily=weather_code,temperature_2m_max,temperature_2m_min&timezone=auto&forecast_days=5"
        guard let url = URL(string: string),
              let (payload, _) = try? await URLSession.shared.data(from: url),
              let root = try? JSONSerialization.jsonObject(with: payload) as? [String: Any],
              let current = root["current"] as? [String: Any],
              let temperature = (current["temperature_2m"] as? NSNumber)?.doubleValue else { return }
        let daily = root["daily"] as? [String: Any]
        let high = ((daily?["temperature_2m_max"] as? [NSNumber])?.first)?.doubleValue ?? temperature
        let low = ((daily?["temperature_2m_min"] as? [NSNumber])?.first)?.doubleValue ?? temperature
        let forecast = WeatherInfo(
            temperature: temperature,
            code: (current["weather_code"] as? NSNumber)?.intValue ?? 0,
            isDay: ((current["is_day"] as? NSNumber)?.intValue ?? 1) == 1,
            high: high, low: low, days: Self.days(from: daily)
        )
        fetchedAt[location] = Date()
        if data[location] != forecast { data[location] = forecast }
    }

    private static func days(from daily: [String: Any]?) -> [WeatherInfo.Day] {
        guard let daily, let dates = daily["time"] as? [String],
              let highs = daily["temperature_2m_max"] as? [NSNumber],
              let lows = daily["temperature_2m_min"] as? [NSNumber] else { return [] }
        let codes = daily["weather_code"] as? [NSNumber] ?? []
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return dates.enumerated().compactMap { index, text in
            guard index < highs.count, index < lows.count, let date = formatter.date(from: text) else { return nil }
            return WeatherInfo.Day(
                date: date, code: index < codes.count ? codes[index].intValue : 0,
                high: highs[index].doubleValue, low: lows[index].doubleValue
            )
        }
    }

    func search(_ query: String) async -> [Place] {
        let q = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        guard let url = URL(string: "https://geocoding-api.open-meteo.com/v1/search?name=\(q)&count=6&language=es"),
              let (payload, _) = try? await URLSession.shared.data(from: url),
              let root = try? JSONSerialization.jsonObject(with: payload) as? [String: Any],
              let results = root["results"] as? [[String: Any]] else { return [] }
        return results.compactMap { row in
            guard let name = row["name"] as? String,
                  let lat = (row["latitude"] as? NSNumber)?.doubleValue,
                  let lon = (row["longitude"] as? NSNumber)?.doubleValue else { return nil }
            let region = [row["admin1"] as? String, row["country"] as? String].compactMap { $0 }.joined(separator: ", ")
            return Place(name: name, region: region, latitude: lat, longitude: lon)
        }
    }
}
