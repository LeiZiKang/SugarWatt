import SwiftUI
import WidgetKit
import KangChargeCore
import KangChargeUI

/// Platform-neutral widget timeline entry shared by the macOS, iOS, and watchOS widget extensions.
public struct KCWidgetEntry: TimelineEntry {
    public var date: Date
    public var snapshot: ChargerSnapshot
    public var energySummary: EnergySummary
    public var isStale: Bool
    public var needsSetup: Bool
    public var errorMessage: String?
    public var batteryByPort: [Int: Double]
    public var strategy: ChargingStrategy?

    public init(
        date: Date = .now,
        snapshot: ChargerSnapshot,
        energySummary: EnergySummary,
        isStale: Bool = false,
        needsSetup: Bool = false,
        errorMessage: String? = nil,
        batteryByPort: [Int: Double] = [:],
        strategy: ChargingStrategy? = AppConfig.lastStrategy
    ) {
        self.date = date
        self.snapshot = snapshot
        self.energySummary = energySummary
        self.isStale = isStale
        self.needsSetup = needsSetup
        self.errorMessage = errorMessage
        self.batteryByPort = batteryByPort
        self.strategy = strategy
    }

    /// Seconds between the charger reading and this entry's render time.
    public var dataAge: TimeInterval { date.timeIntervalSince(snapshot.fetchedAt) }

    /// "Just now" / "3 min ago", as of this entry's render time.
    public var dataAgeLabel: String { KCDataAge.label(since: snapshot.fetchedAt, now: date) }

    public var loadFraction: Double {
        snapshot.maxPower > 0 ? min(max(snapshot.totalPower / snapshot.maxPower, 0), 1) : 0
    }

    /// In-memory sample entry for previews.
    public static func demo(stale: Bool = false) -> KCWidgetEntry {
        KCWidgetEntry(
            snapshot: KCDemo.snapshot(),
            energySummary: KCDemo.energySummary(weeks: 30),
            isStale: stale,
            batteryByPort: KCDemo.samplePDStatus().compactMapValues(\.batteryFraction),
            strategy: .fast
        )
    }
}

/// Visual tuning per widget host (cell density, history window).
public enum KCWidgetVariant: Hashable, Sendable {
    case mac
    case phone

    /// Heatmap weeks shown for (medium, large).
    var heatmapWeeks: (medium: Int, large: Int) {
        switch self {
        case .mac: return (26, 20)
        case .phone: return (15, 15)
        }
    }

    var heatmapMaxCell: (medium: CGFloat, large: CGFloat) {
        switch self {
        case .mac: return (10.5, 14)
        case .phone: return (14, 18)
        }
    }
}
