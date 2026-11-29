import SwiftUI

public extension View {
    /// Frosted Liquid-Glass capsule used by every floating dock island.
    func kcGlassCapsule() -> some View {
        self
            .background(.regularMaterial, in: Capsule())
            .overlay(Capsule().strokeBorder(Color.primary.opacity(0.10), lineWidth: 0.75))
            .shadow(color: .black.opacity(0.14), radius: 16, y: 6)
    }
}

/// Round icon button for the floating tool island ([Refresh | + Widget Store | Settings]).
public struct KCDockIconLabel: View {
    public let symbol: String
    public var isActive: Bool
    public var isHovered: Bool
    public var rotation: Double

    @Environment(\.colorScheme) private var colorScheme

    public init(symbol: String, isActive: Bool = false, isHovered: Bool = false, rotation: Double = 0) {
        self.symbol = symbol
        self.isActive = isActive
        self.isHovered = isHovered
        self.rotation = rotation
    }

    public var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 13, weight: isActive ? .bold : .medium))
            .foregroundStyle(isActive ? Color.white : (isHovered ? .primary : .secondary))
            .rotationEffect(.degrees(rotation))
            .frame(width: 30, height: 30)
            .background {
                if isActive {
                    Circle().fill(KCStyle.accent)
                } else if isHovered {
                    Circle().fill(Color.primary.opacity(colorScheme == .dark ? 0.10 : 0.07))
                }
            }
            .contentShape(Circle())
            .animation(.spring(response: 0.24, dampingFraction: 0.8), value: isActive)
    }
}

/// Small frosted hover bubble (title + keyboard shortcut) shown above dock buttons.
public struct KCDockHoverHint: View {
    public let title: String
    public var shortcut: String?

    public init(title: String, shortcut: String? = nil) {
        self.title = title
        self.shortcut = shortcut
    }

    public var body: some View {
        HStack(spacing: 6) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.primary)
            if let shortcut {
                Text(shortcut)
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 4)
                    .padding(.vertical, 1)
                    .background(RoundedRectangle(cornerRadius: 4, style: .continuous).fill(Color.primary.opacity(0.08)))
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.75))
        .shadow(color: .black.opacity(0.18), radius: 10, y: 4)
        .fixedSize()
        .allowsHitTesting(false)
    }
}

#Preview("Dock Tool Island") {
    HStack(spacing: 4) {
        KCDockIconLabel(symbol: "arrow.clockwise")
        Divider().frame(height: 14).opacity(0.6)
        KCDockIconLabel(symbol: "plus", isActive: true)
        Divider().frame(height: 14).opacity(0.6)
        KCDockIconLabel(symbol: "gearshape", isHovered: true)
    }
    .padding(.horizontal, 6)
    .padding(.vertical, 5)
    .frame(height: 40)
    .kcGlassCapsule()
    .overlay(alignment: .top) { KCDockHoverHint(title: "Widget Store", shortcut: "⌘K").offset(y: -42) }
    .padding(60)
}
