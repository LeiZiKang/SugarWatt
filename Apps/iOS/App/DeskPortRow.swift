import SwiftUI
import Charts
import UIKit
import KangChargeCore
import KangChargeUI

struct DeskPortRow: View {
    let port: PortSnapshot
    let batteryFraction: Double?
    let cardBg: Color
    let borderStroke: Color
    let onInspect: () -> Void
    let onToggle: (Bool) -> Void
    let disabled: Bool

    var body: some View {
        HStack(spacing: 10) {
            Button(action: onInspect) {
                HStack(spacing: 10) {
                    ZStack {
                        Circle()
                            .fill(Color.primary.opacity(port.isCharging ? 0.08 : 0.04))
                        Circle()
                            .stroke(Color.primary.opacity(0.10), lineWidth: 1.8)
                        if let batteryFraction, port.isCharging {
                            Circle()
                                .trim(from: 0, to: batteryFraction)
                                .stroke(KCStyle.charging, style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                        }
                        Image(systemName: KCDeviceSymbol.systemName(for: port))
                            .font(.system(size: 13.5, weight: .regular))
                            .foregroundStyle(port.isCharging ? .primary : .tertiary)
                    }
                    .frame(width: 34, height: 34)

                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 5) {
                            Text(port.deviceName ?? KCFormat.portDisplayName(port))
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(port.isCharging ? .primary : .secondary)
                                .lineLimit(1)
                            if port.deviceName != nil {
                                Text(KCFormat.portDisplayName(port))
                                    .font(.system(size: 10, weight: .medium))
                                    .foregroundStyle(.tertiary)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 1)
                                    .background(Capsule().fill(Color.primary.opacity(0.06)))
                            }
                            if let batteryFraction, port.isCharging {
                                Text("\(Int((batteryFraction * 100).rounded()))%")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(KCStyle.charging)
                                    .monospacedDigit()
                            } else if let tag = KCFormat.protocolTag(port.protocolName), port.isCharging {
                                Text(tag)
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(KCStyle.accent)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 1.5)
                                    .background(KCStyle.accent.opacity(0.14), in: Capsule())
                            }
                        }

                        if port.isCharging {
                            HStack(spacing: 6) {
                                Text("\(KCFormat.volts(port.voltage)) · \(KCFormat.amps(port.current))")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .monospacedDigit()
                                if let temp = PortTemperature.localizedLabel(port.temperature) {
                                    HStack(spacing: 3) {
                                        Circle()
                                            .fill(KCStyle.temperatureColor(port.temperature))
                                            .frame(width: 5, height: 5)
                                        Text(temp)
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }
                        } else {
                            Text("Idle · Up to \(Int(port.maxPower)) W")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                    }

                    Spacer(minLength: 4)

                    VStack(alignment: .trailing, spacing: 3) {
                        Text(port.isCharging ? "\(KCFormat.watts(port.power)) W" : "—")
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(port.isCharging ? .primary : .tertiary)
                        PowerPressureMeter(
                            watts: port.isCharging ? port.power : 0,
                            maxWatts: port.maxPower,
                            segments: 6,
                            segmentWidth: 5.5,
                            segmentHeight: 5.5,
                            animated: ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] != "1"
                        )
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if port.isCharging {
                Toggle("", isOn: Binding(get: { true }, set: { onToggle($0) }))
                    .labelsHidden()
                    .tint(KCStyle.charging)
                    .fixedSize()
                    .disabled(disabled)
            } else {
                Button("Idle") { onToggle(true) }
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.tertiary)
                    .buttonStyle(.plain)
                    .frame(width: 44, alignment: .trailing)
                    .disabled(disabled)
            }
        }
        .padding(.horizontal, 12)
        .frame(maxHeight: .infinity)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(cardBg))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(borderStroke, lineWidth: 0.75))
    }
}
