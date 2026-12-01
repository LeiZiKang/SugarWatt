import SwiftUI
import Charts
import KangChargeCore

// MARK: - 1. Reusable Port Energy Donut Chart

/// Restrained Apple-style Donut Chart showing each port's share of total accumulated energy.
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

    @ViewBuilder private var content: some View {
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
                        Chart(Array(shares.enumerated()), id: \.element.id) { idx, item in
                            SectorMark(
                                angle: .value("Energy", item.wattHours),
                                innerRadius: .ratio(0.64),
                                angularInset: 2
                            )
                            .cornerRadius(4)
                            .foregroundStyle(Self.palette[idx % Self.palette.count])
                        }
                        .frame(width: 118, height: 118)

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
