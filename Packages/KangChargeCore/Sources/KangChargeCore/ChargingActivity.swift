#if os(iOS)
import Foundation
import ActivityKit

/// Live Activity shared by the iOS app (starts / updates it) and the widget extension (draws it).
/// Shows on the Lock Screen, in the Dynamic Island, and full-screen in StandBy while charging.
public struct ChargingActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable, Sendable {
        public var totalWatts: Double
        public var chargingCount: Int
        public var modeRaw: Int?
        public var topDeviceName: String?
        public var updatedAt: Date

        public init(totalWatts: Double, chargingCount: Int, modeRaw: Int?, topDeviceName: String?, updatedAt: Date) {
            self.totalWatts = totalWatts
            self.chargingCount = chargingCount
            self.modeRaw = modeRaw
            self.topDeviceName = topDeviceName
            self.updatedAt = updatedAt
        }

        public var mode: ChargingStrategy? { modeRaw.flatMap(ChargingStrategy.init(rawValue:)) }

        public init(snapshot: ChargerSnapshot, strategy: ChargingStrategy?, at date: Date = .now) {
            let top = snapshot.ports.filter(\.isCharging).max(by: { $0.power < $1.power })
            self.init(
                totalWatts: snapshot.totalPower,
                chargingCount: snapshot.chargingCount,
                modeRaw: strategy?.rawValue,
                topDeviceName: top.map { $0.deviceName ?? $0.name },
                updatedAt: date
            )
        }
    }

    public var chargerName: String
    public var maxWatts: Double

    public init(chargerName: String, maxWatts: Double) {
        self.chargerName = chargerName
        self.maxWatts = maxWatts
    }
}
#endif
