import Foundation

/// Shared App Group cache of USB-PD battery fractions (port index -> 0...1) populated by the main app
/// and read by WidgetKit extensions.
public enum PortBatteryCache {
    private static let key = "portBatteryFractions.v1"

    public static func save(from pdMap: [Int: PDStatus]) {
        var encoded: [String: Double] = [:]
        for (port, status) in pdMap {
            if let fraction = status.batteryFraction {
                encoded[String(port)] = fraction
            }
        }
        AppConfig.defaults.set(encoded, forKey: key)
    }

    public static func load() -> [Int: Double] {
        guard let raw = AppConfig.defaults.dictionary(forKey: key) as? [String: Double] else { return [:] }
        var result: [Int: Double] = [:]
        for (k, v) in raw {
            if let idx = Int(k) { result[idx] = v }
        }
        return result
    }

    public static let demoSample: [Int: Double] = [
        2: 0.74,
        3: 0.42,
        5: 0.88,
    ]
}
