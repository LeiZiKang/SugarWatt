import SwiftUI
import WidgetKit
import KangChargeCore
import KangChargeUI

/// One Daily Energy heatmap widget for macOS and iOS (`variant` tunes week window & cell size).
public struct KCEnergyHeatmapWidget: View {
    public enum Size: Sendable { case medium, large }

    public let entry: KCWidgetEntry
    public let size: Size
    public let variant: KCWidgetVariant

    public init(entry: KCWidgetEntry, size: Size, variant: KCWidgetVariant) {
        self.entry = entry
        self.size = size
        self.variant = variant
    }

    private func trimmed(weeks: Int) -> EnergySummary {
        EnergySummary(days: Array(entry.energySummary.days.suffix(weeks * 7)), todayKey: entry.energySummary.days.last?.dayKey ?? "")
    }

    public var body: some View {
        switch size {
        case .medium: medium
        case .large: large
        }
    }

    private var medium: some View {
        let summary = trimmed(weeks: variant.heatmapWeeks.medium)
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label(String(localized: "Daily Energy", bundle: .module), systemImage: "bolt.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.primary)
                Spacer()
                Text(KCFormat.energy(wattHours: summary.todayWattHours))
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(KCStyle.charging)
            }
            EnergyHeatmapView(
                summary: summary,
                tint: KCStyle.charging,
                cellSpacing: 2.5,
                cornerRadius: 2.5,
                maxCellSize: variant.heatmapMaxCell.medium,
                interactive: false,
                showLegend: false,
                showHeader: false,
                showAxisLabels: false
            )
            HStack {
                Text(String(localized: "7d \(KCFormat.energy(wattHours: summary.last7DaysWattHours))", bundle: .module))
                Spacer()
                Text(String(localized: "Total \(KCFormat.energy(wattHours: summary.totalWattHours))", bundle: .module))
            }
            .font(.caption2)
            .foregroundStyle(.secondary)
            .monospacedDigit()
        }
    }

    private var large: some View {
        let summary = trimmed(weeks: variant.heatmapWeeks.large)
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(String(localized: "Daily Energy", bundle: .module)).font(.headline)
                    Text(entry.snapshot.deviceName).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(KCFormat.energy(wattHours: summary.todayWattHours))
                        .font(.title3.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(KCStyle.charging)
                    Text(String(localized: "Today", bundle: .module)).font(.caption2).foregroundStyle(.secondary)
                }
            }
            EnergyHeatmapView(
                summary: summary,
                tint: KCStyle.charging,
                cellSpacing: 3,
                cornerRadius: 3,
                maxCellSize: variant.heatmapMaxCell.large,
                interactive: false,
                showLegend: true,
                showHeader: false,
                showAxisLabels: false
            )
            Divider().opacity(0.6)
            HStack {
                stat(String(localized: "Last 7 Days", bundle: .module), KCFormat.energy(wattHours: summary.last7DaysWattHours), alignment: .leading)
                Spacer()
                stat(String(localized: "Peak Day", bundle: .module), KCFormat.energy(wattHours: summary.peakWattHours), alignment: .leading)
                Spacer()
                stat(String(localized: "Streak", bundle: .module), String(localized: "\(summary.currentStreak) days", bundle: .module), alignment: .trailing)
            }
        }
    }

    private func stat(_ title: String, _ value: String, alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 2) {
            Text(title).font(.caption2).foregroundStyle(.secondary)
            Text(value).font(.callout.weight(.semibold)).monospacedDigit()
        }
    }
}

#Preview("Heatmap Widget · mac vs phone") {
    let entry = KCWidgetEntry.demo()
    return VStack(alignment: .leading, spacing: 20) {
        ForEach([KCWidgetVariant.mac, .phone], id: \.self) { variant in
            HStack(alignment: .top, spacing: 20) {
                KCEnergyHeatmapWidget(entry: entry, size: .medium, variant: variant)
                    .padding(16).frame(width: 364, height: 170).background(KCWidgetSurface())
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                KCEnergyHeatmapWidget(entry: entry, size: .large, variant: variant)
                    .padding(16).frame(width: 364, height: 382).background(KCWidgetSurface())
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            }
        }
    }
    .padding(24)
}

