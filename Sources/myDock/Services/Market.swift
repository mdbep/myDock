import Foundation
import SwiftUI

struct Quote: Equatable {
    var price: Double
    var changePct: Double
    var spark: [Double]
    var currency: String
    var name: String
    var updated = Date()

    var low: Double? { spark.min() }
    var high: Double? { spark.max() }
}

struct SearchResult: Identifiable, Equatable {
    var id: String
    var symbol: String
    var name: String
    var detail: String
}

/// Precios de cripto y bolsa. Sin claves ni cuentas.
/// Cripto: CoinGecko da el nombre, la variación de 24 h y la gráfica, pero su precio gratuito va
/// uno o dos minutos por detrás; el precio que se muestra es el de Yahoo Finance, que va al segundo.
/// Bolsa y divisas: Yahoo Finance.
@MainActor
final class Market: ObservableObject {
    static let shared = Market()

    @Published private(set) var quotes: [String: Quote] = [:]
    /// Claves con una actualización pedida a mano en curso.
    @Published private(set) var refreshing = Set<String>()

    /// Cada cuánto se actualizan solos los precios.
    static let interval: TimeInterval = 60
    /// Lo que dio CoinGecko la última vez, para no repetir la petición en cada clic.
    private struct CoinBase { var price: Double; var changePct: Double; var fetched: Date }
    private var coinBase: [String: CoinBase] = [:]
    private var lastManual: [String: Date] = [:]
    private var liveVerified = Set<String>()

