import SwiftUI
import KangChargeCore

/// Generic data point for `CalendarHeatmapView` so this component can be reused
/// across any SwiftUI project (habits, coding activity, energy usage, workouts, etc.).
public struct CalendarHeatmapCell: Hashable, Identifiable, Sendable {
    public let id: String
    public let date: Date
    /// Normalized intensity level in `0...4`.
    public let level: Int
    /// Optional human-readable value shown on hover/tap (e.g. "148 Wh").
    public let valueText: String
    /// Optional fun real-world equivalent shown on line 2 of the floating hover tooltip.
    public let equivalentSymbol: String?
    public let equivalentText: String?

    public init(
        id: String,
        date: Date,
        level: Int,
        valueText: String,
        equivalentSymbol: String? = nil,
        equivalentText: String? = nil
    ) {
        self.id = id
        self.date = date
        self.level = min(max(level, 0), 4)
        self.valueText = valueText
        self.equivalentSymbol = equivalentSymbol
        self.equivalentText = equivalentText
    }
}

/// Reusable GitHub-style Calendar Heatmap component with optional Month (top) and Weekday (left) labels.
/// Renders the entire grid in a single SwiftUI `Canvas` + continuous hover/tap coordinate mapping
/// for <2 ms performance in live windows, Xcode Previews, and WidgetKit timelines.
public struct CalendarHeatmapView: View {
    public let cells: [CalendarHeatmapCell]
    public var tint: Color
    public var cellSpacing: CGFloat
    public var cornerRadius: CGFloat
    public var maxCellSize: CGFloat
    public var interactive: Bool
    public var showAxisLabels: Bool
    public var onSelect: ((CalendarHeatmapCell?) -> Void)?

    @Environment(\.colorScheme) private var colorScheme
    @State private var selectedID: String?
    @State private var hoveredCell: CalendarHeatmapCell?
    @State private var hoveredPoint: CGPoint?

    private static let monthFormatter: DateFormatter = {
        let f = DateFormatter()
        f.setLocalizedDateFormatFromTemplate("MMM")
        return f
    }()

    public init(
        cells: [CalendarHeatmapCell],
        tint: Color = KCStyle.charging,
        cellSpacing: CGFloat = 3.5,
        cornerRadius: CGFloat = 3,
        maxCellSize: CGFloat = 13,
        interactive: Bool = true,
        showAxisLabels: Bool = true,
        onSelect: ((CalendarHeatmapCell?) -> Void)? = nil
    ) {
        self.cells = cells
        self.tint = tint
        self.cellSpacing = cellSpacing
        self.cornerRadius = cornerRadius
        self.maxCellSize = maxCellSize
        self.interactive = interactive
        self.showAxisLabels = showAxisLabels
        self.onSelect = onSelect
    }

    private var colCount: Int {
        max(1, (cells.count + 6) / 7)
    }

    private var weekdayLabelWidth: CGFloat { showAxisLabels ? 20 : 0 }
    private var monthHeaderHeight: CGFloat { showAxisLabels ? 16 : 0 }

    private func cellSize(for totalWidth: CGFloat) -> CGFloat {
        let gridWidth = max(40, totalWidth - weekdayLabelWidth)
        let totalHSpacing = cellSpacing * CGFloat(max(colCount - 1, 0))
        let fitWidth = (gridWidth - totalHSpacing) / CGFloat(colCount)
        return max(5, min(maxCellSize, floor(fitWidth * 2) / 2))
    }

    private func cellHit(at point: CGPoint, totalWidth: CGFloat) -> (cell: CalendarHeatmapCell, center: CGPoint)? {
        let size = cellSize(for: totalWidth)
        let stride = size + cellSpacing
        guard stride > 0 else { return nil }
        let x = point.x - weekdayLabelWidth
        let y = point.y - monthHeaderHeight
        guard x >= 0, y >= 0 else { return nil }
        let col = Int(x / stride)
        let row = Int(y / stride)
        guard col >= 0, col < colCount, row >= 0, row < 7 else { return nil }
        let idx = col * 7 + row
        guard idx >= 0, idx < cells.count else { return nil }
        let center = CGPoint(
            x: weekdayLabelWidth + CGFloat(col) * stride + size / 2,
            y: monthHeaderHeight + CGFloat(row) * stride + size / 2
        )
        return (cells[idx], center)
    }

