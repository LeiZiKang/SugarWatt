import SwiftUI
import Charts
import KangChargeCore
import KangChargeUI

// MARK: - Apple Music-Style Track Row for Ports (No heavy colored blobs)

struct PortListRow: View {
    @EnvironmentObject private var store: ChargerStore
    @Environment(\.colorScheme) private var colorScheme
    var port: PortSnapshot
    var onSelect: () -> Void
    @State private var confirmOff = false
    @State private var hovering = false
    @State private var plugInPulse = false

    var body: some View {
        HStack(spacing: 14) {
            Button(action: onSelect) {
                HStack(spacing: 14) {
                    // Left icon tile: shows real USB-PD battery % ring when the connected device reports battery status
                    let batteryFraction = store.pd[port.index]?.batteryFraction
                    ZStack {
                        Circle()
                            .fill(KCStyle.surfaceTile(for: colorScheme).opacity(port.isCharging ? 1.0 : 0.65))
                        Circle()
                            .stroke(Color.primary.opacity(0.08), lineWidth: 2)
                        if let batteryFraction, port.isCharging {
                            Circle()
                                .trim(from: 0, to: batteryFraction)
                                .stroke(
                                    KCStyle.charging,
                                    style: StrokeStyle(lineWidth: 2.4, lineCap: .round)
                                )
                                .rotationEffect(.degrees(-90))
                        }
                        Image(systemName: DeviceSymbol.systemName(for: port))
                            .font(.system(size: 14, weight: .regular))
                            .foregroundStyle(port.isCharging ? .primary : .tertiary)
                    }
                    .frame(width: 40, height: 40)

                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text(port.deviceName ?? fallbackTitle)
                                .font(.body.weight(.medium))
                                .foregroundStyle(port.isCharging ? .primary : .secondary)
                                .lineLimit(1)
                            if port.deviceName != nil {
                                Text(KCFormat.portDisplayName(port))
                                    .font(.caption2.weight(.medium))
                                    .foregroundStyle(.tertiary)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 1.5)
                                    .background(Capsule().fill(Color.primary.opacity(0.05)))
                            }
                            if let batteryFraction, port.isCharging {
                                Text("\(Int((batteryFraction * 100).rounded()))%")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(KCStyle.charging)
                                    .monospacedDigit()
                            }
                        }

                        Text(subtitle)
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

                    // Style 2: Hardware LED 8-segment Power Pressure Meter + wattage / max capacity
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
                        PowerPressureMeter(
                            watts: port.isCharging ? port.power : 0,
                            maxWatts: port.maxPower
                        )
                    }
                    .frame(width: 96, alignment: .trailing)

                    Image(systemName: "chevron.right")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.quaternary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            // Show an honest switch when delivering power; show a clean Idle / Turn On control when unpowered
            if port.isCharging {
                KCSwitch(isOn: Binding(
                    get: { true },
                    set: { newValue in
                        if !newValue { confirmOff = true }
                    }
                ))
                .disabled(store.busy.contains("port-\(port.index)"))
                .accessibilityLabel(L("Cut power to \(KCFormat.portDisplayName(port))", "断开 \(KCFormat.portDisplayName(port)) 供电"))
            } else {
                Button {
                    store.setPort(port.index, on: true)
                } label: {
                    Text(hovering ? L("Wake", "通电") : L("Idle", "空闲"))
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(hovering ? .primary : .tertiary)
                        .frame(width: 36, height: 20)
                        .background(
                            Capsule().fill(hovering ? Color.primary.opacity(0.08) : Color.clear)
                        )
                }
                .buttonStyle(.plain)
                .disabled(store.busy.contains("port-\(port.index)"))
                .help(L("Send turn-on command to \(KCFormat.portDisplayName(port))", "向 \(KCFormat.portDisplayName(port)) 发送通电指令"))
            }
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
        .onHover { hovering = $0 }
        .onChange(of: port.isCharging) { oldValue, newValue in
            guard !oldValue, newValue else { return }
            withAnimation(.easeOut(duration: 0.22)) {
                plugInPulse = true
            }
            Task {
                try? await Task.sleep(for: .milliseconds(1200))
                withAnimation(.easeOut(duration: 0.45)) {
                    plugInPulse = false
                }
            }
        }
        .confirmationDialog(
            L("Turn off \(KCFormat.portDisplayName(port))?", "关闭 \(KCFormat.portDisplayName(port)) 口？"),
            isPresented: $confirmOff
        ) {
            Button(L("Turn Off", "关闭端口"), role: .destructive) {
                store.setPort(port.index, on: false)
            }
            Button(L("Cancel", "取消"), role: .cancel) {}
        } message: {
            Text(L(
                "\(port.deviceName ?? "The connected device") is drawing \(KCFormat.watts(port.power)) W and will lose power immediately.",
                "\(port.deviceName ?? "该端口设备")正在以 \(KCFormat.watts(port.power)) W 充电，关闭后将立即断电。"
            ))
        }
    }

    private var fallbackTitle: String {
        KCFormat.portDisplayName(port)
    }

    private var subtitle: String {
        guard port.isCharging else {
            return L("Idle · Up to \(Int(port.maxPower)) W", "空闲 · 最高 \(Int(port.maxPower)) W")
        }
        var parts: [String] = []
        if let tag = KCFormat.protocolTag(port.protocolName) { parts.append(tag) }
        if port.voltage > 0 { parts.append(KCFormat.volts(port.voltage)) }
        if port.current > 0 { parts.append(KCFormat.amps(port.current)) }
        if parts.isEmpty { parts.append(L("Ready · Up to \(Int(port.maxPower)) W", "就绪 · 最高 \(Int(port.maxPower)) W")) }
        return parts.joined(separator: " · ")
    }
}

/// Pure SwiftUI Apple-style switch that renders identically in live windows,
/// Xcode Previews, and offscreen ImageRenderer snapshots (no AppKit NSSwitch placeholder).
struct KCSwitch: View {
    @Binding var isOn: Bool
    var scale: CGFloat = 1.0
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        let width: CGFloat = 32 * scale
        let height: CGFloat = 18 * scale
        let knob: CGFloat = 14 * scale

        ZStack(alignment: isOn ? .trailing : .leading) {
            Capsule()
                .fill(isOn ? KCStyle.charging : Color.primary.opacity(0.15))
            Circle()
                .fill(Color.white)
                .frame(width: knob, height: knob)
                .shadow(color: .black.opacity(0.20), radius: 1.5, y: 0.75)
                .padding(2 * scale)
        }
        .frame(width: width, height: height)
        .opacity(isEnabled ? 1 : 0.45)
        .contentShape(Capsule())
        .onTapGesture {
            guard isEnabled else { return }
            withAnimation(.spring(response: 0.24, dampingFraction: 0.82)) {
                isOn.toggle()
            }
        }
        .accessibilityElement()
        .accessibilityValue(isOn ? "On" : "Off")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { if isEnabled { isOn.toggle() } }
    }
}

/// Compact badge used in MenuBarPanel.
struct PortBadgeCircle: View {
    var port: PortSnapshot
    var size: CGFloat = 24

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                .fill(Color.primary.opacity(port.isCharging ? 0.08 : 0.04))
            Image(systemName: DeviceSymbol.systemName(for: port))
                .font(.system(size: size * 0.48, weight: .medium))
                .foregroundStyle(port.isCharging ? KCStyle.charging : .secondary)
        }
        .frame(width: size, height: size)
    }
}
