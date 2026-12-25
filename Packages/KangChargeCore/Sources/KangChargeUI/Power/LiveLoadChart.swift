import SwiftUI
import KangChargeCore
#if os(iOS)
import UIKit
#endif

/// Pure geometry and normalization helpers for `LiveLoadChart`.
/// Separated from SwiftUI `Canvas` rendering so bounds, ticks, and hit-testing are unit-testable.
public struct LiveLoadChartGeometry: Sendable {
    public let points: [PowerPoint]
    public let yUpperBound: Double

    public init(points: [PowerPoint]) {
        self.points = points
        let peak = points.lazy.map(\.watts).filter(\.isFinite).max() ?? 0
        let raw = max(peak * 1.22, 15)
        let candidates: [Double] = [5, 10, 15, 20, 25, 30, 40, 50, 60, 75, 100]
        let step = candidates.first(where: { $0 * 3 >= raw }) ?? (ceil((raw / 3) / 25) * 25)
        self.yUpperBound = step * 3
    }

    /// Four evenly spaced round Y-axis ticks from top (`yUpperBound`) down to `0`.
    public var yTicks: [Double] {
        let step = yUpperBound / 3
        return [yUpperBound, (step * 2).rounded(), step.rounded(), 0]
    }

    /// Four evenly spaced X-axis timestamps across the visible history window.
    public func xTicks(count: Int = 4) -> [Date] {
        guard count >= 2, let first = points.first?.date, let last = points.last?.date else { return [] }
        let span = last.timeIntervalSince(first)
        return (0..<count).map { index in
            let fraction = Double(index) / Double(count - 1)
            return first.addingTimeInterval(span * fraction)
        }
    }

    /// Maps finite `PowerPoint` samples into plot-rect coordinates.
    public func normalizedPoints(in rect: CGRect) -> [CGPoint] {
        guard rect.width > 0, rect.height > 0, !points.isEmpty else { return [] }
        let minDate = points.first!.date.timeIntervalSince1970
        let maxDate = points.last!.date.timeIntervalSince1970
        let dateSpan = maxDate - minDate
        let upper = max(yUpperBound, 1)

        return points.enumerated().map { idx, point in
            let xFraction: Double
            if dateSpan > 0 {
                xFraction = (point.date.timeIntervalSince1970 - minDate) / dateSpan
            } else if points.count > 1 {
                xFraction = Double(idx) / Double(points.count - 1)
            } else {
                xFraction = 0.5
            }
            let watts = point.watts.isFinite ? max(0, min(point.watts, upper)) : 0
            let yFraction = watts / upper
            let x = rect.minX + CGFloat(max(0, min(1, xFraction))) * rect.width
            let y = rect.maxY - CGFloat(yFraction) * rect.height
            return CGPoint(x: x, y: y)
        }
    }

    /// Returns the nearest sample to `location.x` when `location` lies horizontally within `rect`.
    public func nearestPoint(atX x: CGFloat, in rect: CGRect) -> PowerPoint? {
        guard rect.width > 0, !points.isEmpty, x >= rect.minX, x <= rect.maxX else { return nil }
        guard let first = points.first?.date, let last = points.last?.date else { return nil }
        let span = last.timeIntervalSince(first)
        if span <= 0 {
            let fraction = Double((x - rect.minX) / rect.width)
            let idx = min(points.count - 1, max(0, Int((fraction * Double(points.count - 1)).rounded())))
            return points[idx]
        }
        let target = first.addingTimeInterval(span * Double((x - rect.minX) / rect.width))
        return points.min(by: { abs($0.date.timeIntervalSince(target)) < abs($1.date.timeIntervalSince(target)) })
    }

    /// Builds a Catmull-Rom cubic Bezier line path clamped vertically to `[rect.minY, rect.maxY]`.
    static func smoothLinePath(points pts: [CGPoint], clampedTo rect: CGRect) -> Path {
        var path = Path()
        guard let first = pts.first else { return path }
        path.move(to: first)
        guard pts.count > 1 else { return path }

        if pts.count == 2 {
            path.addLine(to: pts[1])
            return path
        }

        let clampY: (CGFloat) -> CGFloat = { min(rect.maxY, max(rect.minY, $0)) }
        for i in 0..<(pts.count - 1) {
            let p0 = i > 0 ? pts[i - 1] : pts[i]
            let p1 = pts[i]
            let p2 = pts[i + 1]
            let p3 = i + 2 < pts.count ? pts[i + 2] : pts[i + 1]

            let cp1 = CGPoint(
                x: p1.x + (p2.x - p0.x) / 6,
                y: clampY(p1.y + (p2.y - p0.y) / 6)
            )
            let cp2 = CGPoint(
                x: p2.x - (p3.x - p1.x) / 6,
                y: clampY(p2.y - (p3.y - p1.y) / 6)
            )
            path.addCurve(to: p2, control1: cp1, control2: cp2)
        }
        return path
    }

