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
    /// false in StandBy (and on tinted Home Screens): the system removes our background.
    @Environment(\.showsWidgetContainerBackground) private var showsBackground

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
                    if showsBackground {
                        KCSmallPowerWidget(entry: kcEntry)
                    } else {
                        standBySmall
                    }
                }
            }
        }
        .opacity(stale ? 0.65 : 1)
        .containerBackground(for: .widget) {
            KCWidgetSurface()
        }
        .widgetURL(URL(string: "kangcharge://home"))
    }

    // MARK: - StandBy (small widget without its background)

    /// Full-bleed big number for StandBy: legible from across the desk, red-tinted at night
    /// through `widgetAccentable`, and the digits roll between timeline entries.
    private var standBySmall: some View {
        VStack(alignment: .leading, spacing: 2) {
            Label("Power", systemImage: "bolt.fill")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .widgetAccentable()
            Spacer(minLength: 0)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(KCFormat.watts(snapshot.totalPower))
                    .font(.system(size: 52, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                    .contentTransition(.numericText(value: snapshot.totalPower))
                    .widgetAccentable()
                Text("W")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            if let mode = AppConfig.lastStrategy {
                Label(mode.shortName, systemImage: mode.symbol)
                    .font(.footnote.weight(.semibold))
                    .lineLimit(1)
            }
            Text(stale ? String(localized: "Updated \(snapshot.fetchedAt.formatted(.relative(presentation: .named)))")
                       : String(localized: "\(snapshot.chargingCount) charging"))
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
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
