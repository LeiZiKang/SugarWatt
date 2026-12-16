import SwiftUI
import KangChargeCore

private struct PillContrast: View {
    var body: some View {
        VStack(spacing: 0) {
            ForEach([Color(red: 0.34, green: 0.41, blue: 0.67), .white, .black], id: \.self) { color in
                Image(nsImage: MacPowerPill(.surplus).image())
                    .frame(width: 200, height: 36).background(color)
            }
        }
    }
}

#Preview("Menu Bar Pill · Wallpaper Contrast Strip") { PillContrast() }
#Preview("Menu Bar Pill · Chinese Wallpaper Contrast Strip") { PillContrast().environment(\.locale, Locale(identifier: "zh-Hans")) }

/// Equality only includes what is drawn, so sensor timestamps never invalidate the item.
struct MacPowerPill: Equatable {
    let usage: String
    let input: String
    let dim: Bool

    init(_ sample: MacPowerSnapshot) {
        usage = Self.label(sample.load, estimated: sample.estimatedLoad)
        input = Self.label(sample.input, estimated: sample.estimatedInput)
        dim = sample.external == false || sample.input == nil
    }

    private static func label(_ value: Double?, estimated: Bool) -> String {
        guard let value else { return "—" }
        return (estimated ? "≈" : "") + String(Int(value.rounded()))
    }

    var description: String {
        String(localized: "Mac Usage \(usage) W, Power In \(input) W")
    }

    @MainActor func image(height: CGFloat = 22) -> NSImage {
        let renderer = ImageRenderer(content: PillArtwork(pill: self).frame(height: height))
        renderer.scale = 2
        guard let cg = renderer.cgImage else { return NSImage(size: .zero) }
        let image = NSImage(cgImage: cg, size: NSSize(width: CGFloat(cg.width) / 2, height: height))
        image.isTemplate = false
        return image
    }
}

private struct PillArtwork: View {
    let pill: MacPowerPill

    var body: some View {
        HStack(spacing: 14) {
            metric(pill.usage, symbol: "waveform.path.ecg.rectangle", tint: Color(red: 54/255, green: 214/255, blue: 168/255))
            metric(pill.input, symbol: "bolt.fill", tint: Color(red: 1, green: 93/255, blue: 108/255), dim: pill.dim)
        }
        .padding(.horizontal, 10)
        .frame(width: 140)
        .frame(maxHeight: .infinity)
        .background(Color(red: 27/255, green: 30/255, blue: 46/255), in: Capsule())
        .overlay(Capsule().strokeBorder(.white.opacity(0.14), lineWidth: 0.75))
        .environment(\.layoutDirection, .leftToRight)
    }

    private func metric(_ text: String, symbol: String, tint: Color, dim: Bool = false) -> some View {
        HStack(spacing: 2) {
            Image(systemName: symbol)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(dim ? .white.opacity(0.4) : tint)
            Text(verbatim: text)
                .font(.system(size: 12.5, weight: .bold).monospacedDigit())
                .foregroundStyle(.white.opacity(dim ? 0.4 : 1))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(width: 24)
            Text(verbatim: "W")
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(.white.opacity(dim ? 0.4 : 0.65))
                .fixedSize()
                .frame(width: 12)
        }
    }
}
