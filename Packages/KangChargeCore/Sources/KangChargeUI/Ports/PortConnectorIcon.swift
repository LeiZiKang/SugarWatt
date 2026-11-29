import SwiftUI

/// Physical USB-A / USB-C receptacle icon drawn in pure SwiftUI.
public struct PortConnectorIcon: View {
    public let isUSBA: Bool
    public let tint: Color

    public init(isUSBA: Bool, tint: Color) {
        self.isUSBA = isUSBA
        self.tint = tint
    }

    public var body: some View {
        ZStack {
            if isUSBA {
                // Classic rectangular USB-A receptacle with upper contact block
                RoundedRectangle(cornerRadius: 3, style: .continuous)
                    .strokeBorder(tint, lineWidth: 1.5)
                    .frame(width: 22, height: 11)
                RoundedRectangle(cornerRadius: 1, style: .continuous)
                    .fill(tint)
                    .frame(width: 15, height: 3)
                    .offset(y: -1.8)
            } else {
                // Sleek pill-shaped USB-C receptacle with centered tongue
                Capsule()
                    .strokeBorder(tint, lineWidth: 1.5)
                    .frame(width: 22, height: 10)
                Capsule()
                    .fill(tint)
                    .frame(width: 12, height: 2.2)
            }
        }
        .frame(width: 24, height: 14)
    }
}

#Preview("PortConnectorIcon") {
    HStack(spacing: 18) {
        PortConnectorIcon(isUSBA: false, tint: KCStyle.charging)
        PortConnectorIcon(isUSBA: false, tint: .secondary)
        PortConnectorIcon(isUSBA: true, tint: KCStyle.accent)
        PortConnectorIcon(isUSBA: true, tint: .secondary)
    }
    .padding(24)
}