    /// Computes (columnIndex, monthLabel) pairs for columns where a new month starts.
    private func monthMarkers() -> [(col: Int, label: String)] {
        let cal = Calendar.current
        var result: [(Int, String)] = []
        var lastMonth: Int?
        var lastCol = -4
        for col in 0..<colCount {
            let idx = col * 7
            guard idx < cells.count else { break }
            let date = cells[idx].date
            let month = cal.component(.month, from: date)
            if month != lastMonth {
                if col - lastCol >= 3 {
                    let label = Locale.kcPrefersChinese ? "\(month)月" : Self.monthFormatter.string(from: date)
                    result.append((col, label))
                    lastCol = col
                }
                lastMonth = month
            }
        }
        return result
    }

    public var body: some View {
        let scheme = colorScheme
        let palette = (0..<5).map { KCStyle.heatmapColor(level: $0, tint: tint, colorScheme: scheme) }
        let highlightStroke = Color.primary.opacity(0.65)
        let markers = showAxisLabels ? monthMarkers() : []
        let weekdayRows: [(Int, String)] = Locale.kcPrefersChinese
            ? [(1, "一"), (3, "三"), (5, "五")]
            : [(1, "M"), (3, "W"), (5, "F")]

        GeometryReader { geo in
            let size = cellSize(for: geo.size.width)
            let stride = size + cellSpacing
            let xOffset = weekdayLabelWidth
            let yOffset = monthHeaderHeight

            let canvas = Canvas { context, _ in
                // Month labels across top
                if showAxisLabels {
                    for marker in markers {
                        let x = xOffset + CGFloat(marker.col) * stride
                        let text = Text(marker.label)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(.secondary)
                        context.draw(text, at: CGPoint(x: x, y: 2), anchor: .topLeading)
                    }
                    // Weekday labels along left edge (rows 1, 3, 5)
                    for (row, label) in weekdayRows {
                        let y = yOffset + CGFloat(row) * stride + size / 2
                        let text = Text(label)
                            .font(.system(size: 9.5, weight: .medium))
                            .foregroundStyle(.tertiary)
                        context.draw(text, at: CGPoint(x: 0, y: y), anchor: .leading)
                    }
                }

                // Grid cells
                for idx in cells.indices {
                    let col = idx / 7
                    let row = idx % 7
                    guard col < colCount else { continue }
                    let item = cells[idx]
                    let rect = CGRect(
                        x: xOffset + CGFloat(col) * stride,
                        y: yOffset + CGFloat(row) * stride,
                        width: size,
                        height: size
                    )
                    let path = Path(roundedRect: rect, cornerRadius: cornerRadius, style: .continuous)
                    context.fill(path, with: .color(palette[item.level]))
                    if item.id == selectedID {
                        let highlightRect = rect.insetBy(dx: -1, dy: -1)
                        let highlightPath = Path(roundedRect: highlightRect, cornerRadius: cornerRadius + 0.8, style: .continuous)
                        context.stroke(highlightPath, with: .color(highlightStroke), lineWidth: 1.8)
                    }
                }
            }

            if interactive {
                canvas
                    .contentShape(Rectangle())
                    #if os(macOS) || os(iOS)
                    .onTapGesture { location in
                        let hit = cellHit(at: location, totalWidth: geo.size.width)
                        if hit?.cell.id == selectedID {
                            selectedID = nil
                            hoveredCell = nil
                            hoveredPoint = nil
                            onSelect?(nil)
                        } else {
                            selectedID = hit?.cell.id
                            hoveredCell = hit?.cell
                            hoveredPoint = hit?.center
                            onSelect?(hit?.cell)
                        }
                    }
                    #endif
                    #if os(macOS)
                    .onContinuousHover { phase in
                        switch phase {
                        case .active(let location):
                            let hit = cellHit(at: location, totalWidth: geo.size.width)
                            selectedID = hit?.cell.id
                            hoveredCell = hit?.cell
                            hoveredPoint = hit?.center
                            onSelect?(hit?.cell)
                        case .ended:
                            selectedID = nil
                            hoveredCell = nil
                            hoveredPoint = nil
                            onSelect?(nil)
                        }
                    }
                    #endif
                    .overlay(alignment: .topLeading) {
                        if let hoveredCell, let pt = hoveredPoint {
                            let hasEq = hoveredCell.equivalentText != nil
                            let halfWidth: CGFloat = hasEq ? 105 : 78
                            let clampedX = min(max(pt.x, halfWidth), max(halfWidth, geo.size.width - halfWidth))
                            let tipY = max(hasEq ? -30 : -22, pt.y - (hasEq ? 38 : 30))
                            VStack(alignment: .leading, spacing: 3) {
                                HStack(spacing: 6) {
                                    Circle()
                                        .fill(palette[hoveredCell.level])
                                        .frame(width: 7, height: 7)
                                    Text(hoveredCell.date.formatted(date: .abbreviated, time: .omitted))
                                        .font(.caption2.weight(.medium))
                                        .foregroundStyle(.secondary)
                                    Text("·")
                                        .foregroundStyle(.tertiary)
                                    Text(hoveredCell.valueText)
                                        .font(.caption2.weight(.semibold))
                                        .monospacedDigit()
                                        .foregroundStyle(.primary)
                                }
                                if let eqText = hoveredCell.equivalentText {
                                    HStack(spacing: 5) {
                                        if let sym = hoveredCell.equivalentSymbol {
                                            Image(systemName: sym)
                                                .font(.system(size: 9.5, weight: .semibold))
                                                .foregroundStyle(KCStyle.accent)
                                        }
                                        Text(eqText)
                                            .font(.system(size: 10, weight: .medium))
                                            .foregroundStyle(.secondary)
                                            .monospacedDigit()
                                    }
                                }
                            }
                            .fixedSize()
                            .padding(.horizontal, 10)
                            .padding(.vertical, hasEq ? 7 : 5)
                            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: hasEq ? 10 : 14, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: hasEq ? 10 : 14, style: .continuous)
                                    .strokeBorder(Color.primary.opacity(0.14), lineWidth: 0.75)
                            )
                            .shadow(color: .black.opacity(0.24), radius: 10, y: 4)
                            .position(x: clampedX, y: tipY)
                            .allowsHitTesting(false)
                            .transition(.opacity)
                        }
                    }
            } else {
                canvas
            }
        }
        .frame(height: monthHeaderHeight + 7 * maxCellSize + 6 * cellSpacing)
    }
}

