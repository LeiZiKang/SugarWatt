import Foundation

/// A single fun, human-relatable equivalent for electrical energy (e.g. smartphone charges, EV km).
/// Supports static JSON hot-updating from a lightweight CDN endpoint with a bundled offline fallback.
public struct EnergyEquivalentRule: Codable, Hashable, Identifiable, Sendable {
    public let id: String
    public let symbol: String
    public let kwhPerUnit: Double
    public let titleEn: String
    public let titleZh: String
    public let unitEn: String
    public let unitZh: String
    public let minKwh: Double?
    public let maxKwh: Double?

    public init(
        id: String,
        symbol: String,
        kwhPerUnit: Double,
        titleEn: String,
        titleZh: String,
        unitEn: String,
        unitZh: String,
        minKwh: Double? = nil,
        maxKwh: Double? = nil
    ) {
        self.id = id
        self.symbol = symbol
        self.kwhPerUnit = kwhPerUnit
        self.titleEn = titleEn
        self.titleZh = titleZh
        self.unitEn = unitEn
        self.unitZh = unitZh
        self.minKwh = minKwh
        self.maxKwh = maxKwh
    }

    public var localizedTitle: String { Locale.kcPrefersChinese ? titleZh : titleEn }
    public var localizedUnit: String { Locale.kcPrefersChinese ? unitZh : unitEn }
}

public struct ComputedEnergyEquivalent: Hashable, Identifiable, Sendable {
    public let id: String
    public let symbol: String
    public let formattedAmount: String
    public let unit: String
    public let title: String

    public init(id: String, symbol: String, formattedAmount: String, unit: String, title: String) {
        self.id = id
        self.symbol = symbol
        self.formattedAmount = formattedAmount
        self.unit = unit
        self.title = title
    }
}

/// Manages energy-equivalent conversion rules with an offline bundled fallback
/// and optional read-only static JSON hot-update (zero user data is ever sent).
public enum EnergyEquivalentsCatalog {
    /// Primary read-only static JSON feed hosted in the public community repository.
    public static let remoteURL = URL(string: "https://raw.githubusercontent.com/LeiZiKang/sugarwatt-equivalents/main/equivalents.json")!
    /// Secondary static mirror used automatically when the primary endpoint is unreachable.
    public static let fallbackRemoteURL = URL(string: "https://leizikang.github.io/SugarWatt/api/equivalents.json")!
    /// Ordered remote endpoints tried sequentially before falling back to cached or bundled rules.
    public static let remoteURLs: [URL] = [remoteURL, fallbackRemoteURL]
    private static let cacheKey = "sugarwatt.equivalents.cache.v1"

