import SwiftUI
import KangChargeCore

// MARK: - 1. Reusable Port Energy Donut Chart

/// Restrained Apple-style Donut Chart showing each port's share of total accumulated energy.
/// Rendered with pure SwiftUI `Circle().trim` arcs (zero Swift Charts dependency).
@available(macOS 14.0, iOS 17.0, watchOS 10.0, *)
public struct PortEnergyDonutChart: View {
    public let shares: [PortEnergyShare]

    private static let palette: [Color] = [
        KCStyle.accent,
        KCStyle.charging,
        Color(red: 0.95, green: 0.64, blue: 0.11),
        Color(red: 0.35, green: 0.52, blue: 0.92),
        Color.secondary.opacity(0.65),
    ]

    public init(shares: [PortEnergyShare]) {
        self.shares = shares
    }

    public var body: some View {
        content
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(String(localized: "Energy by port", bundle: .module)))
            .accessibilityValue(Text(accessibilitySummary))
    }

    private var accessibilitySummary: String {
        shares.map { "\($0.name) \(Int(($0.fraction * 100).rounded()))%" }.joined(separator: ", ")
    }

    private var slices: [(start: Double, end: Double, color: Color)] {
        let total = shares.reduce(0.0) { $0 + max(0, $1.wattHours) }
        guard total > 0 else { return [] }
        let gap = shares.count > 1 ? 0.012 : 0.0
        var cursor = 0.0
        return shares.enumerated().compactMap { idx, item in
            let span = max(0, item.wattHours) / total
            let start = cursor + gap / 2
            let end = cursor + span - gap / 2
            cursor += span
            guard end > start else { return nil }
            return (start: start, end: end, color: Self.palette[idx % Self.palette.count])
        }
    }

    @ViewBuilder private var content: some View {
        let outerSize: CGFloat = 118
        let ringWidth: CGFloat = outerSize * (1 - 0.64) / 2 // matches innerRadius .ratio(0.64)
        let ringDiameter: CGFloat = outerSize - ringWidth

        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text(String(localized: "Energy by Port", bundle: .module))
                    .font(.headline)
                if let top = shares.first {
                    Text(String(localized: "\(top.name) leads at \(Int((top.fraction * 100).rounded()))%", bundle: .module))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            if shares.isEmpty {
                Text(String(localized: "Charge devices to build per-port energy breakdown.", bundle: .module))
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .frame(maxWidth: .infinity, minHeight: 150, alignment: .center)
            } else {
                HStack(spacing: 16) {
                    ZStack {
                        ZStack {
                            ForEach(0..<slices.count, id: \.self) { idx in
                                let slice = slices[idx]
                                Circle()
                                    .trim(from: slice.start, to: slice.end)
                                    .stroke(slice.color, style: StrokeStyle(lineWidth: ringWidth, lineCap: .butt))
                            }
                        }
                        .frame(width: ringDiameter, height: ringDiameter)
                        .rotationEffect(.degrees(-90))
                        .frame(width: outerSize, height: outerSize)

                        if let top = shares.first {
                            VStack(spacing: 1) {
                                Text("\(Int((top.fraction * 100).rounded()))%")
                                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                                    .monospacedDigit()
                                Text(top.name.components(separatedBy: " · ").first ?? top.name)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 9) {
                        ForEach(Array(shares.enumerated()), id: \.element.id) { idx, item in
                            // One line when it fits; otherwise the name gets its own line
                            // so device names are never cut off ("C1 · MacBoo…").
                            ViewThatFits(in: .horizontal) {
                                HStack(spacing: 6) {
                                    legendDot(idx)
                                    Text(item.name)
                                        .font(.caption.weight(.medium))
                                        .fixedSize()
                                    Spacer(minLength: 4)
                                    legendNumbers(item)
                                }
                                HStack(alignment: .firstTextBaseline, spacing: 6) {
                                    legendDot(idx)
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(item.name)
                                            .font(.caption.weight(.medium))
                                            .lineLimit(2)
                                            .fixedSize(horizontal: false, vertical: true)
                                        legendNumbers(item)
                                    }
                                }
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    private func legendDot(_ idx: Int) -> some View {
        Circle()
            .fill(Self.palette[idx % Self.palette.count])
            .frame(width: 7, height: 7)
    }

    private func legendNumbers(_ item: PortEnergyShare) -> some View {
        HStack(spacing: 6) {
            Text("\(Int((item.fraction * 100).rounded()))%")
                .font(.caption.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(.primary)
            Text(KCFormat.energy(wattHours: item.wattHours))
                .font(.caption2)
                .monospacedDigit()
                .foregroundStyle(.secondary)
        }
        .fixedSize()
    }
}

#Preview("Port Energy Donut · Dark") {
    PortEnergyDonutChart(shares: KCDemo.energyAnalytics().portShares)
        .frame(width: 340)
        .padding(24)
        .preferredColorScheme(.dark)
}
