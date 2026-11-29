import SwiftUI
import WidgetKit
import KangChargeCore
import KangChargeUI

// MARK: - Small · Load ring + wattage

public struct KCSmallPowerWidget: View {
    public let entry: KCWidgetEntry

    public init(entry: KCWidgetEntry) { self.entry = entry }

    private var snapshot: ChargerSnapshot { entry.snapshot }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            KCWidgetHeader(name: snapshot.deviceName)
            Spacer(minLength: 0)
            HStack(spacing: 10) {
                KCWidgetLoadGauge(watts: entry.snapshot.totalPower, maxWatts: entry.snapshot.maxPower)
                VStack(alignment: .leading, spacing: 1) {
                    HStack(alignment: .firstTextBaseline, spacing: 2) {
                        Text(KCFormat.watts(snapshot.totalPower))
                            .font(.system(size: 24, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .minimumScaleFactor(0.6)
                            .lineLimit(1)
                            .widgetAccentable()
                        Text("W")
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                    Text(L("of \(Int(snapshot.maxPower))W", "共 \(Int(snapshot.maxPower))W"))
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .monospacedDigit()
                }
            }
            Spacer(minLength: 0)
            HStack(spacing: 4) {
                ForEach(snapshot.ports) { port in
                    Capsule()
                        .fill(port.isCharging ? KCStyle.charging : Color.primary.opacity(port.enabled ? 0.18 : 0.08))
                        .frame(height: 3.5)
                }
            }
            HStack {
                Text(L("\(snapshot.chargingCount) charging", "\(snapshot.chargingCount) 口充电"))
                    .foregroundStyle(.secondary)
                Spacer(minLength: 4)
                KCWidgetStatus(entry: entry)
            }
            .font(.caption2)
        }
    }
}

// MARK: - Medium · Ring + 5-port LED meters

public struct KCMediumPowerWidget: View {
    public let entry: KCWidgetEntry

    public init(entry: KCWidgetEntry) { self.entry = entry }

    private var snapshot: ChargerSnapshot { entry.snapshot }

    public var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                KCWidgetHeader(name: snapshot.deviceName)
                Spacer(minLength: 0)
                HStack(spacing: 10) {
                    KCWidgetLoadGauge(watts: entry.snapshot.totalPower, maxWatts: entry.snapshot.maxPower, size: 44)
                    VStack(alignment: .leading, spacing: 1) {
                        HStack(alignment: .firstTextBaseline, spacing: 2) {
                            Text(KCFormat.watts(snapshot.totalPower))
                                .font(.system(size: 26, weight: .semibold, design: .rounded))
                                .monospacedDigit()
                                .minimumScaleFactor(0.6)
                                .lineLimit(1)
                                .widgetAccentable()
                            Text("W").font(.caption2).foregroundStyle(.secondary)
                        }
                        Text(L("\(snapshot.chargingCount) charging", "\(snapshot.chargingCount) 口充电"))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 0)
                HStack(spacing: 6) {
                    KCWidgetStatus(entry: entry)
                    Spacer(minLength: 2)
                    KCModeBadge(strategy: entry.strategy ?? .fast)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(spacing: 7) {
                ForEach(snapshot.ports) { port in
                    HStack(spacing: 6) {
                        Image(systemName: KCDeviceSymbol.systemName(for: port))
                            .font(.system(size: 10))
                            .foregroundStyle(port.isCharging ? .primary : .tertiary)
                            .frame(width: 14)
                        Text(KCFormat.portBadgeName(port))
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(port.isCharging ? .primary : .tertiary)
                            .frame(width: 20, alignment: .leading)
                        PowerPressureMeter(
                            watts: port.isCharging ? port.power : 0,
                            maxWatts: port.maxPower,
                            segments: 5,
                            segmentWidth: 5,
                            segmentHeight: 5,
                            animated: false
                        )
                        Spacer(minLength: 2)
                        Text(port.isCharging ? "\(KCFormat.watts(port.power))W" : (port.enabled ? "—" : L("Off", "关")))
                            .font(.caption2.weight(.medium))
                            .monospacedDigit()
                            .foregroundStyle(port.isCharging ? .primary : .tertiary)
                    }
                }
            }
            .frame(maxWidth: .infinity)
        }
    }
}

// MARK: - Large · Ring + sparkline + interactive port rows (battery ring + LED matrix)

public struct KCLargePowerWidget<Refresh: View, PortAccessory: View>: View {
    public let entry: KCWidgetEntry
    private let refresh: Refresh
    private let portAccessory: (PortSnapshot) -> PortAccessory

