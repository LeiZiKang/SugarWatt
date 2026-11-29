import SwiftUI
import Charts
import UIKit
import UniformTypeIdentifiers
import KangChargeCore
import KangChargeUI

extension WidgetBoardCanvas {
    // MARK: - 1x1 Compact Square Widgets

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

    var compactEquivalent: some View {
        let eq = EnergyEquivalentsCatalog.equivalents(forTotalWattHours: model.energySummary.totalWattHours, limit: 1).first
        return VStack(alignment: .leading, spacing: 6) {
            Image(systemName: eq?.symbol ?? "sparkles")
                .font(.title3)
                .foregroundStyle(KCStyle.accent)
            Spacer(minLength: 0)
            Text(eq.map { "≈ \($0.formattedAmount)" } ?? "—")
                .font(.system(size: 26, weight: .semibold, design: .rounded))
                .monospacedDigit()
            Text(eq?.title ?? "Energy Equivalent")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
    }

    // MARK: - 2x1 Full-Width Widgets

    var wideHero: some View {
        let fraction = snapshot.maxPower > 0 ? min(max(snapshot.totalPower / snapshot.maxPower, 0), 1) : 0
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 14) {
                ZStack {
                    Circle().stroke(Color.primary.opacity(0.08), lineWidth: 6)
                    Circle()
                        .trim(from: 0, to: fraction)
                        .stroke(KCStyle.accent, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    VStack(spacing: 0) {
                        Text("\(Int((fraction * 100).rounded()))%")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                        Text("\(Int(snapshot.maxPower))W")
                            .font(.system(size: 8.5, weight: .medium))
                            .foregroundStyle(.tertiary)
                    }
                }
                .frame(width: 60, height: 60)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(KCFormat.watts(snapshot.totalPower))
                            .font(.system(size: 42, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .lineLimit(1)
                        Text("W").font(.title3.weight(.medium)).foregroundStyle(.secondary)
                    }
                    Text("\(snapshot.chargingCount) charging · \(KCFormat.watts(max(snapshot.maxPower - snapshot.totalPower, 0))) W free")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                Spacer(minLength: 4)
                HStack(spacing: 4) {
                    Circle().fill(model.isOnline ? KCStyle.charging : .secondary).frame(width: 6, height: 6)
                    Text(model.isOnline ? "Live" : "Offline")
                }
                .font(.caption2.weight(.medium))
                .foregroundStyle(model.isOnline ? KCStyle.charging : .secondary)
            }

            if snapshot.history.count >= 2 {
                Chart(Array(snapshot.history.suffix(60)), id: \.date) { point in
                    AreaMark(x: .value("Time", point.date), y: .value("Power", point.watts))
                        .interpolationMethod(.catmullRom)
                        .foregroundStyle(LinearGradient(colors: [KCStyle.accent.opacity(0.24), KCStyle.accent.opacity(0.01)], startPoint: .top, endPoint: .bottom))
                    LineMark(x: .value("Time", point.date), y: .value("Power", point.watts))
                        .interpolationMethod(.catmullRom)
                        .foregroundStyle(KCStyle.accent)
                        .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round))
                }
                .chartXAxis(.hidden)
                .chartYAxis(.hidden)
                .frame(height: 54)
            }
        }
    }

    var widePorts: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Ports")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            ForEach(snapshot.ports) { port in
                let batteryFraction = model.pdStatus[port.index]?.batteryFraction
                HStack(spacing: 10) {
                    Button { onSelectPort(port) } label: {
                        HStack(spacing: 10) {
                            ZStack {
                                Circle()
                                    .fill(KCStyle.surfaceTile(for: colorScheme).opacity(port.isCharging ? 1.0 : 0.65))
                                Circle()
                                    .stroke(Color.primary.opacity(0.08), lineWidth: 1.8)
                                if let batteryFraction, port.isCharging {
                                    Circle()
                                        .trim(from: 0, to: batteryFraction)
                                        .stroke(KCStyle.charging, style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
                                        .rotationEffect(.degrees(-90))
                                }
                                Image(systemName: KCDeviceSymbol.systemName(for: port))
                                    .font(.system(size: 13.5, weight: .regular))
                                    .foregroundStyle(port.isCharging ? .primary : .tertiary)
                            }
                            .frame(width: 36, height: 36)

                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 5) {
                                    Text(port.deviceName ?? KCFormat.portDisplayName(port))
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(port.isCharging ? .primary : .secondary)
                                        .lineLimit(1)
                                    if port.deviceName != nil {
                                        Text(KCFormat.portDisplayName(port))
                                            .font(.system(size: 10, weight: .medium))
                                            .foregroundStyle(.tertiary)
                                            .padding(.horizontal, 5)
                                            .padding(.vertical, 1)
                                            .background(Capsule().fill(Color.primary.opacity(0.05)))
                                    }
                                    if let batteryFraction, port.isCharging {
                                        Text("\(Int((batteryFraction * 100).rounded()))%")
                                            .font(.caption2.weight(.semibold))
                                            .foregroundStyle(KCStyle.charging)
                                            .monospacedDigit()
                                    }
                                }
                                Text(port.isCharging
                                     ? "\(KCFormat.volts(port.voltage)) · \(KCFormat.amps(port.current))"
                                     : "Idle · Up to \(Int(port.maxPower)) W")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .monospacedDigit()
                            }
                            Spacer(minLength: 4)
                            VStack(alignment: .trailing, spacing: 3) {
                                Text(port.isCharging ? "\(KCFormat.watts(port.power)) W" : (port.enabled ? "Idle" : "Off"))
                                    .font(.subheadline.weight(.semibold))
                                    .monospacedDigit()
                                    .foregroundStyle(port.isCharging ? .primary : .tertiary)
                                PowerPressureMeter(
                                    watts: port.isCharging ? port.power : 0,
                                    maxWatts: port.maxPower,
                                    segments: 6,
                                    segmentWidth: 5.5,
                                    segmentHeight: 5.5,
                                    animated: ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] != "1"
                                )
                            }

                            Image(systemName: "chevron.right")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.quaternary)
                                .padding(.leading, 2)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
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