    private var inFlight = Set<String>()
    lazy var polling = WidgetPolling<String>(interval: Market.interval, isFresh: { [weak self] key in
        guard let updated = self?.quotes[key]?.updated else { return false }
        return Date().timeIntervalSince(updated) < Market.interval
    }) { [weak self] keys in
        Task { await self?.refresh(keys) }
    }
    private let session: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 12
        config.httpAdditionalHeaders = ["User-Agent": "Mozilla/5.0 (Macintosh) myDock"]
        return URLSession(configuration: config)
    }()

    static func cryptoKey(_ id: String, _ currency: String) -> String { "crypto|\(id)|\(currency.lowercased())" }
    static func stockKey(_ symbol: String) -> String { "stock|\(symbol.uppercased())" }

    static func key(for config: WidgetConfig) -> String {
        switch config.kind {
        case .crypto: cryptoKey(config.coinID, config.currency)
        case .fx: stockKey("\(config.fxBase)\(config.fxQuote)=X")
        default: stockKey(config.stockSymbol)
        }
    }

    /// Símbolo de cada moneda vista (bitcoin → BTC), para la fuente de respaldo.
    private var coinSymbols: [String: String] = [:]

    func quote(for config: WidgetConfig) -> Quote? {
        if config.kind == .crypto, coinSymbols[config.coinID] != config.coinSymbol {
            coinSymbols[config.coinID] = config.coinSymbol
        }
        return quotes[Self.key(for: config)]
    }

    /// Actualiza ahora el precio de un widget (al hacer clic en él). Los clics seguidos se ignoran.
    func refreshNow(_ config: WidgetConfig) {
        let key = Self.key(for: config)
        if let last = lastManual[key], Date().timeIntervalSince(last) < 3 { return }
        guard !inFlight.contains(key), !refreshing.contains(key) else { return }
        lastManual[key] = Date()
        refreshing.insert(key)
        Task {
            let before = quotes[key]?.updated
            await refresh([key])
            Debug.log("quote-refresh \(key.split(separator: "|").first ?? "") updated=\(quotes[key]?.updated != before)")
            refreshing.remove(key)
        }
    }

    private func refresh(_ requested: Set<String>) async {
        let keys = requested.subtracting(inFlight)
        guard !keys.isEmpty else { return }
        inFlight.formUnion(keys)
        defer { inFlight.subtract(keys) }
        // Cripto: una sola petición por divisa.
        var byCurrency: [String: [String]] = [:]
        for key in keys where key.hasPrefix("crypto|") {
            let parts = key.split(separator: "|").map(String.init)
            guard parts.count == 3 else { continue }
            byCurrency[parts[2], default: []].append(parts[1])
        }
        for (currency, ids) in byCurrency {
            await fetchCrypto(ids: ids, currency: currency)
        }
        for key in keys where key.hasPrefix("stock|") {
            await fetchStock(String(key.dropFirst("stock|".count)))
        }
    }

    private func json(_ string: String) async -> Any? {
        guard let url = URL(string: string),
              let (data, response) = try? await session.data(from: url),
              (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        return try? JSONSerialization.jsonObject(with: data)
    }

    private func fetchCrypto(ids: [String], currency: String) async {
        // CoinGecko solo cuando su dato ya es viejo: limita las peticiones gratuitas.
        let stale = ids.filter { id in
            guard let base = coinBase[Self.cryptoKey(id, currency)] else { return true }
            return Date().timeIntervalSince(base.fetched) > 50
        }
        if !stale.isEmpty {
            let list = stale.joined(separator: ",").addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
            let url = "https://api.coingecko.com/api/v3/coins/markets?vs_currency=\(currency)&ids=\(list)&sparkline=true&price_change_percentage=24h"
            let rows = (await json(url) as? [[String: Any]]) ?? []
            // CoinGecko da la gráfica siempre en dólares: se pasa a la divisa del widget.
            let rate = rows.isEmpty ? nil : await dollarRate(to: currency)
            for row in rows {
                guard let id = row["id"] as? String, let price = (row["current_price"] as? NSNumber)?.doubleValue else { continue }
                let change = (row["price_change_percentage_24h"] as? NSNumber)?.doubleValue ?? 0
                var series = Array((((row["sparkline_in_7d"] as? [String: Any])?["price"] as? [NSNumber])?.map(\.doubleValue) ?? []).suffix(36))
                if currency.lowercased() != "usd", let last = series.last, last > 0 {
                    let factor = rate ?? price / last
                    series = series.map { $0 * factor }
                }
                let key = Self.cryptoKey(id, currency)
                coinBase[key] = CoinBase(price: price, changePct: change, fetched: Date())
                // El precio en vivo que ya se mostraba no retrocede al de CoinGecko, más antiguo.
                var quote = Quote(
                    price: price, changePct: change, spark: series,
                    currency: currency.uppercased(), name: row["name"] as? String ?? id
                )
                if let shown = quotes[key], Date().timeIntervalSince(shown.updated) < 150,
                   Self.isClose(shown.price, to: price) {
                    quote.price = shown.price
                    quote.changePct = shown.changePct
                    quote.updated = shown.updated
                }
                quotes[key] = quote
            }
        }
        // Precio en vivo de Yahoo Finance sobre los datos de CoinGecko.
        for id in ids {
            guard let symbol = coinSymbols[id], !symbol.isEmpty,
                  var live = await yahoo("\(symbol.uppercased())-\(currency.uppercased())") else { continue }
            let key = Self.cryptoKey(id, currency)
            guard let base = coinBase[key], var quote = quotes[key] else {
                // Sin CoinGecko (límite de peticiones): todo de Yahoo.
                live.currency = currency.uppercased()
                quotes[key] = live
                continue
            }
            // Dos monedas distintas pueden compartir símbolo: el precio de Yahoo solo vale si casó
            // alguna vez con uno reciente de CoinGecko. Después se sigue aunque CoinGecko falle.
            if !liveVerified.contains(key) {
                guard Date().timeIntervalSince(base.fetched) < 120, Self.isClose(live.price, to: base.price) else { continue }
                liveVerified.insert(key)
            }
            let dayAgo = base.price / (1 + base.changePct / 100)
            quote.price = live.price
            if dayAgo > 0 { quote.changePct = (live.price / dayAgo - 1) * 100 }
            if let last = quote.spark.indices.last { quote.spark[last] = live.price }
            quote.updated = Date()
            quotes[key] = quote
        }
    }

    /// Cuánto vale un dólar en otra divisa (Yahoo Finance); se recuerda un cuarto de hora.
    private var dollarRates: [String: (rate: Double, fetched: Date)] = [:]

    private func dollarRate(to currency: String) async -> Double? {
        let code = currency.uppercased()
        guard code != "USD" else { return 1 }
        if let known = dollarRates[code], Date().timeIntervalSince(known.fetched) < 900 { return known.rate }
        guard let quote = await yahoo("USD\(code)=X"), quote.price > 0 else { return dollarRates[code]?.rate }
        dollarRates[code] = (quote.price, Date())
        return quote.price
    }

    private static func isClose(_ a: Double, to b: Double) -> Bool {
        b > 0 && abs(a / b - 1) < 0.04
    }

    private func fetchStock(_ symbol: String) async {
        if let quote = await yahoo(symbol) { quotes[Self.stockKey(symbol)] = quote }
    }

    private func yahoo(_ symbol: String) async -> Quote? {
        let encoded = symbol.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? symbol
        let url = "https://query1.finance.yahoo.com/v8/finance/chart/\(encoded)?interval=15m&range=1d"
        guard let root = await json(url) as? [String: Any],
              let result = ((root["chart"] as? [String: Any])?["result"] as? [[String: Any]])?.first,
              let meta = result["meta"] as? [String: Any],
              let price = (meta["regularMarketPrice"] as? NSNumber)?.doubleValue else { return nil }
        let previous = (meta["chartPreviousClose"] as? NSNumber)?.doubleValue ?? price
        let closes = (((result["indicators"] as? [String: Any])?["quote"] as? [[String: Any]])?.first?["close"] as? [Any])?
            .compactMap { ($0 as? NSNumber)?.doubleValue } ?? []
        return Quote(
            price: price,
            changePct: previous == 0 ? 0 : (price / previous - 1) * 100,
            spark: closes,
            currency: meta["currency"] as? String ?? "USD",
            name: (meta["shortName"] as? String) ?? (meta["longName"] as? String) ?? symbol
        )
    }

    // MARK: Búsqueda

    func searchCoins(_ query: String) async -> [SearchResult] {
        let q = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        guard let root = await json("https://api.coingecko.com/api/v3/search?query=\(q)") as? [String: Any],
              let coins = root["coins"] as? [[String: Any]] else { return [] }
        return coins.prefix(6).compactMap { coin in
            guard let id = coin["id"] as? String, let symbol = coin["symbol"] as? String else { return nil }
            let rank = (coin["market_cap_rank"] as? NSNumber).map { "#\($0)" } ?? ""
            return SearchResult(id: id, symbol: symbol.uppercased(), name: coin["name"] as? String ?? id, detail: rank)
        }
    }

    func searchStocks(_ query: String) async -> [SearchResult] {
        let q = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        guard let root = await json("https://query1.finance.yahoo.com/v1/finance/search?q=\(q)&quotesCount=6&newsCount=0") as? [String: Any],
              let rows = root["quotes"] as? [[String: Any]] else { return [] }
        return rows.prefix(6).compactMap { row in
            guard let symbol = row["symbol"] as? String else { return nil }
            let name = (row["shortname"] as? String) ?? (row["longname"] as? String) ?? symbol
            return SearchResult(id: symbol, symbol: symbol, name: name, detail: row["exchDisp"] as? String ?? "")
        }
    }

    static let popularCoins: [SearchResult] = [
        .init(id: "bitcoin", symbol: "BTC", name: "Bitcoin", detail: ""),
        .init(id: "ethereum", symbol: "ETH", name: "Ethereum", detail: ""),
        .init(id: "solana", symbol: "SOL", name: "Solana", detail: ""),
        .init(id: "ripple", symbol: "XRP", name: "XRP", detail: ""),
        .init(id: "cardano", symbol: "ADA", name: "Cardano", detail: ""),
        .init(id: "dogecoin", symbol: "DOGE", name: "Dogecoin", detail: ""),
    ]

    static let popularStocks: [SearchResult] = [
        .init(id: "AAPL", symbol: "AAPL", name: "Apple", detail: ""),
        .init(id: "NVDA", symbol: "NVDA", name: "NVIDIA", detail: ""),
        .init(id: "TSLA", symbol: "TSLA", name: "Tesla", detail: ""),
        .init(id: "MSFT", symbol: "MSFT", name: "Microsoft", detail: ""),
        .init(id: "^GSPC", symbol: "S&P 500", name: "S&P 500", detail: ""),
        .init(id: "^IBEX", symbol: "IBEX 35", name: "IBEX 35", detail: ""),
    ]
}

