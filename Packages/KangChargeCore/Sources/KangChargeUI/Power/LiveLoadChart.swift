import SwiftUI
import Charts
import KangChargeCore
#if os(iOS)
import UIKit
#endif

/// Interactive live wattage curve with adaptive Y/X axes (shown when wide enough)
/// and hover crosshair readout showing the exact timestamp and wattage under the pointer.
public struct LiveLoadChart: View {
    public let points: [PowerPoint]
    public var color: Color
    /// Explicit override; when `nil`, axes appear automatically whenever rendered width >= `autoAxesMinWidth`.
    public var showAxes: Bool?
    public var autoAxesMinWidth: CGFloat
    public var height: CGFloat
    /// Touch scrubbing (drag a finger along the curve). Off by default so the chart
    /// doesn't steal scrolling or taps inside cards; the full-screen detail turns it on.
    public var scrubbable: Bool

    @State private var hoveredPoint: PowerPoint?
    @State private var measuredWidth: CGFloat = 0
    @Environment(\.colorScheme) private var colorScheme

    public init(
        points: [PowerPoint],
        color: Color = KCStyle.accent,
        showAxes: Bool? = nil,
        autoAxesMinWidth: CGFloat = 380,
        height: CGFloat = 116,
        scrubbable: Bool = false
    ) {
        self.points = points
        self.color = color
        self.showAxes = showAxes
        self.autoAxesMinWidth = autoAxesMinWidth
        self.height = height
        self.scrubbable = scrubbable
    }

    private var effectiveShowAxes: Bool {
        showAxes ?? (measuredWidth >= autoAxesMinWidth)
    }

    private var peakWatts: Double {
        points.map(\.watts).max() ?? 0
    }

    private var yUpperBound: Double {
        let raw = max(peakWatts * 1.22, 20)
        // Round up to a clean 10 W or 25 W step so axis labels look crisp
        let step: Double = raw > 100 ? 25 : 10
        return ceil(raw / step) * step
    }

    private func nearestPoint(to date: Date) -> PowerPoint? {
        points.min(by: { abs($0.date.timeIntervalSince(date)) < abs($1.date.timeIntervalSince(date)) })
    }

    /// Nearest sample under an x position in the chart overlay, or nil outside the plot.
    private func point(at location: CGPoint, proxy: ChartProxy, geo: GeometryProxy) -> PowerPoint? {
        guard let plotFrame = proxy.plotFrame else { return nil }
        let origin = geo[plotFrame].origin
        let xInPlot = location.x - origin.x
        guard xInPlot >= 0, xInPlot <= geo[plotFrame].width,
              let date: Date = proxy.value(atX: xInPlot) else { return nil }
        return nearestPoint(to: date)
    }

    private func formatTime(_ date: Date) -> String {
        date.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits).second(.twoDigits))
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // Header row: switches smoothly to exact hovered coordinates when pointing
            HStack(spacing: 8) {
                Text(String(localized: "Live Load", bundle: .module))
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.tertiary)

                Spacer()

                if let hovered = hoveredPoint {
                    HStack(spacing: 6) {
                        Text(formatTime(hovered.date))
                            .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                            .foregroundStyle(.secondary)
                        Text("\(KCFormat.watts(hovered.watts)) W")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(color)
                    }
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(
                        Capsule()
                            .fill(color.opacity(colorScheme == .dark ? 0.16 : 0.10))
                            .overlay(Capsule().strokeBorder(color.opacity(0.32), lineWidth: 0.75))
                    )
                    .transition(.opacity)
                } else if peakWatts > 0 {
                    Text(String(localized: "Peak \(KCFormat.watts(peakWatts)) W", bundle: .module))
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .monospacedDigit()
                }
            }
            .animation(.easeOut(duration: 0.12), value: hoveredPoint?.date)

            if points.count >= 2 {
                chartBody
                    .frame(height: effectiveShowAxes ? max(height, 108) : height)
            } else {
                Text(String(localized: "Collecting live readings…", bundle: .module))
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .frame(maxWidth: .infinity)
                    .frame(height: height)
            }
        }
        .background(
            GeometryReader { geo in
                Color.clear
                    .onAppear { measuredWidth = geo.size.width }
                    .onChange(of: geo.size.width) { _, w in measuredWidth = w }
            }
        )
    }

    private var chartBody: some View {
        Chart {
            ForEach(points, id: \.date) { point in
                AreaMark(
                    x: .value("Time", point.date),
                    y: .value("Watts", point.watts)
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(
                    LinearGradient(
                        colors: [color.opacity(0.24), color.opacity(0.01)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

                LineMark(
                    x: .value("Time", point.date),
                    y: .value("Watts", point.watts)
                )
                .interpolationMethod(.catmullRom)
                .foregroundStyle(color)
                .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round))
            }

            if let hovered = hoveredPoint {
                RuleMark(x: .value("Hovered", hovered.date))
                    .foregroundStyle(color.opacity(0.45))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))

                PointMark(
                    x: .value("Hovered", hovered.date),
                    y: .value("Watts", hovered.watts)
                )
                .symbolSize(46)
                .foregroundStyle(color)

                PointMark(
                    x: .value("Hovered", hovered.date),
                    y: .value("Watts", hovered.watts)
                )
                .symbolSize(16)
                .foregroundStyle(colorScheme == .dark ? Color.black : Color.white)
            }
        }
        .chartYScale(domain: 0...yUpperBound)
        .chartYAxis(effectiveShowAxes ? .visible : .hidden)
        .chartXAxis(effectiveShowAxes ? .visible : .hidden)
        .chartYAxis {
            AxisMarks(position: .trailing, values: .automatic(desiredCount: 4)) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [3, 3]))
                    .foregroundStyle(Color.primary.opacity(0.09))
                AxisValueLabel {
                    if let watts = value.as(Double.self) {
                        Text("\(Int(watts)) W")
                            .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                            .foregroundStyle(.tertiary)
                    }
                }
            }
        }
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: 4)) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                    .foregroundStyle(Color.primary.opacity(0.05))
                AxisValueLabel {
                    if let date = value.as(Date.self) {
                        Text(date.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits)))
                            .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                            .foregroundStyle(.tertiary)
                    }
                }
            }
        }
        .chartOverlay { proxy in
            GeometryReader { geo in
                #if !os(watchOS)
                Rectangle()
                    .fill(.clear)
                    .contentShape(Rectangle())
                    .onContinuousHover { phase in
                        switch phase {
                        case .active(let location):
                            hoveredPoint = point(at: location, proxy: proxy, geo: geo)
                        case .ended:
                            hoveredPoint = nil
                        }
                    }
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                let next = point(at: value.location, proxy: proxy, geo: geo)
                                #if os(iOS)
                                if next?.date != hoveredPoint?.date, next != nil {
                                    UISelectionFeedbackGenerator().selectionChanged()
                                }
                                #endif
                                hoveredPoint = next
                            }
                            .onEnded { _ in hoveredPoint = nil },
                        including: scrubbable ? .all : .none
                    )
                #else
                Color.clear
                #endif
            }
        }
    }
}

#Preview("LiveLoadChart · Wide with Axes") {
    LiveLoadChart(points: Array(KCDemo.snapshot().history.suffix(60)), showAxes: true, height: 120)
        .frame(width: 560)
        .padding(24)
        .preferredColorScheme(.dark)
}

#Preview("LiveLoadChart · Compact (No Axes)") {
    LiveLoadChart(points: Array(KCDemo.snapshot().history.suffix(60)), showAxes: false, height: 70)
        .frame(width: 280)
        .padding(24)
}
