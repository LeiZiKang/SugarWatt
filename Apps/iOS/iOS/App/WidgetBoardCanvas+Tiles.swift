import SwiftUI
import Charts
import UIKit
import UniformTypeIdentifiers
import KangChargeCore
import KangChargeUI

extension WidgetBoardCanvas {
    // MARK: - Shared tiles (pixel-identical to KCWidgetTileContent on .phone)

    var boardData: KCWidgetBoardData {
        KCWidgetBoardData(
            snapshot: snapshot,
            energySummary: model.energySummary,
            energyAnalytics: model.energyAnalytics,
            isOnline: model.isOnline,
            batteryByPort: model.pdStatus.compactMapValues(\.batteryFraction),
            strategy: model.strategy,
            thermal: model.thermal,
            busyPorts: model.busyPorts
        )
    }

    func sharedTile(_ item: HomeModuleItem) -> some View {
        KCWidgetTileContent(kind: item.module, span: item.span, platform: .phone, data: boardData)
    }

    // MARK: - 1x1 Compact Square Widgets (iOS-specific visuals)

    var compactPowerRing: some View {
        let fraction = snapshot.maxPower > 0 ? min(max(snapshot.totalPower / snapshot.maxPower, 0), 1) : 0
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Power", systemImage: "bolt.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(KCStyle.accent)
                Spacer()
                Circle()
                    .fill(model.isOnline ? KCStyle.charging : .secondary)
                    .frame(width: 6, height: 6)
            }
            Spacer(minLength: 0)
            HStack(spacing: 10) {
                ZStack {
                    Circle().stroke(Color.primary.opacity(0.09), lineWidth: 5)
                    Circle()
                        .trim(from: 0, to: fraction)
                        .stroke(KCStyle.accent, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text("\(Int((fraction * 100).rounded()))%")
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                }
                .frame(width: 46, height: 46)

                VStack(alignment: .leading, spacing: 1) {
                    Text("\(KCFormat.watts(snapshot.totalPower)) W")
                        .font(.system(size: 20, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .minimumScaleFactor(0.75)
                        .lineLimit(1)
                    Text("of \(Int(snapshot.maxPower))W")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            }
            Spacer(minLength: 0)
            Text("\(snapshot.chargingCount) ports active")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    var compactTodayEnergy: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label("Today", systemImage: "flame.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(KCStyle.charging)
                Spacer()
                Text("\(model.energySummary.currentStreak)d")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            Spacer(minLength: 0)
            Text(KCFormat.energy(wattHours: model.energySummary.todayWattHours))
                .font(.system(size: 28, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .minimumScaleFactor(0.7)
                .lineLimit(1)
            Text("7d · \(KCFormat.energy(wattHours: model.energySummary.last7DaysWattHours))")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .monospacedDigit()
            Spacer(minLength: 0)
            Text("Total \(KCFormat.energy(wattHours: model.energySummary.totalWattHours))")
                .font(.caption2)
                .foregroundStyle(.tertiary)
                .monospacedDigit()
        }
    }

    // MARK: - 2x1 Full-Width Widgets (iOS-specific visuals)

    var widePorts: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Ports")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            ForEach(snapshot.ports) { port in
                KCPortRow(
                    port: port,
                    variant: .phone,
                    batteryFraction: model.pdStatus[port.index]?.batteryFraction,
                    animatedMeter: ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] != "1",
                    onSelect: { onSelectPort(port) }
                )
                if port.index != snapshot.ports.last?.index {
                    Divider().opacity(0.45)
                }
            }
        }
    }

    var wideHeatmap: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Daily Energy")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                NavigationLink {
                    EnergyAnalyticsView().environmentObject(model)
                } label: {
                    Text("Charts ›")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(KCStyle.accent)
                }
            }
            EnergyHeatmapView(
                summary: model.energySummary,
                tint: KCStyle.charging,
                cellSpacing: 3.5,
                cornerRadius: 3,
                interactive: true,
                showLegend: true,
                showHeader: true,
                showAxisLabels: true
            )
        }
    }

    var wideControls: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Charging Mode")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text(model.strategy?.localizedName ?? "Smart")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(KCStyle.accent)
            }
            Picker("Thermal", selection: Binding(
                get: { model.thermal },
                set: { value in Task { await model.setThermal(value) } }
            )) {
                ForEach(TemperatureMode.allCases) { Text($0.localizedName).tag($0) }
            }
            .pickerStyle(.segmented)
        }
    }
}
