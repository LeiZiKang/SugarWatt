import SwiftUI
import Charts
import KangChargeCore

/// Renders the body of one board widget. Defined once, used by both the macOS Bento Overview
/// and the iOS Widget Board.
public struct KCWidgetTileContent: View {
    public let kind: KCWidgetKind
    public let span: KCWidgetSpan
    public let platform: KCWidgetPlatform
    public let data: KCWidgetBoardData
    public var actions: KCWidgetBoardActions

    @Environment(\.colorScheme) private var colorScheme

    public init(kind: KCWidgetKind, span: KCWidgetSpan, platform: KCWidgetPlatform, data: KCWidgetBoardData, actions: KCWidgetBoardActions = .init()) {
        self.kind = kind
        self.span = span
        self.platform = platform
        self.data = data
        self.actions = actions
    }

    private var snapshot: ChargerSnapshot { data.snapshot }
    private var fraction: Double {
        snapshot.maxPower > 0 ? min(max(snapshot.totalPower / snapshot.maxPower, 0), 1) : 0
    }

    public var body: some View {
        switch kind {
        case .powerRing: powerRing
        case .todayEnergy: todayEnergy
        case .hero: hero
        case .ports: ports
        case .heatmap: heatmap
        case .equivalents:
            if span == .compact { compactEquivalent } else { EnergyEquivalentsCard(totalWattHours: data.energySummary.totalWattHours) }
        case .portDonut: PortEnergyDonutChart(shares: data.energyAnalytics.portShares)
        case .rhythm: EnergyTimePatternChart(analytics: data.energyAnalytics)
        case .controls: controls
        }
    }

    // MARK: - Shared header

    private func tileHeader(_ title: String, symbol: String, tint: Color, @ViewBuilder trailing: () -> some View = { EmptyView() }) -> some View {
        HStack {
            Label(title, systemImage: symbol)
                .font(.caption.weight(.semibold))
                .foregroundStyle(tint)
            Spacer()
            trailing()
        }
    }

