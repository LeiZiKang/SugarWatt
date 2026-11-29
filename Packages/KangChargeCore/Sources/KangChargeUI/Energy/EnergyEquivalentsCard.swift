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

                HStack(spacing: 12) {
                    ForEach(items) { item in
                        VStack(alignment: .leading, spacing: 6) {
                            Image(systemName: item.symbol)
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(KCStyle.accent)
                            HStack(alignment: .firstTextBaseline, spacing: 3) {
                                Text("≈ \(item.formattedAmount)")
                                    .font(.system(size: 20, weight: .semibold, design: .rounded))
                                    .monospacedDigit()
                                Text(item.unit)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Text(item.title)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(12)
                        .background(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(KCStyle.surfaceTile(for: colorScheme))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .strokeBorder(Color.primary.opacity(0.06), lineWidth: 0.5)
                                )
                        )
                    }
                }
            }
        }
    }
}
