import SwiftUI
import KangChargeCore

// Charging Live Activity UI (Lock Screen / Notification Center banner and Dynamic Island),
// drawn by `Apps/iOS/Widget/ChargingLiveActivity.swift`. Built as plain views so they preview
// anywhere. The Lock Screen style is the user's choice (Settings); the Dynamic Island uses the
// capacity ring when compact/minimal and the LED meter when expanded.

/// Data a Live Activity can show (mirrors `ChargingActivityAttributes` plus per-port watts).
public struct KCLiveChargeModel: Sendable {
    public struct Port: Sendable, Identifiable {
        public var label: String
        public var watts: Double
        public var isUSBA: Bool
        public var id: String { label }
        public init(label: String, watts: Double, isUSBA: Bool) {
            self.label = label
            self.watts = watts
            self.isUSBA = isUSBA
        }
    }

    public var chargerName: String
    public var watts: Double
    public var maxWatts: Double
    public var mode: ChargingStrategy?
    public var chargingCount: Int
    public var topDevice: String?
    public var ports: [Port]
    /// When the charger reading was taken; shown as "3 min ago" because the app can only
    /// refresh the activity while it is polling.
    public var updatedAt: Date

    public init(chargerName: String, watts: Double, maxWatts: Double, mode: ChargingStrategy?,
                chargingCount: Int, topDevice: String?, ports: [Port], updatedAt: Date = .now) {
        self.chargerName = chargerName
        self.watts = watts
        self.maxWatts = maxWatts
        self.mode = mode
        self.chargingCount = chargingCount
        self.topDevice = topDevice
        self.ports = ports
        self.updatedAt = updatedAt
    }

    var fraction: Double { maxWatts > 0 ? min(max(watts / maxWatts, 0), 1) : 0 }
    var wattsText: String { KCFormat.watts(watts) }
    var statusLine: String {
        if let topDevice {
            return String(localized: "\(chargingCount) charging · \(topDevice)", bundle: .module)
        }
        return String(localized: "\(chargingCount) charging", bundle: .module)
    }

    public static let sample = KCLiveChargeModel(
        chargerName: "Desk Charger", watts: 92.4, maxWatts: 160, mode: .fast, chargingCount: 4,
        topDevice: "MacBook Pro",
        ports: [
            .init(label: "C1", watts: 61.4, isUSBA: false),
            .init(label: "C2", watts: 18.2, isUSBA: false),
            .init(label: "C3", watts: 8.0, isUSBA: false),
            .init(label: "C4", watts: 0, isUSBA: false),
            .init(label: "A", watts: 4.8, isUSBA: true)
        ],
        updatedAt: .now.addingTimeInterval(-3 * 60)
    )
}

/// Lock Screen / Notification Center style, chosen in Settings and shared through the App Group.
public enum KCLiveActivityStyle: String, CaseIterable, Identifiable, Sendable {
    /// Car-style gauge, matching the app's Overview.
    case gauge
    /// Big watts plus one mini bar per port (default).
    case ports
    /// Big number and an LED segment meter, like the Mac matrix widget.
    case meter

    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .gauge: return String(localized: "Gauge", bundle: .module)
        case .ports: return String(localized: "Ports", bundle: .module)
        case .meter: return String(localized: "LED Meter", bundle: .module)
        }
    }

    /// App Group key (persisted — never rename).
    public static let storageKey = "liveActivityStyle.v1"
    public static let defaultStyle: KCLiveActivityStyle = .ports
}

#if os(iOS)
public extension KCLiveChargeModel {
    init(attributes: ChargingActivityAttributes, state: ChargingActivityAttributes.ContentState) {
        self.init(
            chargerName: attributes.chargerName,
            watts: state.totalWatts,
            maxWatts: attributes.maxWatts,
            mode: state.mode,
            chargingCount: state.chargingCount,
            topDevice: state.topDeviceName,
            ports: (state.ports ?? []).map { Port(label: $0.label, watts: $0.watts, isUSBA: $0.isUSBA) },
            updatedAt: state.updatedAt
        )
    }
}
#endif

// MARK: - Shared atoms

/// Self-updating "3 min ago" for surfaces the app can't refresh continuously (Live Activities).
/// The system re-renders it every minute without waking the app.
public struct KCUpdatedAgoText: View {
    let date: Date

    public init(_ date: Date) { self.date = date }

    public var body: some View {
        if #available(iOS 18, macOS 15, watchOS 11, *) {
            Text(.currentDate, format: .reference(to: date, allowedFields: [.day, .hour, .minute]))
        } else {
            Text(date, style: .relative)
        }
    }
}

/// Clock glyph plus `KCUpdatedAgoText`, sized for Live Activity captions.
private struct UpdatedAgo: View {
    let date: Date

