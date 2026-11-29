import SwiftUI
import Charts
import KangChargeCore

// MARK: - 3. Energy Equivalents Card

/// Translates total accumulated kWh into fun, tangible everyday equivalents (hot-updatable via static JSON).
public struct EnergyEquivalentsCard: View {
    public let totalWattHours: Double
    @Environment(\.colorScheme) private var colorScheme
    @State private var page = 0

    public init(totalWattHours: Double) {
        self.totalWattHours = totalWattHours
    }

    private var zh: Bool { Locale.kcPrefersChinese }

    public var body: some View {
        let items = EnergyEquivalentsCatalog.equivalents(forTotalWattHours: totalWattHours, limit: 3, page: page)
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline) {
                    Text(zh
                         ? "累计 \(KCFormat.energy(wattHours: totalWattHours)) 相当于"
                         : "\(KCFormat.energy(wattHours: totalWattHours)) in real life")
                        .font(.headline)
                    Spacer()
                    Button {
                        withAnimation(.snappy(duration: 0.22)) {
                            page += 1
                        }
                    } label: {
                        Label(zh ? "换一组" : "Shuffle", systemImage: "shuffle")
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3.5)
                            .background(Capsule().fill(Color.primary.opacity(0.06)))
                    }
                    .buttonStyle(.plain)
                }

                // Three columns when every line fits; otherwise one full-width row per item
                // (iPhone widths), so nothing is truncated.
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 12) {
                        ForEach(items) { columnTile($0) }
                    }
                    VStack(spacing: 8) {
                        ForEach(items) { rowTile($0) }
                    }
                }
            }
        }
    }

    private func amount(_ item: ComputedEnergyEquivalent) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 3) {
            Text("≈ \(item.formattedAmount)")
                .font(.system(.title3, design: .rounded, weight: .semibold))
                .monospacedDigit()
            Text(item.unit)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .lineLimit(1)
    }

    private func columnTile(_ item: ComputedEnergyEquivalent) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: item.symbol)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(KCStyle.accent)
            amount(item)
            Text(item.title)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(tileBackground)
    }

    private func rowTile(_ item: ComputedEnergyEquivalent) -> some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: item.symbol)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(KCStyle.accent)
                .frame(width: 22)
            Text(item.title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            amount(item)
                .layoutPriority(1)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(tileBackground)
        .accessibilityElement(children: .combine)
    }

    private var tileBackground: some View {
        RoundedRectangle(cornerRadius: 12, style: .continuous)
            .fill(KCStyle.surfaceTile(for: colorScheme))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.06), lineWidth: 0.5)
            )
    }
}

#Preview("Equivalents · iPhone width") {
    EnergyEquivalentsCard(totalWattHours: 314)
        .padding(16)
        .frame(width: 393)
}

#Preview("Equivalents · Mac wide") {
    EnergyEquivalentsCard(totalWattHours: 314)
        .padding(16)
        .frame(width: 720)
}