    /// Closes `smoothLinePath` down to `rect.maxY` for gradient area fills.
    static func smoothAreaPath(points pts: [CGPoint], clampedTo rect: CGRect) -> Path {
        guard let first = pts.first, let last = pts.last, pts.count >= 2 else { return Path() }
        var path = smoothLinePath(points: pts, clampedTo: rect)
        path.addLine(to: CGPoint(x: last.x, y: rect.maxY))
        path.addLine(to: CGPoint(x: first.x, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

/// Interactive live wattage curve with adaptive Y/X axes (shown when wide enough)
/// and hover crosshair readout showing the exact timestamp and wattage under the pointer.
/// Rendered with pure SwiftUI `Canvas` so rolling timestamps maintain O(1) memory.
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

    private func formatTime(_ date: Date) -> String {
        date.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits).second(.twoDigits))
    }

    private func plotRect(for size: CGSize) -> CGRect {
        if effectiveShowAxes {
            return CGRect(
                x: 2,
                y: 4,
                width: max(1, size.width - 42),
                height: max(1, size.height - 22)
            )
        }
        return CGRect(
            x: 0,
            y: 2,
            width: max(1, size.width),
            height: max(1, size.height - 4)
        )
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
        let geometry = LiveLoadChartGeometry(points: points)
        let yTicks = geometry.yTicks
        let xTicks = geometry.xTicks(count: 4)

        return ZStack(alignment: .topLeading) {
            Canvas { context, size in
                let rect = plotRect(for: size)
                let pts = geometry.normalizedPoints(in: rect)

                if effectiveShowAxes {
                    for idx in 0..<4 {
                        let y = rect.minY + (CGFloat(idx) / 3) * rect.height
                        var gridY = Path()
                        gridY.move(to: CGPoint(x: rect.minX, y: y))
                        gridY.addLine(to: CGPoint(x: rect.maxX, y: y))
                        context.stroke(
                            gridY,
                            with: .color(.primary.opacity(0.09)),
                            style: StrokeStyle(lineWidth: 0.5, dash: [3, 3])
                        )

                        let x = rect.minX + (CGFloat(idx) / 3) * rect.width
                        var gridX = Path()
                        gridX.move(to: CGPoint(x: x, y: rect.minY))
                        gridX.addLine(to: CGPoint(x: x, y: rect.maxY))
                        context.stroke(
                            gridX,
                            with: .color(.primary.opacity(0.05)),
                            style: StrokeStyle(lineWidth: 0.5)
                        )
                    }
                }

                guard pts.count >= 2 else { return }

                let area = LiveLoadChartGeometry.smoothAreaPath(points: pts, clampedTo: rect)
                context.fill(
                    area,
                    with: .linearGradient(
                        Gradient(colors: [color.opacity(0.24), color.opacity(0.01)]),
                        startPoint: CGPoint(x: rect.midX, y: rect.minY),
                        endPoint: CGPoint(x: rect.midX, y: rect.maxY)
                    )
                )

                let line = LiveLoadChartGeometry.smoothLinePath(points: pts, clampedTo: rect)
                context.stroke(
                    line,
                    with: .color(color),
                    style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round)
                )

                if let hovered = hoveredPoint,
                   let matchIdx = points.firstIndex(where: { $0.date == hovered.date }),
                   matchIdx < pts.count {
                    let pt = pts[matchIdx]
                    var rule = Path()
                    rule.move(to: CGPoint(x: pt.x, y: rect.minY))
                    rule.addLine(to: CGPoint(x: pt.x, y: rect.maxY))
                    context.stroke(
                        rule,
                        with: .color(color.opacity(0.45)),
                        style: StrokeStyle(lineWidth: 1, dash: [3, 3])
                    )

                    let outer = CGRect(x: pt.x - 4, y: pt.y - 4, width: 8, height: 8)
                    context.fill(Path(ellipseIn: outer), with: .color(color))

                    let inner = CGRect(x: pt.x - 2, y: pt.y - 2, width: 4, height: 4)
                    context.fill(Path(ellipseIn: inner), with: .color(colorScheme == .dark ? .black : .white))
                }
            }

            // Fixed-slot axis labels (0..3) prevent dynamic SwiftUI subgraph retention.
            if effectiveShowAxes {
                HStack(spacing: 0) {
                    Spacer(minLength: 0)
                    VStack(alignment: .trailing, spacing: 0) {
                        ForEach(0..<4, id: \.self) { idx in
                            Text("\(Int(yTicks[idx])) W")
                                .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                                .foregroundStyle(.tertiary)
                                .lineLimit(1)
                            if idx < 3 { Spacer(minLength: 0) }
                        }
                    }
                    .frame(width: 38)
                    .padding(.top, 1)
                    .padding(.bottom, 16)
                }
                .allowsHitTesting(false)

                VStack(spacing: 0) {
                    Spacer(minLength: 0)
                    HStack(spacing: 0) {
                        ForEach(0..<xTicks.count, id: \.self) { idx in
                            Text(xTicks[idx].formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits)))
                                .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                                .foregroundStyle(.tertiary)
                                .lineLimit(1)
                            if idx < xTicks.count - 1 { Spacer(minLength: 0) }
                        }
                    }
                    .padding(.trailing, 40)
                }
                .allowsHitTesting(false)
            }
        }
        .overlay {
            GeometryReader { geo in
                #if !os(watchOS)
                let rect = plotRect(for: geo.size)
                Rectangle()
                    .fill(.clear)
                    .contentShape(Rectangle())
                    .onContinuousHover { phase in
                        switch phase {
                        case .active(let location):
                            hoveredPoint = geometry.nearestPoint(atX: location.x, in: rect)
                        case .ended:
                            hoveredPoint = nil
                        }
                    }
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                let next = geometry.nearestPoint(atX: value.location.x, in: rect)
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

/// Lightweight pure SwiftUI `Canvas` sparkline for indexed wattage samples (e.g. charger memory log).
public struct SampleHistoryChart: View {
    public let watts: [Double]
    public var color: Color
    public var compactLabels: Bool

    public init(watts: [Double], color: Color = KCStyle.accent, compactLabels: Bool = false) {
        self.watts = watts
        self.color = color
        self.compactLabels = compactLabels
    }

    private var yUpperBound: Double {
        let peak = watts.lazy.filter(\.isFinite).max() ?? 0
        let raw = max(peak * 1.2, 16)
        let candidates: [Double] = [10, 15, 20, 25, 30, 40, 50, 60, 75, 100]
        let step = candidates.first(where: { $0 * 2 >= raw }) ?? (ceil((raw / 2) / 25) * 25)
        return step * 2
    }

    public var body: some View {
        let yMax = yUpperBound
        let yLabels = [Int(yMax), Int((yMax / 2).rounded()), 0]

        ZStack(alignment: .topLeading) {
            Canvas { context, size in
                let rect = CGRect(
                    x: 2,
                    y: 4,
                    width: max(1, size.width - 44),
                    height: max(1, size.height - 8)
                )

                for idx in 0..<3 {
                    let y = rect.minY + (CGFloat(idx) / 2) * rect.height
                    var gridY = Path()
                    gridY.move(to: CGPoint(x: rect.minX, y: y))
                    gridY.addLine(to: CGPoint(x: rect.maxX, y: y))
                    context.stroke(gridY, with: .color(.primary.opacity(0.07)), style: StrokeStyle(lineWidth: 0.5))
                }

                guard watts.count >= 2 else { return }
                let pts: [CGPoint] = watts.enumerated().map { idx, w in
                    let xFrac = CGFloat(idx) / CGFloat(watts.count - 1)
                    let clamped = w.isFinite ? max(0, min(w, yMax)) : 0
                    let yFrac = CGFloat(clamped / yMax)
                    return CGPoint(x: rect.minX + xFrac * rect.width, y: rect.maxY - yFrac * rect.height)
                }

                let area = LiveLoadChartGeometry.smoothAreaPath(points: pts, clampedTo: rect)
                context.fill(
                    area,
                    with: .linearGradient(
                        Gradient(colors: [color.opacity(0.20), color.opacity(0.0)]),
                        startPoint: CGPoint(x: rect.midX, y: rect.minY),
                        endPoint: CGPoint(x: rect.midX, y: rect.maxY)
                    )
                )

                let line = LiveLoadChartGeometry.smoothLinePath(points: pts, clampedTo: rect)
                context.stroke(
                    line,
                    with: .color(color),
                    style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round)
                )
            }

            HStack(spacing: 0) {
                Spacer(minLength: 0)
                VStack(alignment: .trailing, spacing: 0) {
                    ForEach(0..<3, id: \.self) { idx in
                        Text(yLabels[idx] > 0 ? (compactLabels ? "\(yLabels[idx])W" : "\(yLabels[idx]) W") : "")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                            .monospacedDigit()
                            .lineLimit(1)
                        if idx < 2 { Spacer(minLength: 0) }
                    }
                }
                .frame(width: 40)
                .padding(.vertical, 2)
            }
            .allowsHitTesting(false)
        }
    }
}

#Preview("LiveLoadChart · Wide with Axes") {
    LiveLoadChart(points: Array(KCDemo.snapshot().history.suffix(60)), showAxes: true, height: 120)
        .frame(maxWidth: 560)
        .padding(24)
        .preferredColorScheme(.dark)
}

#Preview("LiveLoadChart · Compact (No Axes)") {
    LiveLoadChart(points: Array(KCDemo.snapshot().history.suffix(60)), showAxes: false, height: 70)
        .frame(width: 280)
        .padding(24)
}
