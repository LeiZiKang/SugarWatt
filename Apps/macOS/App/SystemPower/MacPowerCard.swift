import SwiftUI
import KangChargeCore

extension MacPowerSnapshot {
    static let surplus = Self(load: 18.4, input: 65.2, net: 46.8, percent: 84, adapter: 96, external: true)
    static let assist = Self(load: 40.654, input: 27.918, net: -12.736, percent: 98, adapter: 30, external: true)
    static let battery = Self(load: 14.2, input: 0, net: -14.2, percent: 76, external: false)
}

#Preview("Mac Power · Charging Surplus") { MacPowerCard(sample: .surplus).frame(width: 600).padding() }
#Preview("Mac Power · Heavy Load Battery Assist") { MacPowerCard(sample: .assist, compact: true).frame(width: 292).padding() }
#Preview("Mac Power · On Battery Unplugged") { MacPowerCard(sample: .battery).frame(width: 520).padding() }
#Preview("Mac Power · Unavailable / Desktop Fallback") { MacPowerCard(sample: .init(), compact: true).frame(width: 292).padding() }

struct MacPowerCard: View {
    @Environment(MacPowerMonitor.self) private var monitor: MacPowerMonitor?
    var sample: MacPowerSnapshot?
    var compact = false

    private var power: MacPowerSnapshot { sample ?? monitor?.reading?.snapshot ?? .init() }

    var body: some View {
        VStack(alignment: .leading, spacing: compact ? 10 : 12) {
            HStack {
                Label(compact ? String(localized: "This Mac") : String(localized: "This Mac Power"),
                      systemImage: "laptopcomputer")
                    .font(.headline)
                Spacer(minLength: 4)
                Text(batteryInfo).foregroundStyle(.secondary).font(.caption)
            }
            HStack(spacing: compact ? 8 : 18) {
                metric("Mac Usage", icon: "waveform.path.ecg.rectangle", value: power.load,
                       estimated: power.estimatedLoad, tint: .mint)
                metric("Power In", icon: "bolt.fill", value: power.input,
                       estimated: power.estimatedInput, tint: power.external == false ? .secondary : .pink)
            }
            HStack {
                Text(status)
                Spacer(minLength: 4)
                if sample == nil, let read = monitor?.reading, power.hasPower {
                    Text("Read \(read.readAt.formatted(date: .omitted, time: .standard))")
                }
            }
            .foregroundStyle(.secondary)
            .font(.caption)
        }
        .monospacedDigit()
        .padding(compact ? 12 : 16)
        .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(.primary.opacity(0.08), lineWidth: 0.75))
    }

    private var batteryInfo: String {
        var parts = [String]()
        if let percent = power.percent { parts.append("\(percent)%") }
        if let adapter = power.adapter { parts.append(String(localized: "\(adapter) W adapter")) }
        return parts.joined(separator: " · ")
    }

    private var status: String {
        if sample == nil, monitor?.stale == true { return String(localized: "Power data out of date") }
        guard power.hasPower else { return String(localized: "Power data unavailable on this Mac") }
        if power.external == false { return String(localized: "On Battery") }
        if let net = power.net {
            let value = watts(abs(net), estimated: power.estimatedNet)
            if net > 0 { return String(localized: "+\(value) W charging") }
            if net < 0 {
                return power.external == true ? String(localized: "\(value) W battery assist")
                                              : String(localized: "\(value) W discharging")
            }
            return String(localized: "Battery idle")
        }
        return power.external == true ? String(localized: "External power") : String(localized: "Battery flow unavailable")
    }

    private func watts(_ value: Double, estimated: Bool) -> String {
        (estimated ? "≈" : "") + value.formatted(.number.precision(.fractionLength(value < 100 ? 1 : 0)))
    }

    private func metric(_ title: LocalizedStringKey, icon: String, value: Double?, estimated: Bool, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 5) {
                Image(systemName: icon).foregroundStyle(value == nil ? .secondary : tint)
                Text(title).foregroundStyle(.secondary)
            }
            .font(.callout.weight(.medium))
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(verbatim: value.map { watts($0, estimated: estimated) } ?? "—")
                    .font(.system(size: compact ? 23 : 28, weight: .semibold, design: .rounded))
                Text(verbatim: "W").font(.callout).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