    var body: some View {
        Label { KCUpdatedAgoText(date) } icon: { Image(systemName: "clock") }
            .labelStyle(.titleAndIcon)
            .font(.caption2)
            .foregroundStyle(.secondary)
            .lineLimit(1)
    }
}

private struct BigWatts: View {
    let model: KCLiveChargeModel
    var size: CGFloat = 44

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 3) {
            Text(model.wattsText)
                .font(.system(size: size, weight: .bold, design: .rounded))
                .monospacedDigit()
                .contentTransition(.numericText())
                .minimumScaleFactor(0.6)
            Text("W")
                .font(.system(size: size * 0.42, weight: .semibold, design: .rounded))
                .foregroundStyle(.secondary)
        }
        .lineLimit(1)
    }
}

private struct ModeChip: View {
    let mode: ChargingStrategy

    var body: some View {
        Label(mode.shortName, systemImage: mode.symbol)
            .font(.caption.weight(.semibold))
            .foregroundStyle(mode.accentColor)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Capsule().fill(mode.accentColor.opacity(0.18)))
            .lineLimit(1)
    }
}

/// Small 240° arc that fills with load (compact Dynamic Island / Lock Screen badge).
private struct MiniArc: View {
    let fraction: Double
    var lineWidth: CGFloat = 3

    var body: some View {
        ZStack {
            Circle().trim(from: 0, to: 2 / 3)
                .stroke(Color.white.opacity(0.2), style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
            Circle().trim(from: 0, to: 2 / 3 * fraction)
                .stroke(fraction > 0.85 ? Color.red : KCStyle.accent,
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
        }
        .rotationEffect(.degrees(150))
    }
}

private struct PortBars: View {
    let ports: [KCLiveChargeModel.Port]
    var barHeight: CGFloat = 26
    /// Per-port scale (the charger's single-port maximum).
    var scale: Double = 140

    var body: some View {
        HStack(spacing: 8) {
            ForEach(ports) { port in
                let active = port.watts > 0.5
                VStack(spacing: 4) {
                    ZStack(alignment: .bottom) {
                        Capsule().fill(Color.white.opacity(0.12))
                        Capsule()
                            .fill(active ? KCStyle.accent : Color.clear)
                            .frame(height: max(4, barHeight * min(port.watts / scale * 1.6, 1)))
                    }
                    .frame(width: 8, height: barHeight)
                    Text(port.label)
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundStyle(active ? .primary : .tertiary)
                    Text(active ? "\(Int(port.watts.rounded()))" : "–")
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }
}

private struct LEDMeter: View {
    let fraction: Double
    var segments = 24
    var height: CGFloat = 10

    var body: some View {
        HStack(spacing: 2.5) {
            ForEach(0..<segments, id: \.self) { i in
                let lit = Double(i) < fraction * Double(segments)
                let redline = Double(i) >= Double(segments) * 0.85
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(lit ? (redline ? Color.red : KCStyle.accent) : Color.white.opacity(0.12))
            }
        }
        .frame(height: height)
    }
}

// MARK: - Lock Screen / Notification Center

public struct KCLiveActivityLockScreen: View {
    let style: KCLiveActivityStyle
    let model: KCLiveChargeModel

    public init(style: KCLiveActivityStyle, model: KCLiveChargeModel) {
        self.style = style
        self.model = model
    }

    public var body: some View {
        Group {
            switch style {
            case .gauge: gauge
            case .ports: ports
            case .meter: meter
            }
        }
        .padding(16)
        .environment(\.colorScheme, .dark)
    }

    private var gauge: some View {
        HStack(spacing: 16) {
            KCPowerGauge(watts: model.watts, maxWatts: model.maxWatts, showsScale: false, showsReadout: false)
                .frame(width: 86, height: 86)
            VStack(alignment: .leading, spacing: 6) {
                Text(model.chargerName)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                BigWatts(model: model, size: 40)
                HStack(spacing: 8) {
                    if let mode = model.mode { ModeChip(mode: mode) }
                    Text(String(localized: "\(model.chargingCount) charging", bundle: .module))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                UpdatedAgo(date: model.updatedAt)
            }
            Spacer(minLength: 0)
        }
    }

    private var ports: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(model.chargerName, systemImage: "bolt.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(KCStyle.accent)
                Spacer()
                UpdatedAgo(date: model.updatedAt)
                if let mode = model.mode { ModeChip(mode: mode) }
            }
            HStack(alignment: .bottom, spacing: 14) {
                VStack(alignment: .leading, spacing: 0) {
                    BigWatts(model: model, size: 40)
                    Text(String(localized: "of \(Int(model.maxWatts)) W", bundle: .module))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                PortBars(ports: model.ports)
            }
        }
    }

    private var meter: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                BigWatts(model: model, size: 46)
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    if let mode = model.mode {
                        Label(mode.shortName, systemImage: mode.symbol)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(mode.accentColor)
                    }
                    Text(model.statusLine)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    UpdatedAgo(date: model.updatedAt)
                }
            }
            LEDMeter(fraction: model.fraction)
        }
    }
}

/// Lock Screen banner in the style saved in Settings.
public struct KCStoredLiveActivityLockScreen: View {
    let model: KCLiveChargeModel
    @AppStorage(KCLiveActivityStyle.storageKey, store: AppConfig.defaults)
    private var style: KCLiveActivityStyle = KCLiveActivityStyle.defaultStyle