extension Market {
    static let currencies: [(code: String, name: String)] = [
        ("EUR", "Euro"), ("USD", "Dólar estadounidense"), ("GBP", "Libra esterlina"), ("JPY", "Yen japonés"),
        ("CHF", "Franco suizo"), ("MXN", "Peso mexicano"), ("ARS", "Peso argentino"), ("COP", "Peso colombiano"),
        ("CLP", "Peso chileno"), ("BRL", "Real brasileño"), ("CAD", "Dólar canadiense"), ("AUD", "Dólar australiano"),
        ("CNY", "Yuan chino"), ("INR", "Rupia india"), ("SEK", "Corona sueca"), ("PLN", "Esloti polaco"),
    ]
}

// MARK: - Formato de precios

enum PriceFormat {
    static func full(_ value: Double, currency: String) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = currency.uppercased()
        formatter.maximumFractionDigits = value >= 1000 ? 0 : (value >= 1 ? 2 : 4)
        formatter.minimumFractionDigits = value >= 1000 ? 0 : 2
        return formatter.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    static func compact(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        switch value {
        case 1_000_000...:
            formatter.maximumFractionDigits = 2
            return (formatter.string(from: NSNumber(value: value / 1_000_000)) ?? "") + "M"
        case 10_000...:
            formatter.maximumFractionDigits = 1
            return (formatter.string(from: NSNumber(value: value / 1000)) ?? "") + "k"
        case 100...:
            formatter.maximumFractionDigits = 0
        case 1...:
            formatter.maximumFractionDigits = 2
        default:
            formatter.maximumFractionDigits = 4
        }
        return formatter.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    /// Tipo de cambio: cuatro decimales salvo en pares "grandes" (yen, pesos…).
    static func rate(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        let digits = value >= 100 ? 2 : (value >= 10 ? 3 : 4)
        formatter.minimumFractionDigits = digits
        formatter.maximumFractionDigits = digits
        return formatter.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    static func percent(_ value: Double) -> String {
        String(format: "%@%.1f%%", value >= 0 ? "+" : "−", abs(value)).replacingOccurrences(of: ".", with: Locale.current.decimalSeparator ?? ".")
    }
}
