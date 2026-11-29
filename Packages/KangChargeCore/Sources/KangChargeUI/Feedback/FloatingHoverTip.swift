import SwiftUI

/// TipKit-style floating frosted speech bubble shown on hover without stealing focus.
public struct FloatingHoverTip: View {
    public let symbol: String
    public let title: String
    public let message: String
    public let accent: Color
    public var width: CGFloat

    @Environment(\.colorScheme) private var colorScheme

    public init(symbol: String, title: String, message: String, accent: Color, width: CGFloat = 240) {
        self.symbol = symbol
        self.title = title
        self.message = message
        self.accent = accent
        self.width = width
    }

    public var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 9) {
                Image(systemName: symbol)
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(accent)
                    .frame(width: 24, height: 24)
                    .background(accent.opacity(0.16), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.primary)
                    Text(message)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(10)
            .frame(width: width, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(colorScheme == .dark ? Color(white: 0.16) : Color.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .strokeBorder(accent.opacity(0.35), lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.28), radius: 12, y: 4)
            )

            // Downward speech-bubble pointer
            TrianglePointer()
                .fill(colorScheme == .dark ? Color(white: 0.16) : Color.white)
                .frame(width: 12, height: 6)
        }
    }
}

/// Downward-pointing triangle used as a speech-bubble tail.
public struct TrianglePointer: Shape {
    public init() {}

    public func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

#Preview("FloatingHoverTip") {
    VStack(spacing: 24) {
        FloatingHoverTip(symbol: "bolt.fill", title: "Fast Charge", message: "Prioritizes the highest-wattage device first.", accent: KCStyle.accent)
        FloatingHoverTip(symbol: "leaf.fill", title: "Eco", message: "Caps total output to keep the charger cool.", accent: KCStyle.charging)
            .preferredColorScheme(.dark)
    }
    .padding(30)
}
