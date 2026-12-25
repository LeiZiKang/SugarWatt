import SwiftUI
import KangChargeCore

// MARK: - 4. Reusable 8-Segment Hardware LED Power Pressure Meter

/// CoCan dot-matrix inspired segmented load/pressure gauge (green -> amber -> vermilion).
/// Communicates how close a port is to its maximum watt rating (e.g. 60 W / 60 W = all segments lit).
public struct PowerPressureMeter: View {
    public let watts: Double
    public let maxWatts: Double
    public var segments: Int
    public var segmentWidth: CGFloat
    public var segmentHeight: CGFloat
    public var animated: Bool

    @State private var pulse = false

    public init(
        watts: Double,
        maxWatts: Double,
        segments: Int = 8,
        segmentWidth: CGFloat = 7,
        segmentHeight: CGFloat = 7.5,
        animated: Bool = true
    ) {
        self.watts = watts
        self.maxWatts = maxWatts
        self.segments = max(4, segments)
        self.segmentWidth = segmentWidth
        self.segmentHeight = segmentHeight
        self.animated = animated
    }

    private var ratio: Double {
        guard maxWatts > 0, watts > 0.1 else { return 0 }
        return min(max(watts / maxWatts, 0), 1)
    }

    private var activeCount: Int {
        guard ratio > 0 else { return 0 }
        return min(segments, max(1, Int((ratio * Double(segments)).rounded(.up))))
    }

    private func color(for index: Int) -> Color {
        let pos = Double(index + 1) / Double(segments)
        if pos > 0.75 { return KCStyle.accent }
        if pos > 0.50 { return Color(red: 0.95, green: 0.64, blue: 0.11) }
        return KCStyle.charging
    }

    private var shouldAnimate: Bool {
        animated && ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] != "1"
    }

    public var body: some View {
        let count = activeCount
        let anim = shouldAnimate
        HStack(spacing: 2.5) {
            ForEach(0..<segments, id: \.self) { idx in
                let isLit = idx < count
                let isLeading = isLit && idx == count - 1
                let isNextBuffer = anim && count > 0 && count < segments && idx == count

                RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                    .fill(
                        isLit
                            ? color(for: idx).opacity(isLeading && anim && pulse ? 0.62 : 1.0)
                            : (isNextBuffer
                                ? color(for: idx).opacity(pulse ? 0.28 : 0.08)
                                : Color.primary.opacity(0.09))
                    )
                    .frame(width: segmentWidth, height: segmentHeight)
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.78), value: count)
        .onAppear {
            guard anim, count > 0 else { return }
            withAnimation(.easeInOut(duration: 1.05).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
        .onChange(of: count > 0) { _, active in
            if anim && active {
                withAnimation(.easeInOut(duration: 1.05).repeatForever(autoreverses: true)) {
                    pulse = true
                }
            } else {
                withAnimation(.easeOut(duration: 0.2)) {
                    pulse = false
                }
            }
        }
        .onDisappear {
            pulse = false
        }
        .accessibilityElement()
        .accessibilityLabel("Power load")
        .accessibilityValue("\(Int((ratio * 100).rounded()))%")
    }
}
