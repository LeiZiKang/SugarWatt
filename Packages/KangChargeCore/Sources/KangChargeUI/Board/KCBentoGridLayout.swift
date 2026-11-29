import SwiftUI

/// Column span of a subview inside `KCBentoGridLayout`.
private struct KCBentoSpanKey: LayoutValueKey {
    static let defaultValue: Int = 1
}

public extension View {
    /// Number of Bento columns this tile occupies (clamped to the grid's column count).
    func bentoSpan(_ columns: Int) -> some View {
        layoutValue(key: KCBentoSpanKey.self, value: columns)
    }
}

/// Adaptive Bento grid: greedily packs tiles into rows of `columns`,
/// stretches the last tile of a row to fill leftover columns (no holes),
/// and equalizes tile heights within each row.
public struct KCBentoGridLayout: Layout {
    public var fixedColumns: Int?
    public var platform: KCWidgetPlatform
    public var spacing: CGFloat

    /// Fixed column count.
    public init(columns: Int, spacing: CGFloat = 14) {
        self.fixedColumns = max(1, columns)
        self.platform = .mac
        self.spacing = spacing
    }

    /// Adaptive column count resolved from the proposed width (see `KCWidgetRegistry.columns`).
    public init(adaptiveFor platform: KCWidgetPlatform, spacing: CGFloat = 14) {
        self.fixedColumns = nil
        self.platform = platform
        self.spacing = spacing
    }

    private func columns(for width: CGFloat) -> Int {
        fixedColumns ?? KCWidgetRegistry.columns(forWidth: width, platform: platform)
    }

    private func resolvedWidth(_ proposal: ProposedViewSize) -> CGFloat {
        if let width = proposal.width, width.isFinite { return width }
        return platform == .mac ? 1080 : 390
    }

    private struct Slot { let index: Int; var span: Int }

    private func rows(for subviews: Subviews, columns: Int) -> [[Slot]] {
        var rows: [[Slot]] = []
        var current: [Slot] = []
        var used = 0
        for index in subviews.indices {
            let span = min(max(subviews[index][KCBentoSpanKey.self], 1), columns)
            if used + span > columns, !current.isEmpty {
                current[current.count - 1].span += columns - used
                rows.append(current)
                current = []
                used = 0
            }
            current.append(Slot(index: index, span: span))
            used += span
        }
        if !current.isEmpty {
            current[current.count - 1].span += columns - used
            rows.append(current)
        }
        return rows
    }

    private func columnWidth(_ total: CGFloat, columns: Int) -> CGFloat {
        max(0, (total - spacing * CGFloat(columns - 1)) / CGFloat(columns))
    }

    private func width(of span: Int, column: CGFloat) -> CGFloat {
        column * CGFloat(span) + spacing * CGFloat(span - 1)
    }

    private func rowHeights(_ rows: [[Slot]], subviews: Subviews, column: CGFloat) -> [CGFloat] {
        rows.map { row in
            row.map { slot in
                subviews[slot.index].sizeThatFits(ProposedViewSize(width: width(of: slot.span, column: column), height: nil)).height
            }.max() ?? 0
        }
    }

    public func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let total = resolvedWidth(proposal)
        let cols = columns(for: total)
        let column = columnWidth(total, columns: cols)
        let packed = rows(for: subviews, columns: cols)
        let heights = rowHeights(packed, subviews: subviews, column: column)
        let height = heights.reduce(0, +) + spacing * CGFloat(max(0, heights.count - 1))
        return CGSize(width: total, height: height)
    }

    public func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let cols = columns(for: bounds.width)
        let column = columnWidth(bounds.width, columns: cols)
        let packed = rows(for: subviews, columns: cols)
        let heights = rowHeights(packed, subviews: subviews, column: column)
        var y = bounds.minY
        for (row, height) in zip(packed, heights) {
            var x = bounds.minX
            for slot in row {
                let w = width(of: slot.span, column: column)
                subviews[slot.index].place(
                    at: CGPoint(x: x, y: y),
                    anchor: .topLeading,
                    proposal: ProposedViewSize(width: w, height: height)
                )
                x += w + spacing
            }
            y += height + spacing
        }
    }
}
