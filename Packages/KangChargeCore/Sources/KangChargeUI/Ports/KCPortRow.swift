import SwiftUI
import KangChargeCore

/// Visual density of a `KCPortRow`.
public enum KCPortRowVariant: Sendable {
    /// macOS Overview track row: 40pt battery-ring icon, protocol subtitle, temperature, 8-seg LED meter, power control.
    case mac
    /// iPhone / iPad list row: 36pt ring with port badge, V·A subtitle, 6-seg LED meter, chevron.
    case phone
    /// WidgetKit Large row: 30pt ring, battery % / session Wh, compact LED meter, trailing intent accessory.
    case widget
}

/// One port row for every surface. Interaction (select / power) is injected so the row stays platform-neutral.
public struct KCPortRow<Accessory: View>: View {
    public let port: PortSnapshot
    public let variant: KCPortRowVariant
    public var batteryFraction: Double?
    public var isBusy: Bool
    public var animatedMeter: Bool
    public var onSelect: (() -> Void)?
    /// When set (`.mac`), the row shows a switch / Wake control and confirms before cutting power.
    public var onSetPower: ((Bool) -> Void)?
    private let accessory: Accessory

    @Environment(\.colorScheme) private var colorScheme
    @State private var hovering = false
    @State private var plugInPulse = false
    @State private var confirmOff = false

    public init(
        port: PortSnapshot,
        variant: KCPortRowVariant,
        batteryFraction: Double? = nil,
        isBusy: Bool = false,
        animatedMeter: Bool = false,
        onSelect: (() -> Void)? = nil,
        onSetPower: ((Bool) -> Void)? = nil,
        @ViewBuilder accessory: () -> Accessory
    ) {
        self.port = port
        self.variant = variant
        self.batteryFraction = batteryFraction
        self.isBusy = isBusy
        self.animatedMeter = animatedMeter
        self.onSelect = onSelect
        self.onSetPower = onSetPower
        self.accessory = accessory()
    }

    private var battery: Double? { port.isCharging ? batteryFraction : nil }

    public var body: some View {
        switch variant {
        case .mac: macRow
        case .phone: phoneRow
        case .widget: widgetRow
        }
    }

    // MARK: - Shared pieces

