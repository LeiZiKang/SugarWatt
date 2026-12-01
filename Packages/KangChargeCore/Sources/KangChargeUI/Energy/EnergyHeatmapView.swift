import SwiftUI
import KangChargeCore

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
        return summary.days.enumerated().map { idx, day in
            let eq = day.wattHours >= 2
                ? EnergyEquivalentsCatalog.equivalents(forTotalWattHours: day.wattHours, limit: 1, page: idx).first
                : nil
            let eqText = eq.map { item in
                String(localized: "≈ \(item.formattedAmount) \(item.title)", bundle: .module)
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
        content
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(String(localized: "Daily energy heatmap", bundle: .module)))
            .accessibilityValue(Text(String(localized: "Today \(Int(summary.todayWattHours.rounded())) Wh, last 7 days \(Int(summary.last7DaysWattHours.rounded())) Wh, busiest day \(Int(summary.peakWattHours.rounded())) Wh", bundle: .module)))
    }

    @ViewBuilder private var content: some View {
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
                Text(String(localized: "Today \(KCFormat.energy(wattHours: summary.todayWattHours))", bundle: .module))
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                Text("·")
                    .foregroundStyle(.tertiary)
                Text(String(localized: "7d \(KCFormat.energy(wattHours: summary.last7DaysWattHours))", bundle: .module))
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 4)
            if summary.activeDays > 0 {
                Text(String(localized: "\(summary.activeDays) active days", bundle: .module))
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        }
    }

    private var legendRow: some View {
        HStack(spacing: 4) {
            Text(String(localized: "Total \(KCFormat.energy(wattHours: summary.totalWattHours))", bundle: .module))
                .font(.caption2)
                .foregroundStyle(.secondary)
                .monospacedDigit()
            Spacer()
            Text(String(localized: "Less", bundle: .module))
                .font(.caption2)
                .foregroundStyle(.tertiary)
            ForEach(0..<5, id: \.self) { level in
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(KCStyle.heatmapColor(level: level, tint: tint, colorScheme: colorScheme))
                    .frame(width: 9, height: 9)
            }
            Text(String(localized: "More", bundle: .module))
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
