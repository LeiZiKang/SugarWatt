import SwiftUI
import KangChargeCore

/// One colored port allocation arc inside `PowerBudgetDonut`.
public struct PowerBudgetSlice: Identifiable, Hashable {
    public let id: Int
    public let watts: Double
    public let color: Color

    public init(id: Int, watts: Double, color: Color) {
        self.id = id
        self.watts = watts
        self.color = color
    }
}

/// Pure SwiftUI power-budget donut (no Swift Charts `SectorMark`, Preview-safe).
public struct PowerBudgetDonut: View {
    public let slices: [PowerBudgetSlice]
    public let budget: Double
    public let total: Double
    public let freeWatts: Double
    public let overBudget: Bool
    public var lineWidth: CGFloat

    @Environment(\.colorScheme) private var colorScheme

    public init(
        slices: [PowerBudgetSlice],
        budget: Double,
        total: Double,
        freeWatts: Double,
        overBudget: Bool,
        lineWidth: CGFloat = 22
    ) {
        self.slices = slices
        self.budget = budget
        self.total = total
        self.freeWatts = freeWatts
        self.overBudget = overBudget
        self.lineWidth = lineWidth
    }

    private var denominator: Double {
        max(1, max(budget, total))
    }

    private var segments: [(id: Int, start: Double, end: Double, color: Color)] {
        var cursor = 0.0
        var result: [(Int, Double, Double, Color)] = []
        let gap = 0.008
        for slice in slices where slice.watts > 0 {
            let frac = slice.watts / denominator
            let start = cursor + gap / 2
            let end = max(start, cursor + frac - gap / 2)
            result.append((slice.id, start, end, slice.color))
            cursor += frac
        }
        return result
    }

    public var body: some View {
        content
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(String(localized: "Power budget", bundle: .module)))
            .accessibilityValue(Text(String(localized: "\(KCFormat.watts(total)) of \(Int(budget)) watts in use, \(KCFormat.watts(freeWatts)) watts free", bundle: .module)))
    }

    @ViewBuilder private var content: some View {
        ZStack {
            // Unallocated track ring
            Circle()
                .stroke(
                    Color.primary.opacity(colorScheme == .dark ? 0.10 : 0.08),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .butt)
                )

            // Colored port allocation arcs
            ForEach(segments, id: \.id) { seg in
                Circle()
                    .trim(from: seg.start, to: seg.end)
                    .stroke(seg.color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .butt))
                    .rotationEffect(.degrees(-90))
            }

            VStack(spacing: 2) {
                Text("\(Int(total)) W")
                    .font(.system(size: 19, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(overBudget ? KCStyle.hot : .primary)
                if overBudget {
                    Text("+\(Int(total - budget)) W")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(KCStyle.hot)
                } else if freeWatts > 0 {
                    Text(String(localized: "\(Int(freeWatts))W free", bundle: .module))
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .foregroundStyle(.secondary)
                } else {
                    Text(String(localized: "100% full", bundle: .module))
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(lineWidth / 2)
        .animation(.spring(response: 0.28, dampingFraction: 0.84), value: total)
    }
}

// MARK: - Previews

#Preview("PowerBudgetDonut · Allocated") {
    PowerBudgetDonut(
        slices: [
            PowerBudgetSlice(id: 1, watts: 65, color: KCStyle.accent),
            PowerBudgetSlice(id: 2, watts: 30, color: KCStyle.charging),
            PowerBudgetSlice(id: 3, watts: 18, color: .teal)
        ],
        budget: 160, total: 113, freeWatts: 47, overBudget: false
    )
    .frame(width: 180, height: 180)
    .padding()
}

#Preview("PowerBudgetDonut · Over Budget") {
    PowerBudgetDonut(
        slices: [
            PowerBudgetSlice(id: 1, watts: 100, color: KCStyle.accent),
            PowerBudgetSlice(id: 2, watts: 80, color: KCStyle.charging)
        ],
        budget: 160, total: 180, freeWatts: 0, overBudget: true
    )
    .frame(width: 180, height: 180)
    .padding()
    .preferredColorScheme(.dark)
}
