import WidgetKit
import SwiftUI
import AppIntents
import KangChargeCore
import KangChargeUI
import KangChargeWidgetUI

struct ChargerEntry: TimelineEntry {
    var date: Date
    var snapshot: ChargerSnapshot
    var energySummary: EnergySummary
    var isStale: Bool
    var errorMessage: String?
    var needsSetup = false
    var batteryByPort: [Int: Double] = PortBatteryCache.load()

    var widgetEntry: KCWidgetEntry {
        KCWidgetEntry(
            date: date,
            snapshot: snapshot,
            energySummary: energySummary,
            isStale: isStale,
            needsSetup: needsSetup,
            errorMessage: errorMessage,
            batteryByPort: batteryByPort
        )
    }
}

struct ChargerWidgetView: View {
    @Environment(\.widgetFamily) private var family
    var entry: ChargerEntry

    var body: some View {
        let kcEntry = entry.widgetEntry
        Group {
            if entry.needsSetup {
                KCWidgetSetupPrompt()
            } else {
                switch family {
                case .systemSmall:
                    KCSmallPowerWidget(entry: kcEntry)
                case .systemMedium:
                    KCMediumPowerWidget(entry: kcEntry)
                default:
                    KCLargePowerWidget(entry: kcEntry) {
                        Button(intent: RefreshChargerIntent()) {
                            Image(systemName: "arrow.clockwise")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                    } portAccessory: { port in
                        Button(intent: SetPortPowerIntent(portIndex: port.index, turnOn: !port.enabled)) {
                            PortSwitch(isOn: port.enabled, style: .widget)
                        }
                        .buttonStyle(.plain)
                        .widgetAccentable()
                    }
                }
            }
        }
        .opacity(entry.isStale && !entry.needsSetup ? 0.65 : 1)
        .containerBackground(for: .widget) {
            KCWidgetSurface()
        }
    }
}

struct MacHeatmapWidgetView: View {
    @Environment(\.widgetFamily) private var family
    var entry: ChargerEntry

    var body: some View {
        Group {
            if entry.needsSetup {
                KCWidgetSetupPrompt()
            } else {
                KCEnergyHeatmapWidget(
                    entry: entry.widgetEntry,
                    size: family == .systemLarge ? .large : .medium,
                    variant: .mac
                )
            }
        }
        .containerBackground(for: .widget) {
            KCWidgetSurface()
        }
    }
}