    /// - Parameters:
    ///   - refresh: platform refresh control, e.g. `Button(intent: RefreshIntent()) { … }`.
    ///   - portAccessory: platform port control, e.g. `Button(intent: SetPortIntent(…)) { PortSwitch(isOn:) }`.
    public init(
        entry: KCWidgetEntry,
        @ViewBuilder refresh: () -> Refresh,
        @ViewBuilder portAccessory: @escaping (PortSnapshot) -> PortAccessory
    ) {
        self.entry = entry
        self.refresh = refresh()
        self.portAccessory = portAccessory
    }

    private var snapshot: ChargerSnapshot { entry.snapshot }

    public var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 6) {
                KCWidgetHeader(name: snapshot.deviceName)
                KCModeBadge(strategy: entry.strategy ?? .fast)
                Spacer()
                KCWidgetStatus(entry: entry)
                refresh
            }

            HStack(alignment: .center, spacing: 12) {
                KCWidgetLoadGauge(watts: entry.snapshot.totalPower, maxWatts: entry.snapshot.maxPower, size: 48)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Text(KCFormat.watts(snapshot.totalPower))
                            .font(.system(size: 32, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .lineLimit(1)
                            .widgetAccentable()
                        Text("W").font(.caption.weight(.medium)).foregroundStyle(.secondary)
                    }
                    Text(L("\(snapshot.chargingCount) charging · Today \(KCFormat.energy(wattHours: entry.energySummary.todayWattHours))",
                           "\(snapshot.chargingCount) 口充电 · 今日 \(KCFormat.energy(wattHours: entry.energySummary.todayWattHours))"))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                Spacer(minLength: 4)
                Sparkline(values: snapshot.history.suffix(60).map(\.watts))
                    .frame(width: 104, height: 36)
            }

            Divider().opacity(0.6)

            VStack(spacing: 0) {
                ForEach(snapshot.ports) { port in
                    KCPortRow(port: port, variant: .widget, batteryFraction: entry.batteryByPort[port.index]) {
                        portAccessory(port)
                    }
                    if port.index != snapshot.ports.last?.index {
                        Divider().opacity(0.5).padding(.leading, 39)
                    }
                }
            }
        }
    }
}

public extension KCLargePowerWidget where Refresh == EmptyView, PortAccessory == PortSwitch {
    /// Display-only large widget (previews, snapshots).
    init(entry: KCWidgetEntry) {
        self.init(entry: entry, refresh: { EmptyView() }, portAccessory: { PortSwitch(isOn: $0.enabled) })
    }
}

// MARK: - Previews

private struct WidgetFrame<Content: View>: View {
    let title: String
    let size: CGSize
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            content
                .padding(16)
                .frame(width: size.width, height: size.height)
                .background(KCWidgetSurface())
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .shadow(color: .black.opacity(0.12), radius: 10, y: 4)
        }
    }
}

#Preview("Power Widgets · Small / Medium / Large") {
    let entry = KCWidgetEntry.demo()
    return HStack(alignment: .top, spacing: 24) {
        VStack(alignment: .leading, spacing: 24) {
            WidgetFrame(title: "Small", size: CGSize(width: 170, height: 170)) { KCSmallPowerWidget(entry: entry) }
            WidgetFrame(title: "Medium", size: CGSize(width: 364, height: 170)) { KCMediumPowerWidget(entry: entry) }
        }
        WidgetFrame(title: "Large", size: CGSize(width: 364, height: 382)) {
            KCLargePowerWidget(entry: entry, refresh: {
                Image(systemName: "arrow.clockwise").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            }, portAccessory: { PortSwitch(isOn: $0.enabled) })
        }
    }
    .padding(28)
}
