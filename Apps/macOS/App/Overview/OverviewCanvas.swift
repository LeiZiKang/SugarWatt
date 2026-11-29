import SwiftUI
import Charts
import KangChargeCore
import KangChargeUI

// MARK: - Overview Canvas (Borderless Editorial Layout)

struct OverviewCanvas: View {
    var onSelectPort: (PortSnapshot) -> Void

    var body: some View {
        GeometryReader { geo in
            ScrollView {
                OverviewBody(onSelectPort: onSelectPort, isWideLayout: geo.size.width >= 1060)
            }
        }
    }
}

struct OverviewBody: View {
    @EnvironmentObject private var store: ChargerStore
    @EnvironmentObject private var updater: UpdateChecker
    var onSelectPort: (PortSnapshot) -> Void
    var isWideLayout: Bool = false

    private var fraction: Double {
        store.maxPower > 0 ? store.totalPower / store.maxPower : 0
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            if case .available(let version, let url, _) = updater.status {
                UpdateBanner(version: version, url: url)
            }

            // Editorial page title
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L("Overview", "总览"))
                        .font(.system(size: 26, weight: .bold))
                    Text(overviewSubtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }

                // Borderless hero power (circular ring gauge) + live curve
                HStack(alignment: .center, spacing: 32) {
                    VStack(alignment: .leading, spacing: 14) {
                        HStack(alignment: .center, spacing: 18) {
                            ZStack {
                                Circle()
                                    .stroke(Color.primary.opacity(0.08), lineWidth: 7)
                                Circle()
                                    .trim(from: 0, to: fraction)
                                    .stroke(
                                        KCStyle.accent,
                                        style: StrokeStyle(lineWidth: 7, lineCap: .round)
                                    )
                                    .rotationEffect(.degrees(-90))
                                    .animation(.easeInOut(duration: 0.35), value: fraction)
                                VStack(spacing: 0) {
                                    Text("\(Int((fraction * 100).rounded()))%")
                                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                                        .monospacedDigit()
                                    Text(L("of \(Int(store.maxPower))W", "/ \(Int(store.maxPower))W"))
                                        .font(.system(size: 9.5, weight: .medium))
                                        .foregroundStyle(.tertiary)
                                        .monospacedDigit()
                                }
                            }
                            .frame(width: 76, height: 76)

                            VStack(alignment: .leading, spacing: 4) {
                                HStack(alignment: .firstTextBaseline, spacing: 4) {
                                    Text(KCFormat.watts(store.totalPower))
                                        .font(.system(size: 50, weight: .medium, design: .rounded))
                                        .monospacedDigit()
                                        .contentTransition(.numericText(value: store.totalPower))
                                    Text("W")
                                        .font(.system(size: 20, weight: .regular, design: .rounded))
                                        .foregroundStyle(.secondary)
                                }
                                Text(L(
                                    "\(KCFormat.watts(max(store.maxPower - store.totalPower, 0))) W headroom free",
                                    "剩余可用余量 \(KCFormat.watts(max(store.maxPower - store.totalPower, 0))) W"
                                ))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                            }
                        }

                        HStack(spacing: 22) {
                            EditorialStat(label: L("Charging", "充电中"), value: "\(store.snapshot?.chargingCount ?? 0) of \(store.facts.ports.count)")
                            EditorialStat(label: L("Session", "本次累计"), value: store.sessionEnergyMwh > 0 ? KCFormat.energy(mWh: store.sessionEnergyMwh) : "—")
                            EditorialStat(label: L("Today", "今日用电"), value: KCFormat.energy(wattHours: store.energySummary.todayWattHours))
                        }
                    }
                    .frame(width: 316, alignment: .leading)

                    liveChart
                        .frame(maxWidth: .infinity)
                }

                Divider().opacity(0.6)

                // Ports stream — on wide canvases, pair with cumulative Energy by Port donut on the right
                if isWideLayout {
                    HStack(alignment: .top, spacing: 28) {
                        portsSection
                            .frame(maxWidth: .infinity, alignment: .leading)

                        Divider()
                            .opacity(0.45)

                        PortEnergyDonutChart(shares: store.energyAnalytics.portShares)
                            .frame(width: 320, alignment: .leading)
                    }
                } else {
                    portsSection
                }

