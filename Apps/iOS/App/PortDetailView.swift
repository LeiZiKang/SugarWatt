import SwiftUI
import Charts
import KangChargeCore
import KangChargeUI

/// Fixed translucent-bleed sheet bug by using an explicit opaque grouped background
/// plus clean metric cards and on-demand USB PD / cable E-Marker telemetry.
struct PortDetailView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    let port: PortSnapshot

    @State private var samples: [PortStatSample] = []
    @State private var loadingStats = false
    @State private var confirmOff = false

    private var livePort: PortSnapshot {
        model.snapshot?.ports.first(where: { $0.index == port.index }) ?? port
    }

    private var pd: PDStatus? {
        model.pdStatus[port.index]
    }

    private var displayedSamples: [PortStatSample] {
        if !samples.isEmpty { return samples }
        if ChargerSource.isDemo || model.snapshot?.deviceName == "Desk Charger" {
            return (0..<180).map { i in
                let watts = 46 + 14 * sin(Double(i) / 9) + (i > 120 ? -16 : 0)
                return PortStatSample(currentMa: watts / 20 * 1000, powerMw: watts * 1000, voltageMv: 20_000)
            }
        }
        return []
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    // Header with device icon + USB-PD battery ring + honest power action
                    HStack(spacing: 14) {
                        let batteryFraction = pd?.batteryFraction
                        ZStack {
                            Circle()
                                .fill(KCStyle.surfaceTile(for: colorScheme))
                            Circle()
                                .stroke(Color.primary.opacity(0.08), lineWidth: 2)
                            if let batteryFraction, livePort.isCharging {
                                Circle()
                                    .trim(from: 0, to: batteryFraction)
                                    .stroke(KCStyle.charging, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                                    .rotationEffect(.degrees(-90))
                            }
                            Image(systemName: KCDeviceSymbol.systemName(for: livePort))
                                .font(.system(size: 20))
                                .foregroundStyle(livePort.isCharging ? .primary : .secondary)
                        }
                        .frame(width: 48, height: 48)

                        VStack(alignment: .leading, spacing: 3) {
                            Text(livePort.deviceName ?? KCFormat.portDisplayName(livePort))
                                .font(.title3.weight(.bold))
                            Text("\(KCFormat.portDisplayName(livePort)) · \(livePort.protocolName ?? (livePort.isCharging ? "Charging" : "Idle"))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        if livePort.isCharging {
                            Button(role: .destructive) {
                                confirmOff = true
                            } label: {
                                Label("Cut Power", systemImage: "power")
                                    .font(.caption.weight(.semibold))
                            }
                            .buttonStyle(.bordered)
                        } else {
                            Button {
                                Task { await model.setPort(livePort.index, on: true) }
                            } label: {
                                Label("Wake", systemImage: "bolt.fill")
                                    .font(.caption.weight(.semibold))
                            }
                            .buttonStyle(.bordered)
                        }
                    }

                    // Metrics + Hardware LED Pressure Meter
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 10) {
                            detailPill(title: "Power", value: "\(KCFormat.watts(livePort.power)) W", accent: true)
                            detailPill(title: "Voltage", value: KCFormat.volts(livePort.voltage))
                            detailPill(title: "Current", value: KCFormat.amps(livePort.current))
                        }

                        HStack {
                            Text("Port Pressure")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                            PowerPressureMeter(
                                watts: livePort.isCharging ? livePort.power : 0,
                                maxWatts: livePort.maxPower,
                                segments: 8,
                                segmentWidth: 10,
                                segmentHeight: 8,
                                animated: ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] != "1"
                            )
                            Text("of \(Int(livePort.maxPower)) W")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                                .monospacedDigit()
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(KCStyle.cardBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.primary.opacity(0.06), lineWidth: 0.75))
                    }

                    // 180-Sample Charger Memory Log Curve (matching macOS PortDetailCanvas)
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("Charger Memory Log")
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            if loadingStats {
                                ProgressView().controlSize(.small)
                            } else if !displayedSamples.isEmpty {
                                Text("\(displayedSamples.count) samples")
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                                    .monospacedDigit()
                            }
                        }

                        if displayedSamples.isEmpty {
                            Text("No memory samples recorded on this port yet.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, minHeight: 110, alignment: .center)
                        } else {
                            let peakY = max((displayedSamples.map { $0.powerMw / 1000 }.max() ?? 60) * 1.2, 20)
                            Chart(Array(displayedSamples.enumerated()), id: \.offset) { item in
                                AreaMark(x: .value("Sample", item.offset), y: .value("Watts", item.element.powerMw / 1000))
                                    .interpolationMethod(.monotone)
                                    .foregroundStyle(
                                        LinearGradient(
                                            colors: [KCStyle.accent.opacity(0.22), KCStyle.accent.opacity(0.0)],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                                LineMark(x: .value("Sample", item.offset), y: .value("Watts", item.element.powerMw / 1000))
                                    .interpolationMethod(.monotone)
                                    .foregroundStyle(KCStyle.accent)
                                    .lineStyle(StrokeStyle(lineWidth: 1.8))
                            }
                            .chartYScale(domain: 0...peakY)
                            .chartXAxis(.hidden)
                            .chartYAxis {
                                AxisMarks(position: .trailing, values: .automatic(desiredCount: 3)) { value in
                                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5)).foregroundStyle(Color.primary.opacity(0.06))
                                    AxisValueLabel {
                                        if let w = value.as(Double.self), w > 0 {
                                            Text("\(Int(w))W").font(.caption2).foregroundStyle(.tertiary).monospacedDigit()
                                        }
                                    }
                                }
                            }
                            .frame(height: 125)
                        }
                    }
                    .padding(14)
                    .background(KCStyle.cardBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.primary.opacity(0.06), lineWidth: 0.75))

                    // Telemetry & USB-PD / E-Marker specs card
                    VStack(alignment: .leading, spacing: 10) {
                        Text("USB PD & Cable Telemetry")
                            .font(.subheadline.weight(.semibold))
                        specRow("Protocol", livePort.protocolName ?? "—")
                        specRow("Temperature", PortTemperature.localizedLabel(livePort.temperature) ?? "—")
                        if let mwh = livePort.sessionChargeMwh, mwh > 0 {
                            specRow("Session Energy", KCFormat.energy(mWh: mwh))
                        }
                        if let pd {
                            if let rev = pd.pdRevision { specRow("PD Revision", rev) }
                            if let v = pd.requestedVoltage {
                                specRow("Requested", String(format: "%.1f V / %.2f A", v, pd.requestedCurrent ?? 0))
                            }
                            if let pps = pd.ppsChargingSupported { specRow("PPS", pps ? "Supported" : "No") }
                            if let cable = pd.cableName { specRow("Cable", cable) }
                            if let maxV = pd.cableMaxVbusVoltage, let maxI = pd.cableMaxVbusCurrent {
                                specRow("Cable Rating", "\(maxV) · \(maxI)")
                            }
                        }
                    }
                    .padding(14)
                    .background(KCStyle.cardBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.primary.opacity(0.06), lineWidth: 0.75))
                }
                .padding(16)
            }
            .background(KCStyle.canvasBackground(for: colorScheme).ignoresSafeArea())
            .navigationTitle(KCFormat.portDisplayName(livePort))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .confirmationDialog("Cut power to \(KCFormat.portDisplayName(livePort))?", isPresented: $confirmOff, titleVisibility: .visible) {
                Button("Cut Power", role: .destructive) {
                    Task { await model.setPort(livePort.index, on: false) }
                }
                Button("Cancel", role: .cancel) {}
            }
            .task {
                await model.loadPDStatusIfNeeded()
                await loadPortStats()
            }
        }
    }

    private func loadPortStats() async {
        guard !ChargerSource.isDemo, let api = try? ChargerAPI.current() else { return }
        loadingStats = true
        defer { loadingStats = false }
        if let res = try? await api.portStats(port: port.index) {
            samples = res.samples
        }
    }

    private func specRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).font(.caption).foregroundStyle(.secondary)
            Spacer()
            Text(value).font(.caption.weight(.medium)).monospacedDigit()
        }
    }

    private func detailPill(title: String, value: String, accent: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.headline.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(accent ? KCStyle.accent : .primary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(KCStyle.cardBackground(for: colorScheme), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.primary.opacity(0.06), lineWidth: 0.75))
    }
}