    /// Curated, fun, scientifically grounded offline fallback catalog.
    public static let bundledRules: [EnergyEquivalentRule] = [
        EnergyEquivalentRule(id: "airpods_charge", symbol: "airpodspro", kwhPerUnit: 0.0015, titleEn: "AirPods Pro full charges", titleZh: "次 AirPods Pro 满充", unitEn: "charges", unitZh: "次", minKwh: 0.001, maxKwh: 2),
        EnergyEquivalentRule(id: "switch_hour", symbol: "gamecontroller.fill", kwhPerUnit: 0.014, titleEn: "Hours of Switch gaming", titleZh: "小时 Switch 掌机畅玩", unitEn: "hrs", unitZh: "小时", minKwh: 0.005, maxKwh: 30),
        EnergyEquivalentRule(id: "iphone_charge", symbol: "iphone", kwhPerUnit: 0.017, titleEn: "iPhone 16 Pro charges", titleZh: "台 iPhone 充满电", unitEn: "charges", unitZh: "次", minKwh: 0.005, maxKwh: 40),
        EnergyEquivalentRule(id: "espresso", symbol: "cup.and.saucer.fill", kwhPerUnit: 0.025, titleEn: "Cups of espresso brewed", titleZh: "杯意式浓缩咖啡", unitEn: "cups", unitZh: "杯", minKwh: 0.01, maxKwh: 50),
        EnergyEquivalentRule(id: "drone_flight", symbol: "airplane", kwhPerUnit: 0.031, titleEn: "DJI Mini drone flights", titleZh: "次无人机满电起飞", unitEn: "flights", unitZh: "次", minKwh: 0.015, maxKwh: 60),
        EnergyEquivalentRule(id: "toast_slice", symbol: "flame.fill", kwhPerUnit: 0.038, titleEn: "Slices of golden toast", titleZh: "片香脆吐司烤好", unitEn: "slices", unitZh: "片", minKwh: 0.02, maxKwh: 80),
        EnergyEquivalentRule(id: "macbook_charge", symbol: "laptopcomputer", kwhPerUnit: 0.070, titleEn: "MacBook Pro full charges", titleZh: "次 MacBook Pro 满充", unitEn: "charges", unitZh: "次", minKwh: 0.05, maxKwh: nil),
        EnergyEquivalentRule(id: "kettle_boil", symbol: "mug.fill", kwhPerUnit: 0.11, titleEn: "1L kettles boiled", titleZh: "壶 1L 烧开的热水", unitEn: "kettles", unitZh: "壶", minKwh: 0.08, maxKwh: nil),
        EnergyEquivalentRule(id: "ev_km", symbol: "car.fill", kwhPerUnit: 0.145, titleEn: "EV highway range", titleZh: "公里新能源车续航", unitEn: "km", unitZh: "公里", minKwh: 0.10, maxKwh: nil),
        EnergyEquivalentRule(id: "ps5_hour", symbol: "tv.fill", kwhPerUnit: 0.16, titleEn: "Hours of PS5 4K gaming", titleZh: "小时 PS5 4K 主机畅玩", unitEn: "hrs", unitZh: "小时", minKwh: 0.10, maxKwh: nil),
        EnergyEquivalentRule(id: "movie_cinema", symbol: "film.fill", kwhPerUnit: 0.24, titleEn: "4K OLED movie nights", titleZh: "场 4K OLED 家庭影院", unitEn: "movies", unitZh: "场", minKwh: 0.15, maxKwh: nil),
        EnergyEquivalentRule(id: "ai_gpu_hour", symbol: "cpu.fill", kwhPerUnit: 0.35, titleEn: "Hours of RTX 4090 AI inference", titleZh: "小时旗舰显卡跑大模型", unitEn: "hrs", unitZh: "小时", minKwh: 0.20, maxKwh: nil),
        EnergyEquivalentRule(id: "air_fryer", symbol: "oven.fill", kwhPerUnit: 0.45, titleEn: "Batches of air-fried fries", titleZh: "锅空气炸锅脆薯条", unitEn: "batches", unitZh: "锅", minKwh: 0.25, maxKwh: nil),
        EnergyEquivalentRule(id: "ebike_charge", symbol: "bicycle", kwhPerUnit: 0.50, titleEn: "E-bike full charges", titleZh: "次电助力单车满充", unitEn: "charges", unitZh: "次", minKwh: 0.30, maxKwh: nil),
        EnergyEquivalentRule(id: "laundry", symbol: "washer.fill", kwhPerUnit: 0.85, titleEn: "Loads of laundry", titleZh: "桶滚筒洗衣机清洗", unitEn: "loads", unitZh: "桶", minKwh: 0.50, maxKwh: nil),
        EnergyEquivalentRule(id: "ac_hour", symbol: "snowflake", kwhPerUnit: 1.1, titleEn: "Hours of summer AC", titleZh: "小时夏日空调续命", unitEn: "hrs", unitZh: "小时", minKwh: 0.80, maxKwh: nil),
        EnergyEquivalentRule(id: "highspeed_rail", symbol: "tram.fill", kwhPerUnit: 2.2, titleEn: "Passenger-km on high-speed rail", titleZh: "人·公里高铁疾驰", unitEn: "km", unitZh: "公里", minKwh: 1.5, maxKwh: nil),
        EnergyEquivalentRule(id: "hot_shower", symbol: "shower.fill", kwhPerUnit: 3.5, titleEn: "Hot electric showers", titleZh: "次酣畅热水澡", unitEn: "showers", unitZh: "次", minKwh: 2.0, maxKwh: nil),
        EnergyEquivalentRule(id: "vision_pro_charge", symbol: "visionpro", kwhPerUnit: 0.035, titleEn: "Apple Vision Pro full charges", titleZh: "次 Apple Vision Pro 满充", unitEn: "charges", unitZh: "次", minKwh: 0.02, maxKwh: 60),
        EnergyEquivalentRule(id: "moon_rover_km", symbol: "moon.stars.fill", kwhPerUnit: 0.25, titleEn: "km driven by Apollo Lunar Rover", titleZh: "公里阿波罗月球车巡航", unitEn: "km", unitZh: "公里", minKwh: 0.15, maxKwh: nil),
        EnergyEquivalentRule(id: "starlink_day", symbol: "antenna.radiowaves.left.and.right", kwhPerUnit: 1.2, titleEn: "Days of Starlink satellite Wi-Fi", titleZh: "天星链卫星高速上网", unitEn: "days", unitZh: "天", minKwh: 0.6, maxKwh: nil),
        EnergyEquivalentRule(id: "tesla_model3_full", symbol: "bolt.car.fill", kwhPerUnit: 60.0, titleEn: "Tesla Model 3 full charges", titleZh: "辆特斯拉 Model 3 充满电", unitEn: "cars", unitZh: "辆", minKwh: 3.0, maxKwh: nil),
    ]