                Divider().opacity(0.6)

                // Daily Energy Heatmap integrated cleanly on canvas
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(L("Daily Energy", "每日用电量"))
                            .font(.title3.weight(.semibold))
                        Spacer()
                        if EnergyLedger.shared.isCloudAvailable && AppConfig.iCloudEnergySyncEnabled {
                            Label(L("Synced via iCloud", "iCloud 同步"), systemImage: "icloud")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } else {
                            Text(L("Last 46 weeks", "近 46 周"))
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                        }
                    }

                    EnergyHeatmapView(
                        summary: EnergySummary(
                            days: Array(store.energySummary.days.suffix(46 * 7)),
                            todayKey: store.energySummary.days.last?.dayKey ?? ""
                        ),
                        tint: KCStyle.charging,
                        cellSpacing: 3.5,
                        cornerRadius: 3,
                        maxCellSize: 13.5,
                        interactive: true,
                        showLegend: true,
                        showHeader: true
                    )
                }
            }
            .padding(.horizontal, 32)
            .padding(.top, 24)
            .padding(.bottom, 92) // Breathing room above floating glass bar
            .frame(maxWidth: 1280, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .center)
    }

    private var portsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(L("Ports", "端口"))
                    .font(.title3.weight(.semibold))
                Spacer()
                Text(L("Select a port for PD & cable telemetry", "点按任意端口查看 PD 协议与线材详情"))
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }

            VStack(spacing: 2) {
                ForEach(store.ports) { port in
                    KCPortRow(
                        port: port,
                        variant: .mac,
                        batteryFraction: store.pd[port.index]?.batteryFraction,
                        isBusy: store.busy.contains("port-\(port.index)"),
                        onSelect: { onSelectPort(port) },
                        onSetPower: { store.setPort(port.index, on: $0) }
                    )
                }
            }
        }
    }

    private var overviewSubtitle: String {
        var parts = [store.facts.localizedName]
        if let version = store.info?.appVersion { parts.append("Firmware \(version)") }
        if let updated = store.lastUpdated {
            parts.append(L("Updated \(updated.formatted(date: .omitted, time: .shortened))", "更新于 \(updated.formatted(date: .omitted, time: .shortened))"))
        }
        return parts.joined(separator: " · ")
    }

    @ViewBuilder
    private var liveChart: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(L("Live Load", "实时曲线"))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                Spacer()
                if let peak = store.totalHistory.map(\.watts).max(), peak > 0 {
                    Text(L("Peak \(KCFormat.watts(peak)) W", "峰值 \(KCFormat.watts(peak)) W"))
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .monospacedDigit()
                }
            }

            if store.totalHistory.count >= 2 {
                let peakY = max((store.totalHistory.map(\.watts).max() ?? 100) * 1.25, 40)
                Chart(store.totalHistory, id: \.date) { point in
                    AreaMark(x: .value("Time", point.date), y: .value("Watts", point.watts))
                        .interpolationMethod(.catmullRom)
                        .foregroundStyle(
                            LinearGradient(
                                colors: [KCStyle.accent.opacity(0.18), KCStyle.accent.opacity(0.0)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    LineMark(x: .value("Time", point.date), y: .value("Watts", point.watts))
                        .interpolationMethod(.catmullRom)
                        .foregroundStyle(KCStyle.accent)
                        .lineStyle(StrokeStyle(lineWidth: 1.8, lineCap: .round))
                }
                .chartYScale(domain: 0...peakY)
                .chartXAxis(.hidden)
                .chartYAxis {
                    AxisMarks(position: .trailing, values: .automatic(desiredCount: 3)) { value in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                            .foregroundStyle(Color.primary.opacity(0.07))
                        AxisValueLabel {
                            if let w = value.as(Double.self), w > 0 {
                                Text("\(Int(w)) W")
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                                    .monospacedDigit()
                            }
                        }
                    }
                }
                .frame(height: 138)
            } else {
                Text(L("Collecting live readings…", "正在采集数据…"))
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 138)
            }
        }
    }
}
