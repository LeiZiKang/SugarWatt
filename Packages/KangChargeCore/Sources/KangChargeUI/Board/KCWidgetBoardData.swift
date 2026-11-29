import SwiftUI
import KangChargeCore

/// Plain data a board needs to render any widget (platform stores map into this).
public struct KCWidgetBoardData {
    public var snapshot: ChargerSnapshot
    public var energySummary: EnergySummary
    public var energyAnalytics: EnergyAnalytics
    public var isOnline: Bool
    public var batteryByPort: [Int: Double]
    public var strategy: ChargingStrategy?
    public var thermal: TemperatureMode?
    public var busyPorts: Set<Int>

    public init(
        snapshot: ChargerSnapshot,
        energySummary: EnergySummary,
        energyAnalytics: EnergyAnalytics,
        isOnline: Bool,
        batteryByPort: [Int: Double] = [:],
        strategy: ChargingStrategy? = nil,
        thermal: TemperatureMode? = nil,
        busyPorts: Set<Int> = []
    ) {
        self.snapshot = snapshot
        self.energySummary = energySummary
        self.energyAnalytics = energyAnalytics
        self.isOnline = isOnline
        self.batteryByPort = batteryByPort
        self.strategy = strategy
        self.thermal = thermal
        self.busyPorts = busyPorts
    }

    /// In-memory sample data for previews.
    public static func demo() -> KCWidgetBoardData {
        KCWidgetBoardData(
            snapshot: KCDemo.snapshot(),
            energySummary: KCDemo.energySummary(weeks: 46),
            energyAnalytics: KCDemo.energyAnalytics(),
            isOnline: true,
            batteryByPort: KCDemo.samplePDStatus().compactMapValues(\.batteryFraction),
            strategy: .fast,
            thermal: .power
        )
    }
}

/// Callbacks a board tile may trigger. All optional so previews stay inert.
public struct KCWidgetBoardActions {
    public var onSelectPort: ((PortSnapshot) -> Void)?
    public var onSetPortPower: ((PortSnapshot, Bool) -> Void)?
    public var onSetThermal: ((TemperatureMode) -> Void)?
    public var onOpenAnalytics: (() -> Void)?
    /// Opens the full-screen live power chart (iPhone).
    public var onOpenPower: (() -> Void)?

    public init(
        onSelectPort: ((PortSnapshot) -> Void)? = nil,
        onSetPortPower: ((PortSnapshot, Bool) -> Void)? = nil,
        onSetThermal: ((TemperatureMode) -> Void)? = nil,
        onOpenAnalytics: (() -> Void)? = nil,
        onOpenPower: (() -> Void)? = nil
    ) {
        self.onSelectPort = onSelectPort
        self.onSetPortPower = onSetPortPower
        self.onSetThermal = onSetThermal
        self.onOpenAnalytics = onOpenAnalytics
        self.onOpenPower = onOpenPower
    }
}