/// Domain-specific SugarWatt Daily Energy Heatmap built on top of the reusable `CalendarHeatmapView`.
public struct EnergyHeatmapView: View {
    public let summary: EnergySummary
    public var tint: Color
    public var cellSpacing: CGFloat
    public var cornerRadius: CGFloat
    public var maxCellSize: CGFloat
    public var interactive: Bool
    public var showLegend: Bool
    public var showHeader: Bool
    public var showAxisLabels: Bool

    @Environment(\.colorScheme) private var colorScheme
    @State private var selectedCell: CalendarHeatmapCell?

    public init(
        summary: EnergySummary,
        tint: Color = KCStyle.charging,
        cellSpacing: CGFloat = 3.5,
        cornerRadius: CGFloat = 3,
        maxCellSize: CGFloat = 13,
        interactive: Bool = true,
        showLegend: Bool = true,
        showHeader: Bool = true,
        showAxisLabels: Bool = true
    ) {
        self.summary = summary
        self.tint = tint
        self.cellSpacing = cellSpacing
        self.cornerRadius = cornerRadius
        self.maxCellSize = maxCellSize
        self.interactive = interactive
        self.showLegend = showLegend
        self.showHeader = showHeader
        self.showAxisLabels = showAxisLabels
    }

    private var scaleMaxWh: Double {
        max(summary.peakWattHours, 180)
    }

