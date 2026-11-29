import SwiftUI
import WidgetKit
import KangChargeCore
import KangChargeUI

// MARK: - macOS Large Widget Redesign Preview (Device Ring + Battery % + Industrial LED Matrix)

/// Interactive Light/Dark comparison of the current macOS LargePowerWidget vs the redesigned
/// version featuring:
/// 1. Device-aware circular icon badge with USB-PD battery % progress ring (falls back cleanly
///    to port badge when idle or non-PD).
/// 2. Session charged energy (+Wh) & battery % readout inline.
/// 3. Industrial LED dot-matrix PowerPressureMeter on every port row.
private struct LargeWidgetRedesignPlayground: View {
    @State private var dark = true

    /// Simulated USB-PD battery percentages by port index (matches real PDStatus.batteryFraction).
    private let demoBatteryByPort: [Int: Double] = [
        2: 0.74, // C1: MacBook Pro 74%
        3: 0.42, // C2: iPhone 16 Pro 42%
        5: 0.88, // C4: iPad Air 88%
    ]

    private var demoEntry: ChargerEntry {
        ChargerEntry(
            date: .now,
            snapshot: KCDemo.snapshot(),
            energySummary: KCDemo.energySummary(weeks: 26),
            isStale: false
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("macOS Large Widget · Before vs Redesign")
                        .font(.title3.weight(.semibold))
                    Text("Left: current flat port circles. Right: device icon + USB-PD battery ring + session Wh + industrial LED pressure matrix.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button(dark ? "Light Mode" : "Dark Mode") { dark.toggle() }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
            }

            HStack(alignment: .top, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Current")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    LargePowerWidget(entry: demoEntry)
                        .padding(16)
                        .frame(width: 364, height: 360)
                        .background(WidgetSurfaceBackground())
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .shadow(color: .black.opacity(dark ? 0.32 : 0.12), radius: 12, y: 4)
                }

                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 6) {
                        Text("Redesign")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(KCStyle.accent)
                        Text("Device Ring + LED Matrix")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    RedesignedLargePowerWidget(
                        entry: demoEntry,
                        batteryByPort: demoBatteryByPort
                    )
                    .padding(16)
                    .frame(width: 364, height: 360)
                    .background(WidgetSurfaceBackground())
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .shadow(color: .black.opacity(dark ? 0.32 : 0.12), radius: 12, y: 4)
                }
            }
        }
        .padding(24)
        .background(Color(nsColor: .windowBackgroundColor))
        .preferredColorScheme(dark ? .dark : .light)
    }
}

private struct RedesignedLargePowerWidget: View {
    var entry: ChargerEntry
    var batteryByPort: [Int: Double] = [:]
    @Environment(\.colorScheme) private var colorScheme

    private var snapshot: ChargerSnapshot { entry.snapshot }

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            // Header
            HStack {
                HStack(spacing: 5) {
                    Image(systemName: "bolt.fill")
                        .foregroundStyle(KCStyle.accent)
                        .widgetAccentable()
                    Text(snapshot.deviceName)
                        .lineLimit(1)
                }
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)

                Spacer()

                if entry.isStale {
                    Text(snapshot.fetchedAt, style: .relative)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                } else {
                    Text(Locale.kcPrefersChinese ? "在线" : "Live")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(KCStyle.charging)
                }

                Image(systemName: "arrow.clockwise")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            // Hero total wattage + sparkline
            HStack(alignment: .bottom, spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Text(KCFormat.watts(snapshot.totalPower))
                            .font(.system(size: 34, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .lineLimit(1)
                            .widgetAccentable()
                        Text("W")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                    Text(
                        Locale.kcPrefersChinese
                            ? "\(snapshot.chargingCount) 口充电 · 今日 \(KCFormat.energy(wattHours: entry.energySummary.todayWattHours))"
                            : "\(snapshot.chargingCount) charging · Today \(KCFormat.energy(wattHours: entry.energySummary.todayWattHours))"
                    )
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                }
                Spacer(minLength: 4)
                WidgetSparkline(points: snapshot.history.map(\.watts), color: KCStyle.accent)
                    .frame(width: 118, height: 34)
            }

            Divider()

            // 5-Port list with device-aware battery ring + industrial LED pressure matrix
            VStack(spacing: 0) {
                ForEach(snapshot.ports) { port in
                    let battery = port.isCharging ? batteryByPort[port.index] : nil
                    HStack(spacing: 9) {
                        // Circular device icon + USB-PD battery progress ring
                        ZStack {
                            Circle()
                                .fill(
                                    port.isCharging
                                        ? KCStyle.surfaceTile(for: colorScheme)
                                        : Color.primary.opacity(0.05)
                                )
                            Circle()
                                .stroke(
                                    port.isCharging ? Color.primary.opacity(0.12) : Color.primary.opacity(0.06),
                                    lineWidth: 2
                                )
                            if let battery {
                                Circle()
                                    .trim(from: 0, to: battery)
                                    .stroke(
                                        KCStyle.charging,
                                        style: StrokeStyle(lineWidth: 2.3, lineCap: .round)
                                    )
                                    .rotationEffect(.degrees(-90))
                            } else if port.isCharging {
                                // Subtle full ring for charging devices without USB-PD battery telemetry
                                Circle()
                                    .stroke(KCStyle.charging.opacity(0.65), lineWidth: 2)
                            }

                            if port.isCharging {
                                Image(systemName: DeviceSymbol.systemName(for: port))
                                    .font(.system(size: 11.5, weight: .medium))
                                    .foregroundStyle(.primary)
                            } else {
                                Text(KCFormat.portBadgeName(port))
                                    .font(.system(size: 9.5, weight: .semibold))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .frame(width: 30, height: 30)

                        // Title + compact port pill + battery % + session charged energy
                        VStack(alignment: .leading, spacing: 1.5) {
                            HStack(spacing: 4) {
                                Text(port.deviceName ?? (port.enabled ? (KCFormat.protocolTag(port.protocolName) ?? (Locale.kcPrefersChinese ? "待机" : "Idle")) : (Locale.kcPrefersChinese ? "已关闭" : "Off")))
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
                                    Text("+\(KCFormat.energy(mWh: mwh))")
                                        .foregroundStyle(.secondary)
                                } else if let proto = KCFormat.protocolTag(port.protocolName), port.isCharging {
                                    Text(proto)
                                        .foregroundStyle(.secondary)
                                } else {
                                    Text(port.enabled ? (Locale.kcPrefersChinese ? "待机中" : "Standby") : (Locale.kcPrefersChinese ? "已关闭" : "Off"))
                                        .foregroundStyle(.tertiary)
                                }
                            }
                            .font(.system(size: 9.5))
                            .monospacedDigit()
                            .lineLimit(1)
                        }

                        Spacer(minLength: 4)

                        // Wattage + Industrial LED Dot-Matrix Power Pressure Meter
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

                        WidgetSwitchPill(isOn: port.enabled)
                    }
                    .padding(.vertical, 4.5)

                    if port.index != snapshot.ports.last?.index {
                        Divider().padding(.leading, 39)
                    }
                }
            }
        }
    }
}

#Preview("Large Widget · Device Ring + LED Matrix") {
    LargeWidgetRedesignPlayground()
}