    public init(model: KCLiveChargeModel) { self.model = model }

    public var body: some View {
        // Activities started before per-port data existed fall back to the meter.
        KCLiveActivityLockScreen(style: style == .ports && model.ports.isEmpty ? .meter : style, model: model)
    }
}

// MARK: - Dynamic Island parts

/// Pieces for `DynamicIsland { expanded regions } compactLeading/Trailing/minimal`:
/// a capacity ring when compact or minimal, the LED meter when expanded.
public struct KCLiveIslandParts {
    public let model: KCLiveChargeModel

    public init(model: KCLiveChargeModel) {
        self.model = model
    }

    public var expandedLeading: some View {
        BigWatts(model: model, size: 34).padding(.leading, 6)
    }

    @ViewBuilder public var expandedTrailing: some View {
        if let mode = model.mode { ModeChip(mode: mode).padding(.trailing, 6) }
    }

    public var expandedBottom: some View {
        VStack(alignment: .leading, spacing: 6) {
            LEDMeter(fraction: model.fraction, segments: 28, height: 8)
            HStack {
                Text(model.statusLine)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Spacer(minLength: 6)
                UpdatedAgo(date: model.updatedAt)
            }
        }
        .padding(.horizontal, 6)
    }

    /// Ring filled by load against the charger's total capacity.
    public var compactLeading: some View {
        MiniArc(fraction: model.fraction, lineWidth: 2.5).frame(width: 18, height: 18)
    }

    public var compactTrailing: some View {
        Text("\(Int(model.watts.rounded()))W")
            .font(.system(size: 14, weight: .semibold, design: .rounded))
            .monospacedDigit()
            .contentTransition(.numericText())
    }

    public var minimal: some View {
        MiniArc(fraction: model.fraction, lineWidth: 2.5).frame(width: 18, height: 18)
    }
}

// MARK: - Previews (mock Lock Screen banner and Dynamic Island shapes)

private struct LockScreenMock: View {
    let style: KCLiveActivityStyle

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(style.title).font(.caption.weight(.bold)).foregroundStyle(.white.opacity(0.7))
            KCLiveActivityLockScreen(style: style, model: .sample)
                .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color.black.opacity(0.55)))
                .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(.ultraThinMaterial))
                .foregroundStyle(.white)
        }
    }
}

private struct IslandMock: View {
    var body: some View {
        let parts = KCLiveIslandParts(model: .sample)
        VStack(alignment: .leading, spacing: 8) {
            // Compact: leading / camera gap / trailing.
            HStack(spacing: 0) {
                parts.compactLeading.frame(width: 44)
                Spacer(minLength: 120)
                parts.compactTrailing.frame(minWidth: 44)
            }
            .padding(.horizontal, 10)
            .frame(width: 250, height: 37)
            .background(Capsule().fill(Color.black))
            .frame(maxWidth: .infinity)
            // Expanded.
            VStack(spacing: 8) {
                HStack(alignment: .top) {
                    parts.expandedLeading
                    Spacer()
                    parts.expandedTrailing
                }
                parts.expandedBottom
            }
            .padding(.horizontal, 14)
            .padding(.top, 14)
            .padding(.bottom, 16)
            .frame(width: 372)
            .background(RoundedRectangle(cornerRadius: 44, style: .continuous).fill(Color.black))
            .frame(maxWidth: .infinity)
            // Minimal.
            HStack {
                Spacer()
                parts.minimal.frame(width: 37, height: 37).background(Circle().fill(Color.black))
                Spacer()
            }
        }
        .environment(\.colorScheme, .dark)
        .foregroundStyle(.white)
    }
}

private let wallpaper = LinearGradient(
    colors: [Color(red: 0.16, green: 0.20, blue: 0.32), Color(red: 0.42, green: 0.25, blue: 0.30)],
    startPoint: .top, endPoint: .bottom
)

#Preview("Live Activity · Lock Screen Options") {
    ScrollView {
        VStack(spacing: 18) {
            ForEach(KCLiveActivityStyle.allCases) { LockScreenMock(style: $0) }
        }
        .padding(16)
    }
    .background(wallpaper)
}

#Preview("Live Activity · Dynamic Island") {
    IslandMock()
        .padding(16)
        .background(Color(white: 0.93))
}