    /// Load indicator: the user's car-style gauge on Mac / iPhone, the classic ring on watchOS.
    @ViewBuilder
    private func ring(size: CGFloat, lineWidth: CGFloat, showsBudget: Bool) -> some View {
        #if os(watchOS)
        ZStack {
            Circle().stroke(Color.primary.opacity(0.08), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: fraction)
                .stroke(KCStyle.accent, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut(duration: 0.35), value: fraction)
            VStack(spacing: 0) {
                Text("\(Int((fraction * 100).rounded()))%")
                    .font(.system(size: size * 0.22, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                if showsBudget {
                    Text("\(Int(snapshot.maxPower))W")
                        .font(.system(size: size * 0.14, weight: .medium))
                        .foregroundStyle(.tertiary)
                }
            }
        }
        .frame(width: size, height: size)
        #else
        // A needle dial reads a little smaller than a full ring, so give it ~15 % more room.
        KCStoredPowerGauge(watts: snapshot.totalPower, maxWatts: snapshot.maxPower)
            .frame(width: size * 1.15, height: size * 1.15)
        #endif
    }

    // MARK: - 1×1 widgets

    @ViewBuilder
    private var powerRing: some View {
        if platform == .mac {
            macPowerCard
        } else {
            phonePowerRing
        }
    }

    private var phonePowerRing: some View {
        VStack(alignment: .leading, spacing: 8) {
            tileHeader(L("Power", "功率"), symbol: "bolt.fill", tint: KCStyle.accent) {
                Circle()
                    .fill(data.isOnline ? KCStyle.charging : .secondary)
                    .frame(width: 6, height: 6)
            }
            Spacer(minLength: 0)
            HStack(spacing: 12) {
                ring(size: span == .wide ? 60 : 50, lineWidth: 5.5, showsBudget: false)
                VStack(alignment: .leading, spacing: 1) {
                    Text("\(KCFormat.watts(snapshot.totalPower)) W")
                        .font(.system(size: 22, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .minimumScaleFactor(0.75)
                        .lineLimit(1)
                        .contentTransition(.numericText(value: snapshot.totalPower))
                    Text(L("\(KCFormat.watts(max(snapshot.maxPower - snapshot.totalPower, 0))) W free", "余量 \(KCFormat.watts(max(snapshot.maxPower - snapshot.totalPower, 0))) W"))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            }
            Spacer(minLength: 0)
            Text(L("\(snapshot.chargingCount) of \(snapshot.ports.count) ports charging", "\(snapshot.chargingCount) / \(snapshot.ports.count) 口充电中"))
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    /// Desktop-density Power instrument tile for macOS Bento:
    /// large budget ring + live wattage + interactive load chart (axes when wide, hover readout always) + 3-stat strip.
    private var macPowerCard: some View {
        let sessionMwh = snapshot.ports.compactMap(\.sessionChargeMwh).reduce(0, +)
        let historyPoints = Array(snapshot.history.suffix(60))
        let headroom = max(snapshot.maxPower - snapshot.totalPower, 0)
        let isWide = span == .wide

        return VStack(alignment: .leading, spacing: 14) {
            tileHeader(L("Live Power", "实时功率"), symbol: "bolt.fill", tint: KCStyle.accent) {
                HStack(spacing: 5) {
                    Circle()
                        .fill(data.isOnline ? KCStyle.charging : .secondary)
                        .frame(width: 6, height: 6)
                    Text(data.isOnline ? L("Live", "在线") : L("Offline", "离线"))
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(data.isOnline ? KCStyle.charging : .secondary)
                }
            }

            // Hero ring + large desktop wattage readout
            HStack(alignment: .center, spacing: 16) {
                ring(size: 74, lineWidth: 6.5, showsBudget: true)
                VStack(alignment: .leading, spacing: 3) {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(KCFormat.watts(snapshot.totalPower))
                            .font(.system(size: 38, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .minimumScaleFactor(0.75)
                            .lineLimit(1)
                            .contentTransition(.numericText(value: snapshot.totalPower))
                        Text("W")
                            .font(.callout.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                    Text(L("\(KCFormat.watts(headroom)) W headroom free", "剩余可用余量 \(KCFormat.watts(headroom)) W"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            }

            // Live load trend curve — shows full Y/X axes automatically whenever rendered wide (2×1 or stretched row)
            if historyPoints.count >= 2 {
                LiveLoadChart(
                    points: historyPoints,
                    color: KCStyle.accent,
                    showAxes: isWide ? true : nil,
                    autoAxesMinWidth: 380,
                    height: isWide ? 116 : 72
                )
            }

            Spacer(minLength: 0)

            Divider().opacity(0.45)

            // Bottom telemetry strip
            HStack(spacing: 0) {
                EditorialStat(
                    label: L("Charging", "充电中"),
                    value: "\(snapshot.chargingCount) / \(snapshot.ports.count)"
                )
                .frame(maxWidth: .infinity, alignment: .leading)

                EditorialStat(
                    label: L("Session", "本次累计"),
                    value: sessionMwh > 0 ? KCFormat.energy(mWh: sessionMwh) : "—"
                )
                .frame(maxWidth: .infinity, alignment: .leading)

                EditorialStat(
                    label: L("Today", "今日用电"),
                    value: KCFormat.energy(wattHours: data.energySummary.todayWattHours)
                )
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private var todayEnergy: some View {
        VStack(alignment: .leading, spacing: 6) {
            tileHeader(L("Today", "今日"), symbol: "flame.fill", tint: KCStyle.charging) {
                Text(L("\(data.energySummary.currentStreak)d streak", "连续 \(data.energySummary.currentStreak) 天"))
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            Spacer(minLength: 0)
            Text(KCFormat.energy(wattHours: data.energySummary.todayWattHours))
                .font(.system(size: 28, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .minimumScaleFactor(0.7)
                .lineLimit(1)
            Text(L("7d · \(KCFormat.energy(wattHours: data.energySummary.last7DaysWattHours))", "近 7 天 · \(KCFormat.energy(wattHours: data.energySummary.last7DaysWattHours))"))
                .font(.caption2)
                .foregroundStyle(.secondary)
                .monospacedDigit()
            Spacer(minLength: 0)
            Text(L("Total \(KCFormat.energy(wattHours: data.energySummary.totalWattHours))", "累计 \(KCFormat.energy(wattHours: data.energySummary.totalWattHours))"))
                .font(.caption2)
                .foregroundStyle(.tertiary)
                .monospacedDigit()
        }
    }

    private var compactEquivalent: some View {
        let eq = EnergyEquivalentsCatalog.equivalents(forTotalWattHours: data.energySummary.totalWattHours, limit: 1).first
        return VStack(alignment: .leading, spacing: 6) {
            Image(systemName: eq?.symbol ?? "sparkles")
                .font(.title3)
                .foregroundStyle(KCStyle.accent)
            Spacer(minLength: 0)
            Text(eq.map { "≈ \($0.formattedAmount)" } ?? "—")
                .font(.system(size: 26, weight: .semibold, design: .rounded))
                .monospacedDigit()
            Text(eq?.title ?? L("Energy Equivalent", "趣味换算"))
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
    }

    // MARK: - 2×1 widgets

    private var hero: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 14) {
                ring(size: 60, lineWidth: 6, showsBudget: true)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(KCFormat.watts(snapshot.totalPower))
                            .font(.system(size: 42, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .lineLimit(1)
                            .contentTransition(.numericText(value: snapshot.totalPower))
                        Text("W").font(.title3.weight(.medium)).foregroundStyle(.secondary)
                    }
                    Text(L("\(snapshot.chargingCount) charging · \(KCFormat.watts(max(snapshot.maxPower - snapshot.totalPower, 0))) W free",
                           "\(snapshot.chargingCount) 口充电 · 余量 \(KCFormat.watts(max(snapshot.maxPower - snapshot.totalPower, 0))) W"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                Spacer(minLength: 4)
                HStack(spacing: 4) {
                    Circle().fill(data.isOnline ? KCStyle.charging : .secondary).frame(width: 6, height: 6)
                    Text(data.isOnline ? L("Live", "在线") : L("Offline", "离线"))
                }
                .font(.caption2.weight(.medium))
                .foregroundStyle(data.isOnline ? KCStyle.charging : .secondary)
            }

            if snapshot.history.count >= 2 {
                if platform == .mac {
                    LiveLoadChart(
                        points: Array(snapshot.history.suffix(60)),
                        color: KCStyle.accent,
                        showAxes: true,
                        height: 108
                    )
                } else {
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
    }

    private var ports: some View {
        VStack(alignment: .leading, spacing: platform == .mac ? 4 : 10) {
            tileHeader(L("Ports", "端口"), symbol: "cable.connector", tint: .secondary) {
                Text(L("\(snapshot.chargingCount) / \(snapshot.ports.count) charging", "\(snapshot.chargingCount) / \(snapshot.ports.count) 充电中"))
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .monospacedDigit()
            }
            ForEach(snapshot.ports) { port in
                let select: (() -> Void)? = actions.onSelectPort.map { handler in { handler(port) } }
                let power: ((Bool) -> Void)? = actions.onSetPortPower.map { handler in { handler(port, $0) } }
                KCPortRow(
                    port: port,
                    variant: platform == .mac ? .mac : .phone,
                    batteryFraction: data.batteryByPort[port.index],
                    isBusy: data.busyPorts.contains(port.index),
                    onSelect: select,
                    onSetPower: platform == .mac ? power : nil
                )
                if platform == .phone, port.index != snapshot.ports.last?.index {
                    Divider().opacity(0.45)
                }
            }
        }
    }

    private var heatmap: some View {
        let weeks = platform == .mac ? 30 : 26
        let trimmed = EnergySummary(days: Array(data.energySummary.days.suffix(weeks * 7)), todayKey: data.energySummary.days.last?.dayKey ?? "")
        return VStack(alignment: .leading, spacing: 10) {
            tileHeader(L("Daily Energy", "每日用电"), symbol: "calendar", tint: .secondary) {
                if let open = actions.onOpenAnalytics {
                    Button(L("Charts ›", "图表 ›"), action: open)
                        .buttonStyle(.plain)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(KCStyle.accent)
                } else {
                    Text(L("Today \(KCFormat.energy(wattHours: trimmed.todayWattHours))", "今日 \(KCFormat.energy(wattHours: trimmed.todayWattHours))"))
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .monospacedDigit()
                }
            }
            EnergyHeatmapView(
                summary: trimmed,
                tint: KCStyle.charging,
                cellSpacing: 3.5,
                cornerRadius: 3,
                maxCellSize: platform == .mac ? 14 : 20,
                interactive: true,
                showLegend: true,
                showHeader: false,
                showAxisLabels: true
            )
        }
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: 10) {
            tileHeader(L("Charging Mode", "充电模式"), symbol: "slider.horizontal.3", tint: .secondary) {
                Text(data.strategy?.localizedName ?? L("Smart", "自由流"))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(KCStyle.accent)
            }
            if span == .compact {
                Spacer(minLength: 0)
                Image(systemName: (data.strategy ?? .fast).symbol)
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundStyle(KCStyle.accent)
                Text(data.thermal?.localizedName ?? "—")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            } else {
                thermalPicker
            }
        }
    }

    @ViewBuilder
    private var thermalPicker: some View {
        #if os(watchOS)
        Text(data.thermal?.localizedName ?? "—").font(.caption)
        #else
        Picker(L("Thermal", "温控"), selection: Binding(
            get: { data.thermal ?? .power },
            set: { actions.onSetThermal?($0) }
        )) {
            ForEach(TemperatureMode.allCases) { Text($0.localizedName).tag($0) }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        #endif
    }
}
