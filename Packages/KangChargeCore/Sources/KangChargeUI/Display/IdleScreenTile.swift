import SwiftUI
import KangChargeCore

/// Visual mini OLED idle-screen tile with tooltip and hover callback.
public struct IdleScreenTile: View {
    public let item: IdleDisplay
    public let accentColor: Color
    public let tip: String
    public let isSelected: Bool
    public let onHoverChanged: (Bool) -> Void
    public let action: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    @State private var isHovering = false

    public init(
        item: IdleDisplay,
        accentColor: Color,
        tip: String,
        isSelected: Bool,
        onHoverChanged: @escaping (Bool) -> Void = { _ in },
        action: @escaping () -> Void
    ) {
        self.item = item
        self.accentColor = accentColor
        self.tip = tip
        self.isSelected = isSelected
        self.onHoverChanged = onHoverChanged
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                ZStack {
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(Color.black.opacity(colorScheme == .dark ? 0.65 : 0.86))
                        .overlay(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .strokeBorder(isSelected ? accentColor.opacity(0.8) : Color.white.opacity(0.12), lineWidth: isSelected ? 1.5 : 1)
                        )
                        .frame(height: 36)
                    Image(systemName: item.symbol)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(isSelected ? accentColor : Color.white.opacity(0.55))
                        .shadow(color: isSelected ? accentColor.opacity(0.7) : .clear, radius: 5)
                }

                Text(item.localizedName)
                    .font(.system(size: 11, weight: isSelected ? .semibold : .medium))
                    .foregroundStyle(isSelected ? accentColor : .secondary)
                    .lineLimit(1)
            }
            .padding(6)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(isSelected ? accentColor.opacity(0.12) : (isHovering ? Color.primary.opacity(0.05) : Color.clear))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(isSelected ? accentColor.opacity(0.6) : Color.primary.opacity(0.08), lineWidth: 1)
                    )
            )
            .scaleEffect(isHovering ? 1.02 : 1.0)
            .animation(.spring(response: 0.2, dampingFraction: 0.8), value: isHovering)
            .animation(.spring(response: 0.24, dampingFraction: 0.82), value: isSelected)
            .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
        .help(tip)
        .kcOnHover { hovering in
            isHovering = hovering
            onHoverChanged(hovering)
        }
    }
}

#Preview("IdleScreenTile") {
    struct Demo: View {
        @State private var selected: IdleDisplay = IdleDisplay.allCases[0]
        var body: some View {
            HStack(spacing: 8) {
                ForEach(IdleDisplay.allCases) { item in
                    IdleScreenTile(item: item, accentColor: KCStyle.accent, tip: item.localizedName, isSelected: item == selected) {
                        selected = item
                    }
                }
            }
            .frame(width: 420)
            .padding(20)
        }
    }
    return Demo()
}
