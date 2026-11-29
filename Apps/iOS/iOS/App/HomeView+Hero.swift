import SwiftUI
import Charts
import KangChargeCore
import KangChargeUI

extension HomeView {
    func hero(_ snapshot: ChargerSnapshot) -> some View {
        let fraction = snapshot.maxPower > 0 ? min(max(snapshot.totalPower / snapshot.maxPower, 0), 1) : 0
        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 14) {
                ZStack {
                    Circle()
                        .stroke(Color.primary.opacity(0.08), lineWidth: 6)
                    Circle()
                        .trim(from: 0, to: fraction)
                        .stroke(KCStyle.accent, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .animation(.easeInOut(duration: 0.35), value: fraction)
                    VStack(spacing: 0) {
                        Text("\(Int((fraction * 100).rounded()))%")
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                        Text("\(Int(snapshot.maxPower))W")
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(.tertiary)
                            .monospacedDigit()
                    }
                }
                .frame(width: 64, height: 64)

                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(KCFormat.watts(snapshot.totalPower))
                            .font(.system(size: 46, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .contentTransition(.numericText(value: snapshot.totalPower))
                            .minimumScaleFactor(0.6)
                            .lineLimit(1)
                        Text("W")
                            .font(.title3.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)

                    Text("\(snapshot.chargingCount) charging · \(KCFormat.watts(max(snapshot.maxPower - snapshot.totalPower, 0))) W free")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }

                Spacer(minLength: 4)

                VStack(alignment: .trailing, spacing: 4) {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(model.isOnline ? KCStyle.charging : Color.secondary)
                            .frame(width: 6, height: 6)
                        if model.isOnline {
                            Text("Live")
                        } else {
                            Text(snapshot.fetchedAt, style: .relative)
                        }
                    }
                    .font(.caption.weight(.medium))
                    .foregroundStyle(model.isOnline ? KCStyle.charging : .secondary)

                    if ChargerSource.isDemo {
                        Text("Sample")
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2.5)
                            .background(.quaternary, in: Capsule())
                    }
                }
            }

            if snapshot.history.count >= 2 {
                Chart(Array(snapshot.history.suffix(60)), id: \.date) { point in
                    AreaMark(x: .value("Time", point.date), y: .value("Power", point.watts))
                        .interpolationMethod(.catmullRom)
                        .foregroundStyle(
                            LinearGradient(
                                colors: [KCStyle.accent.opacity(0.24), KCStyle.accent.opacity(0.01)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                    LineMark(x: .value("Time", point.date), y: .value("Power", point.watts))
                        .interpolationMethod(.catmullRom)
                        .foregroundStyle(KCStyle.accent)
                        .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round))
                }
                .chartXAxis(.hidden)
                .chartYAxis(.hidden)
                .frame(height: 64)
                .accessibilityLabel("Recent power history")
            }
        }
        .padding(.vertical, 6)
    }

    func portRow(_ port: PortSnapshot) -> some View {
        let batteryFraction = model.pdStatus[port.index]?.batteryFraction
        return HStack(spacing: 12) {
            Button { detail = port } label: {
                HStack(spacing: 11) {
                    ZStack {
                        Circle()
                            .fill(Color.primary.opacity(port.isCharging ? 0.06 : 0.04))
                        Circle()
                            .stroke(Color.primary.opacity(0.08), lineWidth: 2)
                        if let batteryFraction, port.isCharging {
                            Circle()
                                .trim(from: 0, to: batteryFraction)
                                .stroke(KCStyle.charging, style: StrokeStyle(lineWidth: 2.3, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                        }
                        Text(KCFormat.portBadgeName(port))
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .foregroundStyle(port.isCharging ? .primary : .tertiary)
                    }
                    .frame(width: 36, height: 36)

                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 5) {
                            Text(port.deviceName ?? KCFormat.portDisplayName(port))
                                .font(.body.weight(.medium))
                                .foregroundStyle(port.isCharging ? .primary : .secondary)
                                .lineLimit(1)
                            if let batteryFraction, port.isCharging {
                                Text("\(Int((batteryFraction * 100).rounded()))%")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(KCStyle.charging)
                                    .monospacedDigit()
                            }
                        }
                        if port.isCharging {
                            Text(portSubtitle(port))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                                .lineLimit(1)
                        } else {
                            Text("Idle · Up to \(Int(port.maxPower)) W")
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                                .monospacedDigit()
                        }
                    }

                    Spacer(minLength: 4)

                    VStack(alignment: .trailing, spacing: 4) {
                        Text(port.isCharging ? "\(KCFormat.watts(port.power)) W" : (port.enabled ? "Idle" : "Off"))
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(port.isCharging ? .primary : .tertiary)
                        PowerPressureMeter(
                            watts: port.isCharging ? port.power : 0,
                            maxWatts: port.maxPower,
                            segments: 6,
                            segmentWidth: 6,
                            segmentHeight: 6
                        )
                    }

                    Image(systemName: "chevron.right")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.quaternary)
                        .padding(.leading, 2)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 4)
    }

    func portSubtitle(_ port: PortSnapshot) -> String {
        [
            KCFormat.protocolTag(port.protocolName),
            port.voltage > 0 ? KCFormat.volts(port.voltage) : nil,
            port.current > 0 ? KCFormat.amps(port.current) : nil
        ].compactMap { $0 }.joined(separator: " · ")
    }
}
