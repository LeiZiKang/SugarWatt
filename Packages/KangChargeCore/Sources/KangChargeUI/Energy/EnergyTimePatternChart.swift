import SwiftUI
import KangChargeCore

// MARK: - 2. Reusable Time Pattern Line/Area Chart (By Hour / By Weekday)

public enum EnergyTimeGranularity: String, CaseIterable, Identifiable {
    case hourly
    case weekday

    public var id: String { rawValue }
}

/// Time-distribution Area/Line Chart with a segmented toggle between Hourly (0-23h) and Weekday (Mon-Sun),
/// plus an automatic peak-time insight callout underneath.
/// Rendered with pure SwiftUI `Canvas` for constant memory overhead.
@available(macOS 14.0, iOS 17.0, watchOS 10.0, *)
public struct EnergyTimePatternChart: View {
    public let analytics: EnergyAnalytics
    @State private var mode: EnergyTimeGranularity

    public init(analytics: EnergyAnalytics, initialMode: EnergyTimeGranularity = .hourly) {
        self.analytics = analytics
        _mode = State(initialValue: initialMode)
    }

    private static let zhShortWeekdays = ["一", "二", "三", "四", "五", "六", "日"]
    private static let enShortWeekdays = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
    private static let zhFullWeekdays = ["周一", "周二", "周三", "周四", "周五", "周六", "周日"]
    private static let enFullWeekdays = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]
    private static let hourlyXTicks: [(label: String, fraction: CGFloat)] = [
        ("00", 0),
        ("06", 6.0 / 23.0),
        ("12", 12.0 / 23.0),
        ("18", 18.0 / 23.0),
        ("23", 1.0)
    ]

    private var zh: Bool { Locale.kcPrefersChinese }

    private var points: [(index: Int, label: String, wh: Double)] {
        switch mode {
        case .hourly:
            return analytics.hourlyWattHours.enumerated().map { idx, wh in
                (idx, String(format: "%02d", idx), wh)
            }
        case .weekday:
            let names = zh ? Self.zhShortWeekdays : Self.enShortWeekdays
            return analytics.weekdayWattHours.enumerated().map { idx, wh in
                (idx, names[idx], wh)
            }
        }
    }

    private var averageWh: Double {
        let nonZero = points.map(\.wh)
        guard !nonZero.isEmpty else { return 0 }
        return nonZero.reduce(0, +) / Double(nonZero.count)
    }

    private var peakSummary: String {
        switch mode {
        case .hourly:
            guard let peak = analytics.peakHour else {
                return String(localized: "Charge across the day to discover your peak hour.", bundle: .module)
            }
            let hourText = formatHour(peak)
            return String(localized: "Peak charging time is around \(hourText)", bundle: .module)
        case .weekday:
            guard let peak = analytics.peakWeekday else {
                return String(localized: "Charge over a week to discover your busiest day.", bundle: .module)
            }
            let fullNames = zh ? Self.zhFullWeekdays : Self.enFullWeekdays
            return String(localized: "Most active day of the week is \(fullNames[peak])", bundle: .module)
        }
    }

    private func formatHour(_ hour: Int) -> String {
        if zh {
            if hour < 6 { return "凌晨 \(hour):00" }
            if hour < 12 { return "上午 \(hour):00" }
            if hour == 12 { return "中午 12:00" }
            if hour < 18 { return "下午 \(hour - 12):00（\(hour):00）" }
            return "晚上 \(hour - 12):00（\(hour):00）"
        }
        if hour == 0 { return "12 AM" }
        if hour < 12 { return "\(hour) AM" }
        if hour == 12 { return "12 PM" }
        return "\(hour - 12) PM"
    }

    private var currentXTicks: [(label: String, fraction: CGFloat)] {
        if mode == .hourly {
            return Self.hourlyXTicks
        }
        let names = zh ? Self.zhShortWeekdays : Self.enShortWeekdays
        return names.enumerated().map { idx, name in (name, CGFloat(idx) / 6.0) }
    }

    public var body: some View {
        let peakVal = max(points.map(\.wh).max() ?? 0, 16)
        let raw = peakVal * 1.18
        let candidates: [Double] = [10, 15, 20, 25, 30, 40, 50, 60, 75, 100, 150, 200, 250, 500]
        let step = candidates.first(where: { $0 * 2 >= raw }) ?? (ceil((raw / 2) / 50) * 50)
        let yMax = step * 2
        let peakIdx = mode == .hourly ? analytics.peakHour : analytics.peakWeekday
        let xTicks = currentXTicks
        let yLabels = [Int(yMax), Int(step), 0]

        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center) {
                Text(String(localized: "Charging Rhythm", bundle: .module))
                    .font(.headline)

                Spacer()

                // Segmented switcher (By Hour / By Weekday)
                HStack(spacing: 2) {
                    segmentButton(String(localized: "By Hour", bundle: .module), selected: mode == .hourly) {
                        withAnimation(.easeInOut(duration: 0.2)) { mode = .hourly }
                    }
                    segmentButton(String(localized: "By Weekday", bundle: .module), selected: mode == .weekday) {
                        withAnimation(.easeInOut(duration: 0.2)) { mode = .weekday }
                    }
                }
                .padding(2)
                .background(Capsule().fill(Color.primary.opacity(0.06)))
            }

            ZStack(alignment: .topLeading) {
                Canvas { context, size in
                    let rect = CGRect(
                        x: 4,
                        y: 6,
                        width: max(1, size.width - 54),
                        height: max(1, size.height - 26)
                    )

                    for idx in 0..<3 {
                        let y = rect.minY + (CGFloat(idx) / 2) * rect.height
                        var gridY = Path()
                        gridY.move(to: CGPoint(x: rect.minX, y: y))
                        gridY.addLine(to: CGPoint(x: rect.maxX, y: y))
                        context.stroke(gridY, with: .color(.primary.opacity(0.06)), style: StrokeStyle(lineWidth: 0.5))
                    }

                    for tick in xTicks {
                        let x = rect.minX + tick.fraction * rect.width
                        var gridX = Path()
                        gridX.move(to: CGPoint(x: x, y: rect.minY))
                        gridX.addLine(to: CGPoint(x: x, y: rect.maxY))
                        context.stroke(gridX, with: .color(.primary.opacity(0.06)), style: StrokeStyle(lineWidth: 0.5))
                    }

                    if averageWh > 0 {
                        let avgFraction = min(1, max(0, averageWh / yMax))
                        let avgY = rect.maxY - CGFloat(avgFraction) * rect.height
                        var avgLine = Path()
                        avgLine.move(to: CGPoint(x: rect.minX, y: avgY))
                        avgLine.addLine(to: CGPoint(x: rect.maxX, y: avgY))
                        context.stroke(
                            avgLine,
                            with: .color(.secondary.opacity(0.45)),
                            style: StrokeStyle(lineWidth: 1, dash: [4, 4])
                        )
                    }

                    guard points.count >= 2 else { return }
                    let canvasPoints: [CGPoint] = points.enumerated().map { idx, pt in
                        let xFrac = CGFloat(idx) / CGFloat(points.count - 1)
                        let yFrac = CGFloat(min(1, max(0, pt.wh / yMax)))
                        return CGPoint(
                            x: rect.minX + xFrac * rect.width,
                            y: rect.maxY - yFrac * rect.height
                        )
                    }

                    let area = LiveLoadChartGeometry.smoothAreaPath(points: canvasPoints, clampedTo: rect)
                    context.fill(
                        area,
                        with: .linearGradient(
                            Gradient(colors: [KCStyle.accent.opacity(0.22), KCStyle.accent.opacity(0.0)]),
                            startPoint: CGPoint(x: rect.midX, y: rect.minY),
                            endPoint: CGPoint(x: rect.midX, y: rect.maxY)
                        )
                    )

                    let line = LiveLoadChartGeometry.smoothLinePath(points: canvasPoints, clampedTo: rect)
                    context.stroke(
                        line,
                        with: .color(KCStyle.accent),
                        style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round)
                    )

                    if let peakIdx,
                       let match = points.firstIndex(where: { $0.index == peakIdx && $0.wh > 0 }),
                       match < canvasPoints.count {
                        let pt = canvasPoints[match]
                        let dot = CGRect(x: pt.x - 3.5, y: pt.y - 3.5, width: 7, height: 7)
                        context.fill(Path(ellipseIn: dot), with: .color(KCStyle.accent))
                    }
                }

                // Trailing Y-axis labels
                HStack(spacing: 0) {
                    Spacer(minLength: 0)
                    VStack(alignment: .trailing, spacing: 0) {
                        ForEach(0..<3, id: \.self) { idx in
                            Text(yLabels[idx] > 0 ? "\(yLabels[idx]) Wh" : "")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                                .monospacedDigit()
                                .lineLimit(1)
                            if idx < 2 { Spacer(minLength: 0) }
                        }
                    }
                    .frame(width: 48)
                    .padding(.top, 2)
                    .padding(.bottom, 18)
                }
                .allowsHitTesting(false)

                // Bottom X-axis labels aligned proportionally to grid lines
                GeometryReader { geo in
                    let plotWidth = max(1, geo.size.width - 54)
                    ForEach(0..<xTicks.count, id: \.self) { idx in
                        let tick = xTicks[idx]
                        Text(tick.label)
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                            .monospacedDigit()
                            .lineLimit(1)
                            .position(
                                x: 4 + tick.fraction * plotWidth,
                                y: geo.size.height - 8
                            )
                    }
                }
                .allowsHitTesting(false)
            }
            .frame(height: 145)

            HStack(spacing: 6) {
                Image(systemName: "sparkles")
                    .font(.caption2)
                    .foregroundStyle(KCStyle.accent)
                Text(peakSummary)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.primary)
                Spacer()
                if averageWh > 0 {
                    Text(String(localized: "Dashed = avg", bundle: .module))
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }
        }
    }

    private func segmentButton(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(selected ? .primary : .secondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(selected ? Capsule().fill(Color.primary.opacity(0.10)) : nil)
        }
        .buttonStyle(.plain)
    }
}

#Preview("Time Pattern · Hourly & Weekday") {
    EnergyTimePatternChart(analytics: KCDemo.energyAnalytics())
        .frame(width: 440)
        .padding(24)
        .preferredColorScheme(.dark)
}
