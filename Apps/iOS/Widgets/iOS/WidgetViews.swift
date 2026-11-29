import SwiftUI
import WidgetKit
import AppIntents
import KangChargeCore
import KangChargeUI
import KangChargeWidgetUI

extension ChargerEntry {
    var widgetEntry: KCWidgetEntry {
        KCWidgetEntry(
            date: date,
            snapshot: snapshot,
            energySummary: energySummary,
            isStale: state == .stale,
            needsSetup: state == .needsSetup,
            batteryByPort: PortBatteryCache.load()
        )
    }
}

struct PowerWidgetView: View {
    let entry: ChargerEntry
    var overrideFamily: WidgetFamily? = nil
    @Environment(\.widgetFamily) private var envFamily

    private var family: WidgetFamily { overrideFamily ?? envFamily }
    private var snapshot: ChargerSnapshot { entry.snapshot }
    private var stale: Bool { entry.state == .stale }
    private var topPort: PortSnapshot? { snapshot.ports.filter(\.isCharging).max(by: { $0.power < $1.power }) }

    var body: some View {
        let kcEntry = entry.widgetEntry
        Group {
            if entry.state == .needsSetup {
                KCWidgetSetupPrompt()
            } else {
                switch family {
                case .accessoryCircular:
                    circular
                case .accessoryRectangular:
                    rectangular
                case .accessoryInline:
                    if stale {
                        Text("\(Int(snapshot.totalPower.rounded())) W · \(snapshot.chargingCount) charging · \(snapshot.fetchedAt, style: .relative)")
                    } else {
                        Text("\(Int(snapshot.totalPower.rounded())) W · \(snapshot.chargingCount) charging")
                    }
                case .systemMedium:
                    KCMediumPowerWidget(entry: kcEntry)
                case .systemLarge:
                    KCLargePowerWidget(entry: kcEntry) {
                        Button(intent: RefreshIntent()) {
                            Image(systemName: "arrow.clockwise")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                    } portAccessory: { port in
                        if port.isCharging {
                            Button(intent: SetPortIntent(port: port.index, isOn: false)) {
                                PortSwitch(isOn: true, style: .widget)
                            }
                            .buttonStyle(.plain)
                            .widgetAccentable()
                        } else {
                            Button(intent: SetPortIntent(port: port.index, isOn: true)) {
                                Text("Idle")
                                    .font(.caption2.weight(.medium))
                                    .foregroundStyle(.tertiary)
                                    .frame(width: 30, alignment: .trailing)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                default:
                    KCSmallPowerWidget(entry: kcEntry)
                }
            }
        }
        .opacity(stale ? 0.65 : 1)
        .containerBackground(for: .widget) {
            KCWidgetSurface()
        }
        .widgetURL(URL(string: "kangcharge://home"))
    }

    // MARK: - Lock Screen Accessories

    private var circular: some View {
        Gauge(value: min(max(snapshot.totalPower, 0), max(snapshot.maxPower, 1)), in: 0...max(snapshot.maxPower, 1)) {
            Image(systemName: "bolt.fill")
        } currentValueLabel: {
            Text("\(Int(snapshot.totalPower.rounded()))").monospacedDigit()
        }
        .gaugeStyle(.accessoryCircular)
        .widgetAccentable()
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text("⚡︎ \(KCFormat.watts(snapshot.totalPower)) W")
                .font(.headline)
                .monospacedDigit()
                .widgetAccentable()
            if let topPort {
                Text("\(snapshot.chargingCount) charging · \(topPort.deviceName ?? topPort.name) \(Int(topPort.power.rounded())) W")
                    .font(.caption)
                    .lineLimit(1)
            } else {
                Text("\(snapshot.chargingCount) charging")
                    .font(.caption)
            }
        }
    }
}

struct IOSHeatmapWidgetView: View {
    let entry: ChargerEntry
    var overrideFamily: WidgetFamily? = nil
    @Environment(\.widgetFamily) private var envFamily

    private var family: WidgetFamily { overrideFamily ?? envFamily }

    var body: some View {
        Group {
            if entry.state == .needsSetup {
                KCWidgetSetupPrompt()
            } else {
                KCEnergyHeatmapWidget(
                    entry: entry.widgetEntry,
                    size: family == .systemLarge ? .large : .medium,
                    variant: .phone
                )
            }
        }
        .containerBackground(for: .widget) {
            KCWidgetSurface()
        }
        .widgetURL(URL(string: "kangcharge://home"))
    }
}