    private var heatmapCells: [CalendarHeatmapCell] {
        let maxWh = scaleMaxWh
        let zh = Locale.kcPrefersChinese
        return summary.days.enumerated().map { idx, day in
            let eq = day.wattHours >= 2
                ? EnergyEquivalentsCatalog.equivalents(forTotalWattHours: day.wattHours, limit: 1, page: idx).first
                : nil
            let eqText = eq.map { item in
                zh ? "≈ \(item.formattedAmount) \(item.title)" : "≈ \(item.formattedAmount) \(item.title)"
            }
            return CalendarHeatmapCell(
                id: day.id,
                date: day.date,
                level: day.level(maxWattHours: maxWh),
                valueText: KCFormat.energy(wattHours: day.wattHours),
                equivalentSymbol: eq?.symbol,
                equivalentText: eqText
            )
        }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if showHeader {
                headerRow
            }

            CalendarHeatmapView(
                cells: heatmapCells,
                tint: tint,
                cellSpacing: cellSpacing,
                cornerRadius: cornerRadius,
                maxCellSize: maxCellSize,
                interactive: interactive,
                showAxisLabels: showAxisLabels
            ) { cell in
                selectedCell = cell
            }

            if showLegend {
                legendRow
            }
        }
    }

    private var headerRow: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            if let selectedCell {
                Text(selectedCell.date.formatted(date: .abbreviated, time: .omitted))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                Text(selectedCell.valueText)
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(.primary)
            } else {
                let zh = Locale.kcPrefersChinese
                Text(zh ? "今日 \(KCFormat.energy(wattHours: summary.todayWattHours))" : "Today \(KCFormat.energy(wattHours: summary.todayWattHours))")
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                Text("·")
                    .foregroundStyle(.tertiary)
                Text(zh ? "近 7 天 \(KCFormat.energy(wattHours: summary.last7DaysWattHours))" : "7d \(KCFormat.energy(wattHours: summary.last7DaysWattHours))")
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 4)
            if summary.activeDays > 0 {
                let zh = Locale.kcPrefersChinese
                Text(zh ? "\(summary.activeDays) 天活跃" : "\(summary.activeDays) active days")
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        }
    }

    private var legendRow: some View {
        HStack(spacing: 4) {
            let zh = Locale.kcPrefersChinese
            Text(zh ? "合计 \(KCFormat.energy(wattHours: summary.totalWattHours))" : "Total \(KCFormat.energy(wattHours: summary.totalWattHours))")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .monospacedDigit()
            Spacer()
            Text(zh ? "少" : "Less")
                .font(.caption2)
                .foregroundStyle(.tertiary)
            ForEach(0..<5, id: \.self) { level in
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(KCStyle.heatmapColor(level: level, tint: tint, colorScheme: colorScheme))
                    .frame(width: 9, height: 9)
            }
            Text(zh ? "多" : "More")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
    }
}

#Preview("Heatmap · Hover Tooltip with Fun Equivalent") {
    VStack(alignment: .leading, spacing: 14) {
        Text("Hover or click any green day to see exact Wh + daily fun equivalent")
            .font(.caption)
            .foregroundStyle(.secondary)
        EnergyHeatmapView(
            summary: KCDemo.energySummary(weeks: 26),
            tint: KCStyle.charging,
            cellSpacing: 4,
            cornerRadius: 3.5,
            maxCellSize: 13,
            interactive: true,
            showLegend: true,
            showHeader: true,
            showAxisLabels: true
        )
    }
    .padding(28)
    .frame(width: 560, height: 240)
    .preferredColorScheme(.dark)
}
