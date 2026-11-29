import SwiftUI
import Charts
import KangChargeCore

// MARK: - 2. Reusable Time Pattern Line/Area Chart (By Hour / By Weekday)

public enum EnergyTimeGranularity: String, CaseIterable, Identifiable {
    case hourly
    case weekday

    public var id: String { rawValue }
}

/// Time-distribution Area/Line Chart with a segmented toggle between Hourly (0-23h) and Weekday (Mon-Sun),
/// plus an automatic peak-time insight callout underneath.
@available(macOS 14.0, iOS 17.0, watchOS 10.0, *)
public struct EnergyTimePatternChart: View {
    public let analytics: EnergyAnalytics
    @State private var mode: EnergyTimeGranularity

    public init(analytics: EnergyAnalytics, initialMode: EnergyTimeGranularity = .hourly) {
        self.analytics = analytics
        _mode = State(initialValue: initialMode)
    }

    private var zh: Bool { Locale.kcPrefersChinese }

    private var points: [(index: Int, label: String, wh: Double)] {
        switch mode {
        case .hourly:
            return analytics.hourlyWattHours.enumerated().map { idx, wh in
                (idx, String(format: "%02d", idx), wh)
            }
        case .weekday:
            let names = zh ? ["一", "二", "三", "四", "五", "六", "日"] : ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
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
                return zh ? "累计充电数据后将自动识别高峰时段。" : "Charge across the day to discover your peak hour."
            }
            let hourText = formatHour(peak)
            return zh ? "最常用电高峰在 \(hourText) 左右" : "Peak charging time is around \(hourText)"
        case .weekday:
            guard let peak = analytics.peakWeekday else {
                return zh ? "累计多日充电后将自动识别最活跃星期。" : "Charge over a week to discover your busiest day."
            }
            let fullNames = zh
                ? ["周一", "周二", "周三", "周四", "周五", "周六", "周日"]
                : ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]
            return zh ? "每周 \(fullNames[peak]) 用电最多" : "Most active day of the week is \(fullNames[peak])"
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

    public var body: some View {
        let peakVal = max(points.map(\.wh).max() ?? 0, 20)
        let peakIdx = mode == .hourly ? analytics.peakHour : analytics.peakWeekday

        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center) {
                Text(zh ? "用电时段分布" : "Charging Rhythm")
                    .font(.headline)

                Spacer()

                // Segmented switcher (By Hour / By Weekday)
                HStack(spacing: 2) {
                    segmentButton(zh ? "按时段" : "By Hour", selected: mode == .hourly) {
                        withAnimation(.easeInOut(duration: 0.2)) { mode = .hourly }
                    }
                    segmentButton(zh ? "按星期" : "By Weekday", selected: mode == .weekday) {
                        withAnimation(.easeInOut(duration: 0.2)) { mode = .weekday }
                    }
                }
                .padding(2)
                .background(Capsule().fill(Color.primary.opacity(0.06)))
            }

            Chart {
                if averageWh > 0 {
                    RuleMark(y: .value("Avg", averageWh))
                        .foregroundStyle(Color.secondary.opacity(0.45))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                }

                ForEach(points, id: \.index) { pt in
                    AreaMark(
                        x: .value("Time", pt.index),
                        y: .value("Wh", pt.wh)
                    )
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(
                        LinearGradient(
                            colors: [KCStyle.accent.opacity(0.22), KCStyle.accent.opacity(0.0)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                    LineMark(
                        x: .value("Time", pt.index),
                        y: .value("Wh", pt.wh)
                    )
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(KCStyle.accent)
                    .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round))

                    if pt.index == peakIdx, pt.wh > 0 {
                        PointMark(
                            x: .value("Time", pt.index),
                            y: .value("Wh", pt.wh)
                        )
                        .foregroundStyle(KCStyle.accent)
                        .symbolSize(42)
                    }
                }
            }
            .chartYScale(domain: 0...(peakVal * 1.18))
            .chartXAxis {
                if mode == .hourly {
                    AxisMarks(values: [0, 6, 12, 18, 23]) { value in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5)).foregroundStyle(Color.primary.opacity(0.06))
                        AxisValueLabel {
                            if let h = value.as(Int.self) {
                                Text(String(format: "%02d", h))
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                                    .monospacedDigit()
                            }
                        }
                    }
                } else {
                    AxisMarks(values: Array(0..<7)) { value in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5)).foregroundStyle(Color.primary.opacity(0.06))
                        AxisValueLabel {
                            if let d = value.as(Int.self), d >= 0, d < points.count {
                                Text(points[d].label)
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                            }
                        }
                    }
                }
            }
            .chartYAxis {
                AxisMarks(position: .trailing, values: .automatic(desiredCount: 3)) { value in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5)).foregroundStyle(Color.primary.opacity(0.06))
                    AxisValueLabel {
                        if let wh = value.as(Double.self), wh > 0 {
                            Text("\(Int(wh)) Wh")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                                .monospacedDigit()
                        }
                    }
                }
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
                    Text(zh ? "虚线为均值" : "Dashed = avg")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }
        }
    }

    private func segmentButton(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption2.weight(selected ? .semibold : .medium))
                .foregroundStyle(selected ? .primary : .secondary)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(
                    Capsule().fill(selected ? Color.primary.opacity(0.10) : .clear)
                )
        }
        .buttonStyle(.plain)
    }
}
