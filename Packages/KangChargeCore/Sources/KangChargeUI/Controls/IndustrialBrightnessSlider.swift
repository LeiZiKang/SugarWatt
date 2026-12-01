import SwiftUI
import KangChargeCore

/// Industrial 4-stop discrete LED brightness slider (1 block = 1 hardware state).
public struct IndustrialBrightnessSlider: View {
    @Binding public var level: DisplayLevel
    @Environment(\.colorScheme) private var colorScheme
    @State private var isDragging = false

    private let levels = DisplayLevel.allCases

    public init(level: Binding<DisplayLevel>) {
        self._level = level
    }

    /// Semantic color for each hardware brightness stop.
    public static func color(for level: DisplayLevel) -> Color {
        switch level {
        case .off: return Color.secondary
        case .low: return Color.teal
        case .medium: return Color.orange
        case .high: return KCStyle.accent
        }
    }

    private func stepIndex(for level: DisplayLevel) -> Int {
        levels.firstIndex(of: level) ?? 2
    }

    public var body: some View {
        content
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(String(localized: "Screen brightness", bundle: .module)))
            .accessibilityValue(Text(level.localizedName))
            .accessibilityAdjustableAction { direction in
                let index = levels.firstIndex(of: level) ?? 0
                switch direction {
                case .increment: if index + 1 < levels.count { level = levels[index + 1] }
                case .decrement: if index > 0 { level = levels[index - 1] }
                @unknown default: break
                }
            }
    }

    @ViewBuilder private var content: some View {
        let activeColor = Self.color(for: level)
        let step = stepIndex(for: level)

        VStack(spacing: 8) {
            GeometryReader { geo in
                let count = max(1, levels.count)
                let trackPad: CGFloat = 5
                let spacing: CGFloat = 5
                let cellW = max(1, (geo.size.width - trackPad * 2 - spacing * CGFloat(count - 1)) / CGFloat(count))
                let thumbW: CGFloat = 20
                let thumbCenterX = trackPad + CGFloat(step) * (cellW + spacing) + cellW / 2
                let thumbX = thumbCenterX - thumbW / 2

                ZStack(alignment: .leading) {
                    // 4 honest discrete LED blocks — 1-to-1 with Off / Low / Med / High API stops
                    HStack(spacing: spacing) {
                        ForEach(Array(levels.enumerated()), id: \.element.id) { idx, item in
                            let isLit = (step == 0 && idx == 0) || (step > 0 && idx > 0 && idx <= step)
                            let blockColor = Self.color(for: item)
                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                .fill(
                                    isLit
                                        ? (idx == 0 ? Color.secondary.opacity(0.32) : blockColor)
                                        : Color.primary.opacity(colorScheme == .dark ? 0.09 : 0.07)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                                        .strokeBorder(
                                            idx == step ? blockColor.opacity(0.85) : Color.clear,
                                            lineWidth: 1
                                        )
                                )
                                .shadow(color: (isLit && idx > 0) ? blockColor.opacity(0.45) : .clear, radius: 4)
                        }
                    }
                    .padding(trackPad)
                    .frame(height: 28)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(colorScheme == .dark ? Color.black.opacity(0.46) : Color.black.opacity(0.07))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .strokeBorder(activeColor.opacity(step > 0 ? 0.35 : 0.14), lineWidth: 1)
                            )
                    )

                    // Tactile machined slider handle snapped directly to each stop's center
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(colorScheme == .dark ? Color(white: 0.92) : Color.white)
                        .overlay(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .strokeBorder(activeColor, lineWidth: 1.5)
                        )
                        .overlay(
                            HStack(spacing: 2) {
                                Capsule().fill(activeColor.opacity(0.85)).frame(width: 1.5, height: 11)
                                Capsule().fill(activeColor.opacity(0.85)).frame(width: 1.5, height: 11)
                            }
                        )
                        .frame(width: thumbW, height: 32)
                        .shadow(color: Color.black.opacity(0.32), radius: 4, y: 1)
                        .scaleEffect(isDragging ? 1.07 : 1.0)
                        .offset(x: thumbX)
                        .animation(.spring(response: 0.22, dampingFraction: 0.8), value: step)
                        .animation(.easeOut(duration: 0.12), value: isDragging)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            isDragging = true
                            let ratio = min(max(value.location.x / max(1, geo.size.width), 0), 0.999)
                            let idx = Int(ratio * CGFloat(count))
                            let next = levels[min(max(idx, 0), count - 1)]
                            if next != level {
                                withAnimation(.spring(response: 0.2, dampingFraction: 0.85)) {
                                    level = next
                                }
                            }
                        }
                        .onEnded { _ in
                            isDragging = false
                        }
                )
            }
            .frame(height: 34)

            HStack(spacing: 5) {
                ForEach(levels) { item in
                    let isSelected = item == level
                    let itemColor = Self.color(for: item)
                    Button {
                        withAnimation(.spring(response: 0.22, dampingFraction: 0.85)) {
                            level = item
                        }
                    } label: {
                        Text(item.localizedName)
                            .font(.system(size: 11, weight: isSelected ? .bold : .medium))
                            .foregroundStyle(isSelected ? itemColor : .secondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 3)
                            .background(
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .fill(isSelected ? itemColor.opacity(0.14) : Color.clear)
                            )
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

#Preview("IndustrialBrightnessSlider · Interactive") {
    struct Demo: View {
        @State private var level: DisplayLevel = .medium
        var body: some View {
            IndustrialBrightnessSlider(level: $level)
                .frame(width: 320)
                .padding(24)
        }
    }
    return Demo()
}