    public static func activeRules() -> [EnergyEquivalentRule] {
        if let data = AppConfig.defaults.data(forKey: cacheKey),
           let decoded = try? JSONDecoder().decode([EnergyEquivalentRule].self, from: data),
           !decoded.isEmpty {
            return decoded
        }
        return bundledRules
    }

    /// Fetches the latest static JSON rules from the primary public feed, retrying the secondary
    /// mirror automatically if unreachable (no user metrics are transmitted).
    /// Applies strict size and schema bounds so malformed remote payloads can never break the UI.
    public static func refreshFromRemoteIfAvailable() async {
        for url in remoteURLs {
            if await fetchAndCache(from: url) {
                return
            }
        }
    }

    private static func fetchAndCache(from url: URL) async -> Bool {
        var request = URLRequest(url: url)
        request.timeoutInterval = 6
        request.cachePolicy = .reloadIgnoringLocalCacheData
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse,
                  http.statusCode == 200,
                  data.count <= 65_536 else { return false }
            let decoded = try JSONDecoder().decode([EnergyEquivalentRule].self, from: data)
            let sanitized = decoded.prefix(32).filter { rule in
                rule.kwhPerUnit.isFinite && rule.kwhPerUnit > 0.0001 && rule.kwhPerUnit < 10_000
                    && !rule.id.isEmpty && rule.id.count <= 64
                    && !rule.symbol.isEmpty && rule.symbol.count <= 64
                    && rule.titleEn.count <= 80 && rule.titleZh.count <= 80
            }
            guard !sanitized.isEmpty else { return false }
            if let encoded = try? JSONEncoder().encode(Array(sanitized)) {
                AppConfig.defaults.set(encoded, forKey: cacheKey)
            }
            return true
        } catch {
            return false
        }
    }

    /// Picks up to `limit` relatable equivalents scaled to the user's total accumulated energy.
    /// Pass `page` to rotate through additional equivalents in the catalog.
    public static func equivalents(forTotalWattHours totalWh: Double, limit: Int = 3, page: Int = 0) -> [ComputedEnergyEquivalent] {
        let kwh = max(0, totalWh / 1000)
        guard kwh > 0.001 else { return [] }

        let rules = activeRules()
        let matched = rules.filter { rule in
            let aboveMin = rule.minKwh.map { kwh >= $0 } ?? true
            let belowMax = rule.maxKwh.map { kwh <= $0 } ?? true
            return aboveMin && belowMax && rule.kwhPerUnit > 0
        }

        let pool = matched.count >= limit ? matched : rules.filter { $0.kwhPerUnit > 0 }
        guard !pool.isEmpty else { return [] }
        // Prefer larger-scale items when total kWh is large, smaller items when total kWh is small
        let ordered = Array(kwh >= 5 ? pool.reversed() : pool)
        let start = (max(0, page) * limit) % ordered.count
        var slice: [EnergyEquivalentRule] = []
        for offset in 0..<min(limit, ordered.count) {
            slice.append(ordered[(start + offset) % ordered.count])
        }
        return slice.map { rule in
            let count = kwh / rule.kwhPerUnit
            let formatted: String
            if count >= 100 {
                formatted = String(format: "%.0f", count)
            } else if count >= 10 {
                formatted = String(format: "%.1f", count)
            } else {
                formatted = String(format: "%.1f", max(0.1, count))
            }
            return ComputedEnergyEquivalent(
                id: rule.id,
                symbol: rule.symbol,
                formattedAmount: formatted,
                unit: rule.localizedUnit,
                title: rule.localizedTitle
            )
        }
    }
}
