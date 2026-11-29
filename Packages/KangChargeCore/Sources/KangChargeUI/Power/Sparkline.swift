import SwiftUI

/// Lightweight area + line sparkline used by widgets, tiles, and dashboards.
public struct Sparkline: View {
    public var values: [Double]
    public var color: Color
    public var lineWidth: CGFloat

    public init(values: [Double], color: Color = KCStyle.accent, lineWidth: CGFloat = 1.8) {
        self.values = values
        self.color = color
        self.lineWidth = lineWidth
    }

    public var body: some View {
        GeometryReader { proxy in
            let points = normalized(in: proxy.size)
            if points.count > 1 {
                ZStack {
                    Path { path in
                        path.move(to: CGPoint(x: points[0].x, y: proxy.size.height))
                        points.forEach { path.addLine(to: $0) }
                        path.addLine(to: CGPoint(x: points[points.count - 1].x, y: proxy.size.height))
                        path.closeSubpath()
                    }
                    .fill(LinearGradient(colors: [color.opacity(0.24), color.opacity(0.01)], startPoint: .top, endPoint: .bottom))
                    Path { path in
                        path.move(to: points[0])
                        points.dropFirst().forEach { path.addLine(to: $0) }
                    }
                    .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round))
                }
            }
        }
    }

    private func normalized(in size: CGSize) -> [CGPoint] {
        guard values.count > 1, let lo = values.min(), let hi = values.max() else { return [] }
        let span = max(hi - lo, 1)
        return values.enumerated().map { i, v in
            CGPoint(x: size.width * Double(i) / Double(values.count - 1),
                    y: size.height * (1 - (v - lo) / span * 0.85) - 1)
        }
    }
}

#Preview("Sparkline") {
    Sparkline(values: [40, 52, 48, 61, 58, 72, 66, 80, 77, 90, 86])
        .frame(width: 160, height: 44)
        .padding(24)
}
