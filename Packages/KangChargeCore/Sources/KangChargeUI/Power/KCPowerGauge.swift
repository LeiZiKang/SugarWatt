import SwiftUI
import KangChargeCore

/// Visual style of the car-dashboard power gauge (Mac / iPhone). watchOS keeps the ring.
/// The user picks one in Settings; the choice is shared with widgets through the App Group.
public enum KCPowerGaugeStyle: String, CaseIterable, Identifiable, Sendable {
    /// Classic speedometer: 240° dial, tick scale with watt labels, needle + hub.
    case speedometer
    /// Sport tachometer: LED-style tick segments that light up, redline zone, needle.
    case tachometer

    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .speedometer: return String(localized: "Speedometer", bundle: .module)
        case .tachometer: return String(localized: "Tachometer", bundle: .module)
        }
    }

    /// App Group key (persisted — never rename).
    public static let storageKey = "powerGaugeStyle.v1"
    public static let defaultStyle: KCPowerGaugeStyle = .speedometer
}

/// Power gauge that follows the user's saved style (Settings → Power Gauge Style).
public struct KCStoredPowerGauge: View {
    public let watts: Double
    public let maxWatts: Double
    public var showsScale: Bool
    public var showsReadout: Bool
    @AppStorage(KCPowerGaugeStyle.storageKey, store: AppConfig.defaults)
    private var style: KCPowerGaugeStyle = KCPowerGaugeStyle.defaultStyle

    public init(watts: Double, maxWatts: Double, showsScale: Bool = true, showsReadout: Bool = true) {
        self.watts = watts
        self.maxWatts = maxWatts
        self.showsScale = showsScale
        self.showsReadout = showsReadout
    }

    public var body: some View {
        KCPowerGauge(watts: watts, maxWatts: maxWatts, style: style, showsScale: showsScale, showsReadout: showsReadout)
    }
}

/// Settings control: two tappable gauge thumbnails. `onChange` lets the app reload widgets.
public struct KCPowerGaugeStylePicker: View {
    @AppStorage(KCPowerGaugeStyle.storageKey, store: AppConfig.defaults)
    private var style: KCPowerGaugeStyle = KCPowerGaugeStyle.defaultStyle
    var onChange: (KCPowerGaugeStyle) -> Void

    public init(onChange: @escaping (KCPowerGaugeStyle) -> Void = { _ in }) {
        self.onChange = onChange
    }

