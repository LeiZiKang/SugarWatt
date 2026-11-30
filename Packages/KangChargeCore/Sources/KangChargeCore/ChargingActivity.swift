#if os(iOS)
import Foundation
import ActivityKit

/// Live Activity shared by the iOS app (starts / updates it) and the widget extension (draws it).
/// Shows on the Lock Screen, in the Dynamic Island, and full-screen in StandBy while charging.
public struct ChargingActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable, Sendable {
        /// Per-port reading for the Lock Screen "Ports" style.
        public struct PortWatts: Codable, Hashable, Sendable {
            public var label: String
            public var watts: Double
            public var isUSBA: Bool

            public init(label: String, watts: Double, isUSBA: Bool) {
                self.label = label
                self.watts = watts
                self.isUSBA = isUSBA
            }
        }

        public var totalWatts: Double
        public var chargingCount: Int
        public var modeRaw: Int?
        public var topDeviceName: String?
        public var updatedAt: Date
        /// Optional so activities started by older builds still decode.
        public var ports: [PortWatts]?

        public init(totalWatts: Double, chargingCount: Int, modeRaw: Int?, topDeviceName: String?,
                    updatedAt: Date, ports: [PortWatts]? = nil) {
            self.totalWatts = totalWatts
            self.chargingCount = chargingCount
            self.modeRaw = modeRaw
            self.topDeviceName = topDeviceName
            self.updatedAt = updatedAt
            self.ports = ports
        }

        public var mode: ChargingStrategy? { modeRaw.flatMap(ChargingStrategy.init(rawValue:)) }

        public init(snapshot: ChargerSnapshot, strategy: ChargingStrategy?, at date: Date = .now) {
            let top = snapshot.ports.filter(\.isCharging).max(by: { $0.power < $1.power })
            self.init(
                totalWatts: snapshot.totalPower,
                chargingCount: snapshot.chargingCount,
                modeRaw: strategy?.rawValue,
                topDeviceName: top.map { $0.deviceName ?? $0.name },
                updatedAt: date,
                ports: snapshot.ports
                    // USB-C ports first (C1…C4), the USB-A port last, matching the charger's face.
                    .sorted { ($0.connector == "A" ? 1 : 0, $0.name) < ($1.connector == "A" ? 1 : 0, $1.name) }
                    .map { PortWatts(label: $0.name, watts: $0.isCharging ? $0.power : 0, isUSBA: $0.connector == "A") }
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