    private func ringIcon(size: CGFloat, ringWidth: CGFloat, fill: Color) -> some View {
        ZStack {
            Circle().fill(fill)
            Circle().stroke(Color.primary.opacity(0.08), lineWidth: ringWidth - 0.4)
            if let battery {
                Circle()
                    .trim(from: 0, to: battery)
                    .stroke(KCStyle.charging, style: StrokeStyle(lineWidth: ringWidth, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
        }
        .frame(width: size, height: size)
    }

    private var batteryText: some View {
        Group {
            if let battery {
                Text("\(Int((battery * 100).rounded()))%")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(KCStyle.charging)
                    .monospacedDigit()
            }
        }
    }

    private var portTag: some View {
        Text(KCFormat.portDisplayName(port))
            .font(.caption2.weight(.medium))
            .foregroundStyle(.tertiary)
            .padding(.horizontal, 5)
            .padding(.vertical, 1.5)
            .background(Capsule().fill(Color.primary.opacity(0.05)))
    }

    // MARK: - .mac

    private var macSubtitle: String {
        guard port.isCharging else {
            return String(localized: "Idle · Up to \(Int(port.maxPower)) W", bundle: .module)
        }
        var parts: [String] = []
        if let tag = KCFormat.protocolTag(port.protocolName) { parts.append(tag) }
        if port.voltage > 0 { parts.append(KCFormat.volts(port.voltage)) }
        if port.current > 0 { parts.append(KCFormat.amps(port.current)) }
        if parts.isEmpty { parts.append(String(localized: "Ready · Up to \(Int(port.maxPower)) W", bundle: .module)) }
        return parts.joined(separator: " · ")
    }

    private var macRow: some View {
        HStack(spacing: 14) {
            Button { onSelect?() } label: {
                HStack(spacing: 14) {
                    ZStack {
                        ringIcon(size: 40, ringWidth: 2.4, fill: KCStyle.surfaceTile(for: colorScheme).opacity(port.isCharging ? 1.0 : 0.65))
                        Image(systemName: KCDeviceSymbol.systemName(for: port, style: .hardware))
                            .font(.system(size: 14, weight: .regular))
                            .foregroundStyle(port.isCharging ? .primary : .tertiary)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text(port.deviceName ?? KCFormat.portDisplayName(port))
                                .font(.body.weight(.medium))
                                .foregroundStyle(port.isCharging ? .primary : .secondary)
                                .lineLimit(1)
                            if port.deviceName != nil { portTag }
                            batteryText
                        }
                        Text(macSubtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                            .lineLimit(1)
                    }

                    Spacer(minLength: 8)

                    if let tempLabel = PortTemperature.localizedLabel(port.temperature), port.isCharging {
                        HStack(spacing: 4) {
                            Circle()
                                .fill(KCStyle.temperatureColor(port.temperature))
                                .frame(width: 5, height: 5)
                            Text(tempLabel)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }

                    VStack(alignment: .trailing, spacing: 4) {
                        HStack(alignment: .firstTextBaseline, spacing: 3) {
                            Text(port.isCharging ? "\(KCFormat.watts(port.power)) W" : "—")
                                .font(.body.weight(.medium))
                                .monospacedDigit()
                                .foregroundStyle(port.isCharging ? .primary : .tertiary)
                            if port.isCharging, port.maxPower > 0 {
                                Text("/ \(Int(port.maxPower))W")
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                                    .monospacedDigit()
                            }
                        }
                        PowerPressureMeter(watts: port.isCharging ? port.power : 0, maxWatts: port.maxPower, animated: animatedMeter)
                    }
                    .frame(width: 96, alignment: .trailing)

                    if onSelect != nil {
                        Image(systemName: "chevron.right")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.quaternary)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if let onSetPower {
                macPowerControl(onSetPower)
            }
            accessory
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 10)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(plugInPulse ? KCStyle.charging.opacity(colorScheme == .dark ? 0.14 : 0.10) : (hovering ? Color.primary.opacity(0.045) : .clear))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(plugInPulse ? KCStyle.charging.opacity(0.55) : .clear, lineWidth: 1.2)
        )
        .kcOnHover { hovering = $0 }
        .onChange(of: port.isCharging) { oldValue, newValue in
            guard !oldValue, newValue else { return }
            withAnimation(.easeOut(duration: 0.22)) { plugInPulse = true }
            Task {
                try? await Task.sleep(for: .milliseconds(1200))
                withAnimation(.easeOut(duration: 0.45)) { plugInPulse = false }
            }
        }
    }

    @ViewBuilder
    private func macPowerControl(_ setPower: @escaping (Bool) -> Void) -> some View {
        let name = KCFormat.portDisplayName(port)
        Group {
            if port.isCharging {
                PortSwitch(isOn: Binding(get: { true }, set: { if !$0 { confirmOff = true } }))
                    .disabled(isBusy)
                    .accessibilityLabel(String(localized: "Cut power to \(name)", bundle: .module))
            } else {
                Button { setPower(true) } label: {
                    Text(hovering ? String(localized: "Wake", bundle: .module) : String(localized: "Idle", bundle: .module))
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(hovering ? .primary : .tertiary)
                        .frame(width: 36, height: 20)
                        .background(Capsule().fill(hovering ? Color.primary.opacity(0.08) : Color.clear))
                }
                .buttonStyle(.plain)
                .disabled(isBusy)
                .help(String(localized: "Send turn-on command to \(name)", bundle: .module))
            }
        }
        .confirmationDialog(String(localized: "Turn off \(name)?", bundle: .module), isPresented: $confirmOff) {
            Button(String(localized: "Turn Off", bundle: .module), role: .destructive) { setPower(false) }
            Button(String(localized: "Cancel", bundle: .module), role: .cancel) {}
        } message: {
            Text(String(localized: "\(port.deviceName ?? String(localized: "The connected device", bundle: .module)) is drawing \(KCFormat.watts(port.power)) W and will lose power immediately.", bundle: .module))
        }
    }

    // MARK: - .phone

    private var phoneRow: some View {
        Button { onSelect?() } label: {
            HStack(spacing: 10) {
                ZStack {
                    ringIcon(size: 36, ringWidth: 2.2, fill: KCStyle.surfaceTile(for: colorScheme).opacity(port.isCharging ? 1.0 : 0.65))
                    Image(systemName: KCDeviceSymbol.systemName(for: port))
                        .font(.system(size: 13.5, weight: .regular))
                        .foregroundStyle(port.isCharging ? .primary : .tertiary)
                }

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 5) {
                        Text(port.deviceName ?? KCFormat.portDisplayName(port))
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(port.isCharging ? .primary : .secondary)
                            .lineLimit(1)
                        if port.deviceName != nil { portTag }
                        batteryText
                    }
                    Text(port.isCharging
                         ? "\(KCFormat.volts(port.voltage)) · \(KCFormat.amps(port.current))"
                         : String(localized: "Idle · Up to \(Int(port.maxPower)) W", bundle: .module))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                Spacer(minLength: 4)
                VStack(alignment: .trailing, spacing: 3) {
                    Text(port.isCharging ? "\(KCFormat.watts(port.power)) W" : (port.enabled ? String(localized: "Idle", bundle: .module) : String(localized: "Off", bundle: .module)))
                        .font(.subheadline.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(port.isCharging ? .primary : .tertiary)
                    PowerPressureMeter(
                        watts: port.isCharging ? port.power : 0,
                        maxWatts: port.maxPower,
                        segments: 6,
                        segmentWidth: 5.5,
                        segmentHeight: 5.5,
                        animated: animatedMeter
                    )
                }
                accessory
                if onSelect != nil {
                    Image(systemName: "chevron.right")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.quaternary)
                        .padding(.leading, 2)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - .widget

    private var widgetTitle: String {
        if let name = port.deviceName { return name }
        if !port.enabled { return KCFormat.portDisplayName(port) }
        return KCFormat.protocolTag(port.protocolName) ?? String(localized: "Idle", bundle: .module)
    }

    private var widgetRow: some View {
        HStack(spacing: 9) {
            ZStack {
                Circle()
                    .fill(port.isCharging ? KCStyle.surfaceTile(for: colorScheme) : Color.primary.opacity(0.05))
                Circle()
                    .stroke(port.isCharging ? Color.primary.opacity(0.12) : Color.primary.opacity(0.06), lineWidth: 2)
                if let battery {
                    Circle()
                        .trim(from: 0, to: battery)
                        .stroke(KCStyle.charging, style: StrokeStyle(lineWidth: 2.3, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                } else if port.isCharging {
                    Circle().stroke(KCStyle.charging.opacity(0.65), lineWidth: 2)
                }
                if port.isCharging {
                    Image(systemName: KCDeviceSymbol.systemName(for: port))
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(.primary)
                } else {
                    Text(KCFormat.portBadgeName(port))
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 30, height: 30)

            VStack(alignment: .leading, spacing: 1.5) {
                HStack(spacing: 4) {
                    Text(widgetTitle)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(port.enabled ? .primary : .secondary)
                        .lineLimit(1)
                    if port.isCharging {
                        Text(KCFormat.portBadgeName(port))
                            .font(.system(size: 8.5, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 1)
                            .background(Capsule().fill(Color.primary.opacity(0.07)))
                    }
                }
                HStack(spacing: 4) {
                    if let battery {
                        Text("\(Int((battery * 100).rounded()))%")
                            .foregroundStyle(KCStyle.charging)
                            .fontWeight(.semibold)
                        Text("·").foregroundStyle(.tertiary)
                    }
                    if let mwh = port.sessionChargeMwh, mwh >= 10, port.isCharging {
                        Text("+\(KCFormat.energy(mWh: mwh))").foregroundStyle(.secondary)
                    } else if let proto = KCFormat.protocolTag(port.protocolName), port.isCharging {
                        Text(proto).foregroundStyle(.secondary)
                    } else {
                        Text(port.enabled ? String(localized: "Standby", bundle: .module) : String(localized: "Off", bundle: .module))
                            .foregroundStyle(.tertiary)
                    }
                }
                .font(.system(size: 9.5))
                .monospacedDigit()
                .lineLimit(1)
            }

            Spacer(minLength: 4)

            VStack(alignment: .trailing, spacing: 3) {
                Text(port.enabled ? "\(KCFormat.watts(port.power)) W" : "—")
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(port.isCharging ? .primary : .secondary)
                PowerPressureMeter(
                    watts: port.isCharging ? port.power : 0,
                    maxWatts: port.maxPower,
                    segments: 6,
                    segmentWidth: 5,
                    segmentHeight: 4,
                    animated: false
                )
            }

            accessory
        }
        .padding(.vertical, 4.5)
    }
}

public extension KCPortRow where Accessory == EmptyView {
    init(
        port: PortSnapshot,
        variant: KCPortRowVariant,
        batteryFraction: Double? = nil,
        isBusy: Bool = false,
        animatedMeter: Bool = false,
        onSelect: (() -> Void)? = nil,
        onSetPower: ((Bool) -> Void)? = nil
    ) {
        self.init(
            port: port, variant: variant, batteryFraction: batteryFraction, isBusy: isBusy,
            animatedMeter: animatedMeter, onSelect: onSelect, onSetPower: onSetPower
        ) { EmptyView() }
    }
}

/// Compact rounded device badge (menu bar, compact lists).
public struct KCPortBadge: View {
    public var port: PortSnapshot
    public var size: CGFloat

    public init(port: PortSnapshot, size: CGFloat = 24) {
        self.port = port
        self.size = size
    }

    public var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .fill(Color.primary.opacity(port.isCharging ? 0.08 : 0.04))
            Image(systemName: KCDeviceSymbol.systemName(for: port, style: .hardware))
                .font(.system(size: size * 0.48, weight: .medium))
                .foregroundStyle(port.isCharging ? KCStyle.charging : .secondary)
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Previews

#Preview("KCPortRow · mac / phone / widget") {
    let snapshot = KCDemo.snapshot()
    let battery = KCDemo.samplePDStatus().compactMapValues(\.batteryFraction)
    return ScrollView {
        VStack(alignment: .leading, spacing: 18) {
            Text("variant: .mac").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            VStack(spacing: 2) {
                ForEach(snapshot.ports) { port in
                    KCPortRow(port: port, variant: .mac, batteryFraction: battery[port.index], onSelect: {}, onSetPower: { _ in })
                }
            }
            Divider()
            Text("variant: .phone").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            VStack(spacing: 10) {
                ForEach(snapshot.ports) { port in
                    KCPortRow(port: port, variant: .phone, batteryFraction: battery[port.index], onSelect: {})
                }
            }
            .frame(width: 360)
            Divider()
            Text("variant: .widget").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
            VStack(spacing: 0) {
                ForEach(snapshot.ports) { port in
                    KCPortRow(port: port, variant: .widget, batteryFraction: battery[port.index]) {
                        PortSwitch(isOn: port.enabled)
                    }
                }
            }
            .frame(width: 330)
            HStack(spacing: 8) {
                ForEach(snapshot.ports) { KCPortBadge(port: $0) }
            }
        }
        .padding(24)
    }
    .frame(width: 760, height: 900)
}