    public var body: some View {
        HStack(spacing: 12) {
            ForEach(KCPowerGaugeStyle.allCases) { option in
                let isOn = option == style
                Button {
                    style = option
                    onChange(option)
                } label: {
                    VStack(spacing: 8) {
                        KCPowerGauge(watts: 92, maxWatts: 160, style: option, showsReadout: false)
                            .frame(width: 72, height: 72)
                        Text(option.title)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(isOn ? KCStyle.accent : .secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color.primary.opacity(isOn ? 0.06 : 0.02))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(isOn ? KCStyle.accent : Color.primary.opacity(0.08), lineWidth: isOn ? 1.5 : 0.75)
                    )
                    .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        .animation(.spring(response: 0.25, dampingFraction: 0.85), value: style)
    }
}

/// Car-style power load gauge: reads as "how hard the charger is working", not as a battery level.
/// Pure SwiftUI paths (no Swift Charts), so it is safe in Xcode Previews.
public struct KCPowerGauge: View {
    public let watts: Double
    public let maxWatts: Double
    public var style: KCPowerGaugeStyle
    /// Show watt labels on the scale (auto-hidden below 110 pt).
    public var showsScale: Bool
    /// Show the percent / budget readout in the dial's bottom gap.
    public var showsReadout: Bool

    @Environment(\.colorScheme) private var colorScheme

    public init(watts: Double, maxWatts: Double, style: KCPowerGaugeStyle = .speedometer,
                showsScale: Bool = true, showsReadout: Bool = true) {
        self.watts = watts
        self.maxWatts = maxWatts
        self.style = style
        self.showsScale = showsScale
        self.showsReadout = showsReadout
    }

    // Dial geometry: 240° sweep opening at the bottom (SwiftUI angles: 0° = right, clockwise).
    static let startAngle = 150.0
    static let sweep = 240.0
    /// Load above this fraction is drawn in the redline colour.
    static let redline = 0.85

    private var fraction: Double {
        maxWatts > 0 ? min(max(watts / maxWatts, 0), 1) : 0
    }

    private func angle(at f: Double) -> Angle {
        .degrees(Self.startAngle + Self.sweep * f)
    }

    private var loadColor: Color {
        fraction >= Self.redline ? Color(red: 0.93, green: 0.27, blue: 0.22) : KCStyle.accent
    }

    private var trackColor: Color { Color.primary.opacity(colorScheme == .dark ? 0.12 : 0.08) }

    public var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let scaleVisible = showsScale && size >= 110
            ZStack {
                switch style {
                case .speedometer: speedometer(size: size, scaleVisible: scaleVisible)
                case .tachometer: tachometer(size: size, scaleVisible: scaleVisible)
                }
                if showsReadout {
                    readout(size: size)
                }
            }
            .frame(width: size, height: size)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
        .animation(.spring(response: 0.55, dampingFraction: 0.72), value: fraction)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Power load")
        .accessibilityValue("\(Int((fraction * 100).rounded())) percent, \(KCFormat.watts(watts)) of \(Int(maxWatts)) watts")
    }

    // MARK: - Speedometer

    private func speedometer(size: CGFloat, scaleVisible: Bool) -> some View {
        let line = max(size * 0.045, 3)
        let radius = size / 2 - line / 2
        return ZStack {
            // Track + subtle redline band.
            DialArc(start: angle(at: 0), end: angle(at: 1))
                .stroke(trackColor, style: StrokeStyle(lineWidth: line, lineCap: .round))
            DialArc(start: angle(at: Self.redline), end: angle(at: 1))
                .stroke(Color.red.opacity(0.28), style: StrokeStyle(lineWidth: line, lineCap: .round))
            DialArc(start: angle(at: 0), end: angle(at: fraction))
                .stroke(loadColor, style: StrokeStyle(lineWidth: line, lineCap: .round))
            ticks(count: 40, major: 5, radius: radius - line * 1.4, size: size, lit: nil)
            if scaleVisible {
                scaleLabels(radius: radius - line * 1.4 - size * 0.13, size: size)
            }
            needle(size: size, length: radius - line * 1.6)
        }
    }

    // MARK: - Tachometer

    private func tachometer(size: CGFloat, scaleVisible: Bool) -> some View {
        let radius = size / 2
        return ZStack {
            ticks(count: 32, major: 4, radius: radius - 1, size: size, lit: fraction, segment: true)
            if scaleVisible {
                scaleLabels(radius: radius - size * 0.24, size: size)
            }
            needle(size: size, length: radius - size * 0.07)
        }
    }

    // MARK: - Shared parts

    /// Tick marks along the dial. With `lit`, ticks up to the value light up (LED tachometer).
    private func ticks(count: Int, major: Int, radius: CGFloat, size: CGFloat, lit: Double?, segment: Bool = false) -> some View {
        ZStack {
            ForEach(0...count, id: \.self) { i in
                let f = Double(i) / Double(count)
                let isMajor = i % major == 0
                let length = segment ? size * 0.09 : (isMajor ? size * 0.07 : size * 0.035)
                let width = segment ? max(size * 0.022, 2) : (isMajor ? max(size * 0.014, 1.5) : max(size * 0.008, 1))
                let isLit = lit.map { f <= $0 + 0.0001 } ?? false
                let color: Color = {
                    if segment {
                        if isLit { return f >= Self.redline ? Color(red: 0.93, green: 0.27, blue: 0.22) : KCStyle.accent }
                        return f >= Self.redline ? Color.red.opacity(0.25) : trackColor
                    }
                    return f >= Self.redline ? Color.red.opacity(0.7) : Color.primary.opacity(isMajor ? 0.55 : 0.25)
                }()
                Capsule()
                    .fill(color)
                    .frame(width: length, height: width)
                    .offset(x: radius - length / 2)
                    .rotationEffect(angle(at: f))
            }
        }
    }

    /// Watt labels at 0, 25, 50, 75 and 100 % of the budget.
    private func scaleLabels(radius: CGFloat, size: CGFloat) -> some View {
        ZStack {
            ForEach(0..<5, id: \.self) { i in
                let f = Double(i) / 4
                let a = angle(at: f).radians
                Text("\(Int((maxWatts * f).rounded()))")
                    .font(.system(size: max(size * 0.065, 8), weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(f >= Self.redline ? Color.red.opacity(0.8) : Color.secondary)
                    .offset(x: radius * cos(a), y: radius * sin(a))
            }
        }
    }

    private func needle(size: CGFloat, length: CGFloat) -> some View {
        let width = max(size * 0.022, 2)
        return ZStack {
            Capsule()
                .fill(loadColor)
                .frame(width: length, height: width)
                .offset(x: length / 2)
                .rotationEffect(angle(at: fraction))
                .shadow(color: loadColor.opacity(0.35), radius: 3)
            Circle()
                .fill(Color(white: colorScheme == .dark ? 0.85 : 0.2))
                .frame(width: max(size * 0.09, 6), height: max(size * 0.09, 6))
            Circle()
                .fill(loadColor)
                .frame(width: max(size * 0.035, 3), height: max(size * 0.035, 3))
        }
    }

    /// Percent + budget in the dial's bottom opening.
    private func readout(size: CGFloat) -> some View {
        VStack(spacing: 0) {
            Text("\(Int((fraction * 100).rounded()))%")
                .font(.system(size: max(size * 0.15, 9), weight: .semibold, design: .rounded))
                .monospacedDigit()
                .contentTransition(.numericText(value: fraction))
            if size >= 90 {
                Text("of \(Int(maxWatts))W")
                    .font(.system(size: max(size * 0.075, 7), weight: .medium))
                    .foregroundStyle(.secondary)
            }
        }
        .offset(y: size * 0.30)
    }
}

/// Circular arc between two angles, clockwise, centred in the rect.
struct DialArc: Shape {
    var start: Angle
    var end: Angle

    var animatableData: AnimatablePair<Double, Double> {
        get { AnimatablePair(start.degrees, end.degrees) }
        set { start = .degrees(newValue.first); end = .degrees(newValue.second) }
    }

    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.addArc(center: CGPoint(x: rect.midX, y: rect.midY),
                 radius: min(rect.width, rect.height) / 2,
                 startAngle: start, endAngle: end, clockwise: false)
        return p
    }
}

// MARK: - Previews

private struct GaugeComparison: View {
    @State private var watts: Double = 3.7
    let maxWatts: Double = 160

    var body: some View {
        VStack(spacing: 22) {
            Text("Power Gauge · Speedometer / Tachometer").font(.headline)
            HStack(spacing: 10) {
                ForEach(KCPowerGaugeStyle.allCases) { style in
                    VStack(spacing: 8) {
                        KCPowerGauge(watts: watts, maxWatts: maxWatts, style: style)
                            .frame(width: 108, height: 108)
                        Text(style.title).font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                    }
                }
            }
            VStack(spacing: 4) {
                Slider(value: $watts, in: 0...maxWatts)
                Text("\(KCFormat.watts(watts)) W of \(Int(maxWatts)) W · drag to see the needle and redline")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: 360)
        }
        .padding(16)
    }
}

/// The Mac Overview hero layout from the screenshot, with each gauge style swapped in.
private struct MacHeroMock: View {
    let style: KCPowerGaugeStyle
    let watts: Double

    var body: some View {
        HStack(spacing: 20) {
            KCPowerGauge(watts: watts, maxWatts: 160, style: style)
                .frame(width: 140, height: 140)
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(KCFormat.watts(watts))
                        .font(.system(size: 52, weight: .light, design: .rounded))
                        .monospacedDigit()
                    Text("W").font(.title).foregroundStyle(.secondary)
                }
                Text("\(KCFormat.watts(160 - watts)) W headroom free")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(12)
    }
}

#Preview("Power Gauge · Interactive") {
    GaugeComparison()
}

#Preview("Power Gauge · Low / Mid / Redline") {
    VStack(spacing: 18) {
        ForEach(KCPowerGaugeStyle.allCases) { style in
            HStack(spacing: 18) {
                ForEach([3.7, 72.0, 148.0], id: \.self) { w in
                    KCPowerGauge(watts: w, maxWatts: 160, style: style)
                        .frame(width: 100, height: 100)
                }
            }
        }
    }
    .padding(24)
}

#Preview("Power Gauge · Mac Hero Layout") {
    VStack(spacing: 8) {
        ForEach(KCPowerGaugeStyle.allCases) { style in
            MacHeroMock(style: style, watts: 3.7)
        }
    }
    .padding()
    .preferredColorScheme(.dark)
}

#Preview("Power Gauge · Settings Picker") {
    Form {
        Section("Power Gauge Style") {
            KCPowerGaugeStylePicker()
        }
    }
}

#Preview("Power Gauge · Small Sizes (iPhone tiles)") {
    HStack(spacing: 20) {
        ForEach(KCPowerGaugeStyle.allCases) { style in
            VStack(spacing: 12) {
                KCPowerGauge(watts: 90.5, maxWatts: 160, style: style).frame(width: 60, height: 60)
                KCPowerGauge(watts: 90.5, maxWatts: 160, style: style).frame(width: 80, height: 80)
            }
        }
    }
    .padding(24)
}
