import SwiftUI

/// Smooth sliding segmented control with per-option semantic color and hover tips.
public struct TactileSegmentedControl<T: Hashable & Identifiable>: View {
    public let options: [T]
    @Binding public var selection: T
    public let title: (T) -> String
    public var symbol: ((T) -> String)?
    public var accentColor: (T) -> Color
    public var tooltip: ((T) -> String)?
    public var onHoverOption: ((T?) -> Void)?

    @Namespace private var pillNamespace
    @Environment(\.colorScheme) private var colorScheme

    public init(
        options: [T],
        selection: Binding<T>,
        title: @escaping (T) -> String,
        symbol: ((T) -> String)? = nil,
        accentColor: @escaping (T) -> Color = { _ in KCStyle.accent },
        tooltip: ((T) -> String)? = nil,
        onHoverOption: ((T?) -> Void)? = nil
    ) {
        self.options = options
        self._selection = selection
        self.title = title
        self.symbol = symbol
        self.accentColor = accentColor
        self.tooltip = tooltip
        self.onHoverOption = onHoverOption
    }

    public var body: some View {
        HStack(spacing: 3) {
            ForEach(options) { option in
                let isSelected = selection == option
                let tint = accentColor(option)
                Button {
                    withAnimation(.spring(response: 0.26, dampingFraction: 0.82)) {
                        selection = option
                    }
                } label: {
                    HStack(spacing: 5) {
                        if let symbol {
                            Image(systemName: symbol(option))
                                .font(.caption2.weight(.semibold))
                        }
                        Text(title(option))
                            .font(.caption.weight(.semibold))
                            .lineLimit(1)
                    }
                    .foregroundStyle(isSelected ? Color.white : Color.secondary)
                    .padding(.vertical, 6)
                    .padding(.horizontal, 8)
                    .frame(maxWidth: .infinity)
                    .background {
                        if isSelected {
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .fill(tint)
                                .matchedGeometryEffect(id: "activeSegment", in: pillNamespace)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(tooltip?(option) ?? "")
                .kcOnHover { hovering in
                    onHoverOption?(hovering ? option : nil)
                }
            }
        }
        .padding(3)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(colorScheme == .dark ? Color.black.opacity(0.32) : Color.black.opacity(0.06))
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
                )
        )
    }
}

#Preview("TactileSegmentedControl") {
    struct Demo: View {
        @State private var selection: ChargingStrategyDemo = .balanced
        var body: some View {
            TactileSegmentedControl(
                options: ChargingStrategyDemo.allCases,
                selection: $selection,
                title: { $0.rawValue.capitalized },
                symbol: { $0.symbol },
                accentColor: { $0.color }
            )
            .frame(width: 340)
            .padding(24)
        }
    }
    return Demo()
}

private enum ChargingStrategyDemo: String, CaseIterable, Identifiable {
    case fast, balanced, eco
    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .fast: return "bolt.fill"
        case .balanced: return "scalemass.fill"
        case .eco: return "leaf.fill"
        }
    }
    var color: Color {
        switch self {
        case .fast: return KCStyle.accent
        case .balanced: return .orange
        case .eco: return KCStyle.charging
        }
    }
}
