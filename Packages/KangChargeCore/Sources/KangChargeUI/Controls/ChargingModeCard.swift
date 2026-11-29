import SwiftUI
import KangChargeCore

/// Tactile charging-strategy card with hover lift, spec badge, and optional warning hint.
public struct ChargingModeCard: View {
    public let strategy: ChargingStrategy
    public let accentColor: Color
    public let specBadge: String
    public let warningHint: String?
    public let isSelected: Bool
    /// nil lets the summary wrap freely (narrow iPhone columns); macOS keeps 2 lines.
    public let summaryLineLimit: Int?
    public let action: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    @State private var isHovering = false

    public init(
        strategy: ChargingStrategy,
        accentColor: Color,
        specBadge: String,
        warningHint: String? = nil,
        isSelected: Bool,
        summaryLineLimit: Int? = 2,
        action: @escaping () -> Void
    ) {
        self.strategy = strategy
        self.accentColor = accentColor
        self.specBadge = specBadge
        self.warningHint = warningHint
        self.isSelected = isSelected
        self.summaryLineLimit = summaryLineLimit
        self.action = action
    }

    private var baseFill: Color {
        if isSelected {
            return accentColor.opacity(colorScheme == .dark ? 0.16 : 0.10)
        }
        if isHovering {
            return colorScheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.05)
        }
        return colorScheme == .dark ? Color.white.opacity(0.045) : Color.black.opacity(0.03)
    }

    private var strokeColor: Color {
        if isSelected { return accentColor.opacity(0.85) }
        if isHovering { return colorScheme == .dark ? Color.white.opacity(0.20) : Color.black.opacity(0.16) }
        return colorScheme == .dark ? Color.white.opacity(0.08) : Color.black.opacity(0.07)
    }

    public var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 9) {
                HStack(alignment: .center) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(isSelected ? accentColor : Color.primary.opacity(0.08))
                            .frame(width: 30, height: 30)
                        Image(systemName: strategy.symbol)
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(isSelected ? Color.white : Color.primary.opacity(0.78))
                    }

                    Spacer()

                    Text(specBadge)
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(
                            Capsule()
                                .fill(isSelected ? accentColor.opacity(0.22) : Color.primary.opacity(0.06))
                        )
                        .foregroundStyle(isSelected ? accentColor : .secondary)
                }

                HStack(spacing: 6) {
                    Text(strategy.localizedName)
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(.primary)
                    if isSelected {
                        Circle()
                            .fill(accentColor)
                            .frame(width: 6, height: 6)
                    }
                }

                Text(strategy.localizedSummary)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(summaryLineLimit)
                    .fixedSize(horizontal: false, vertical: true)

                if let warningHint {
                    HStack(spacing: 4) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 9.5))
                        Text(warningHint)
                            .font(.system(size: 10.5, weight: .medium))
                    }
                    .foregroundStyle(Color.orange)
                    .padding(.top, 1)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(baseFill)
                    .overlay(
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .strokeBorder(strokeColor, lineWidth: isSelected ? 1.5 : 1)
                    )
            )
            .scaleEffect(isHovering ? 1.01 : 1.0)
            .animation(.spring(response: 0.22, dampingFraction: 0.78), value: isHovering)
            .animation(.spring(response: 0.25, dampingFraction: 0.8), value: isSelected)
            .contentShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
        }
        .buttonStyle(.plain)
        .kcOnHover { isHovering = $0 }
    }
}

#Preview("ChargingModeCard") {
    struct Demo: View {
        @State private var selected: ChargingStrategy = .fast
        var body: some View {
            HStack(spacing: 12) {
                ForEach(ChargingStrategy.allCases) { strategy in
                    ChargingModeCard(
                        strategy: strategy,
                        accentColor: KCStyle.accent,
                        specBadge: "160W",
                        warningHint: strategy == ChargingStrategy.allCases.last ? "Runs warmer" : nil,
                        isSelected: strategy == selected
                    ) { selected = strategy }
                    .frame(width: 180, height: 140)
                }
            }
            .padding(20)
        }
    }
    return Demo()
}
