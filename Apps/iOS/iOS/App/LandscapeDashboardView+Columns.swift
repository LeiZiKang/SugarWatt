import SwiftUI
import Charts
import UIKit
import KangChargeCore
import KangChargeUI

extension LandscapeDashboardView {
    func leftHeroColumn(_ snapshot: ChargerSnapshot) -> some View {
        let fraction = snapshot.maxPower > 0 ? snapshot.totalPower / snapshot.maxPower : 0
        return VStack(alignment: .leading, spacing: 12) {
            // Top bar: device name + status + quick controls
            HStack(spacing: 8) {
                Circle()
                    .fill(model.isOnline ? KCStyle.charging : .secondary)
                    .frame(width: 7, height: 7)
                Text(snapshot.deviceName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                if ChargerSource.isDemo {
                    Text("Sample")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.quaternary, in: Capsule())
                }
                Spacer(minLength: 4)
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        rightPanelRaw = rightPanel.next.rawValue
                    }
                } label: {
                    Image(systemName: rightPanel.icon)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(rightPanel != .ports ? KCStyle.charging : .secondary)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(Color.primary.opacity(0.08)))
                }
                .accessibilityLabel("Switch right panel: Ports, Calendar Heatmap, or Custom Widget Grid")

                Button {
                    keepAwake.toggle()
                } label: {
                    Image(systemName: keepAwake ? "sun.max.fill" : "moon.zzz")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(keepAwake ? KCStyle.accent : .secondary)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(Color.primary.opacity(0.08)))
                }
                .accessibilityLabel(keepAwake ? "Screen stays awake" : "Auto-lock enabled")

                Button {
                    oledBlack.toggle()
                } label: {
                    Image(systemName: oledBlack ? "circle.lefthalf.filled" : "circle.righthalf.filled")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(Color.primary.opacity(0.08)))
                }
                .accessibilityLabel("Toggle OLED dark mode")

                Button {
                    Task { await model.refresh() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(Color.primary.opacity(0.08)))
                }
                .accessibilityLabel("Refresh")
            }

            Spacer(minLength: 0)

            // Big StandBy power readout + circular load ring
            HStack(alignment: .center, spacing: 14) {
                ZStack {
                    Circle()
                        .stroke(Color.primary.opacity(0.10), lineWidth: 6.5)
                    Circle()
                        .trim(from: 0, to: min(max(fraction, 0), 1))
                        .stroke(KCStyle.accent, style: StrokeStyle(lineWidth: 6.5, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    VStack(spacing: 0) {
                        Text("\(Int((fraction * 100).rounded()))%")
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                        Text("\(Int(snapshot.maxPower))W")
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(.tertiary)
                            .monospacedDigit()
                    }
                }
                .frame(width: 66, height: 66)

                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text(KCFormat.watts(snapshot.totalPower))
                        .font(.system(size: 56, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText(value: snapshot.totalPower))
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                    Text("W")
                        .font(.title2.weight(.medium))
                        .foregroundStyle(.secondary)
                }
            }

            HStack(spacing: 10) {
                Text("\(snapshot.chargingCount) charging")
                Text("·").foregroundStyle(.tertiary)
                Text("\(KCFormat.watts(max(snapshot.maxPower - snapshot.totalPower, 0))) W free")
                Text("·").foregroundStyle(.tertiary)
                Text("Today \(KCFormat.energy(wattHours: model.energySummary.todayWattHours))")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .monospacedDigit()
            .lineLimit(1)
            .minimumScaleFactor(0.8)

            // Smooth power trend sparkline
            if snapshot.history.count >= 2 {
                Chart(Array(snapshot.history.suffix(60)), id: \.date) { point in
                    AreaMark(x: .value("Time", point.date), y: .value("Power", point.watts))
                        .interpolationMethod(.catmullRom)
                        .foregroundStyle(
                            LinearGradient(
                                colors: [KCStyle.accent.opacity(0.28), KCStyle.accent.opacity(0.01)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    LineMark(x: .value("Time", point.date), y: .value("Power", point.watts))
                        .interpolationMethod(.catmullRom)
                        .foregroundStyle(KCStyle.accent)
                        .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round))
                }
                .chartXAxis(.hidden)
                .chartYAxis(.hidden)
                .frame(height: 62)
            }

            // Bottom mode & thermal pills
            HStack(spacing: 8) {
                if let strategy = model.strategy {
                    Label(strategy.localizedName, systemImage: strategy.symbol)
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(Color.primary.opacity(0.08)))
                }
                Label(model.thermal.localizedName, systemImage: model.thermal.symbol)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(Color.primary.opacity(0.08)))
                Spacer()
                if keepAwake {
                    Text("AWAKE")
                        .font(.system(size: 9, weight: .semibold))
                        .tracking(0.8)
                        .foregroundStyle(KCStyle.accent.opacity(0.85))
                }
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(cardBg))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(borderStroke, lineWidth: 0.75))
    }

    func rightHeatmapColumn() -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Daily Energy")
                        .font(.headline)
                    Text("Hardware-metered charging calendar")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                HStack(spacing: 14) {
                    VStack(alignment: .trailing, spacing: 1) {
                        Text(KCFormat.energy(wattHours: model.energySummary.todayWattHours))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(KCStyle.charging)
                            .monospacedDigit()
                        Text("Today")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    VStack(alignment: .trailing, spacing: 1) {
                        Text(KCFormat.energy(wattHours: model.energySummary.last7DaysWattHours))
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()
                        Text("7 Days")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    VStack(alignment: .trailing, spacing: 1) {
                        Text("\(model.energySummary.currentStreak)d")
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()
                        Text("Streak")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            EnergyHeatmapView(
                summary: model.energySummary,
                tint: KCStyle.charging,
                cellSpacing: 4,
                cornerRadius: 3.5,
                maxCellSize: 16,
                interactive: true,
                showLegend: true,
                showHeader: false,
                showAxisLabels: true
            )

            Spacer(minLength: 0)

            let eqs = EnergyEquivalentsCatalog.equivalents(forTotalWattHours: model.energySummary.totalWattHours, limit: 3)
            if !eqs.isEmpty {
                HStack(spacing: 10) {
                    ForEach(eqs) { item in
                        HStack(spacing: 6) {
                            Image(systemName: item.symbol)
                                .font(.caption)
                                .foregroundStyle(KCStyle.accent)
                            VStack(alignment: .leading, spacing: 0) {
                                Text("≈ \(item.formattedAmount) \(item.unit)")
                                    .font(.caption.weight(.semibold))
                                    .monospacedDigit()
                                    .lineLimit(1)
                                Text(item.title)
                                    .font(.system(size: 9.5))
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 7)
                        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.primary.opacity(0.05)))
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(cardBg))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(borderStroke, lineWidth: 0.75))
    }
}
