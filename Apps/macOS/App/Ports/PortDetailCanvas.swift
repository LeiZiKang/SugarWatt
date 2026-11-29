import SwiftUI
import Charts
import KangChargeCore
import KangChargeUI

// MARK: - Inline Port Detail Canvas (No Pop-Up Sheet Needed)

struct PortDetailCanvas: View {
    @EnvironmentObject private var store: ChargerStore
    var portIndex: Int

    @State private var samples: [PortStatSample] = []
    @State private var loadingStats = false
    @State private var statsError: String?
    @State private var confirmOff = false

    private var port: PortSnapshot? { store.ports.first { $0.index == portIndex } }
    private var detail: PortDetail? { store.detail(for: portIndex) }
    private var pd: PDStatus? { store.pd[portIndex] }
    private var displayedSamples: [PortStatSample] {
        if !samples.isEmpty { return samples }
        if store.isDemo {
            return (0..<180).map { i in
                let watts = 46 + 14 * sin(Double(i) / 9) + (i > 120 ? -16 : 0)
                return PortStatSample(currentMa: watts / 20 * 1000, powerMw: watts * 1000, voltageMv: 20_000)
            }
        }
        return []
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                // Header with device icon, title, and inline power switch
                HStack(spacing: 16) {
                    if let port {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color.primary.opacity(0.055))
                            .frame(width: 56, height: 56)
                            .overlay {
                                Image(systemName: KCDeviceSymbol.systemName(for: port, style: .hardware))
                                    .font(.system(size: 24, weight: .regular))
                                    .foregroundStyle(port.enabled ? .primary : .tertiary)
                            }
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        Text(port?.deviceName ?? (port.map(KCFormat.portDisplayName) ?? "Port"))
                            .font(.system(size: 26, weight: .bold))
                        Text("\(port.map(KCFormat.portDisplayName) ?? "") · \(port?.protocolName ?? String(localized: "No fast-charge protocol"))")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    if let port {
                        HStack(spacing: 8) {
                            Text(port.enabled ? String(localized: "On") : String(localized: "Off"))
                                .font(.callout)
                                .foregroundStyle(.secondary)
                            PortSwitch(isOn: Binding(
                                get: { port.enabled },
                                set: { newValue in
                                    if !newValue && port.isCharging { confirmOff = true }
                                    else { store.setPort(portIndex, on: newValue) }
                                }
                            ))
                        }
                    }
                }

                // Editorial metrics strip
                HStack(spacing: 32) {
                    PortBigMetric(title: String(localized: "Power"), value: "\(KCFormat.watts(port?.power ?? 0)) W", highlight: true)
                    PortBigMetric(title: String(localized: "Voltage"), value: KCFormat.volts(port?.voltage ?? 0))
                    PortBigMetric(title: String(localized: "Current"), value: KCFormat.amps(port?.current ?? 0))
                    PortBigMetric(title: String(localized: "Session"), value: detail?.sessionChargeMwh.map { KCFormat.energy(mWh: $0) } ?? "—")
                    PortBigMetric(
                        title: String(localized: "Temp"),
                        value: PortTemperature.localizedLabel(port?.temperature) ?? "—",
                        color: KCStyle.temperatureColor(port?.temperature)
                    )
                    Spacer()
                }

                Divider().opacity(0.6)

                // Charger memory log chart
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text(String(localized: "Charger Memory Log"))
                            .font(.title3.weight(.semibold))
                        Spacer()
                        if loadingStats {
                            ProgressView().controlSize(.small)
                        } else {
                            Button {
                                Task { await loadStats() }
                            } label: {
                                Label(String(localized: "Reload"), systemImage: "arrow.clockwise")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    Group {
                        if let statsError {
                            Text(statsError).font(.callout).foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                        } else if displayedSamples.isEmpty {
                            Text(loadingStats ? "" : String(localized: "No samples recorded"))
                                .font(.callout).foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                        } else {
                            let peakY = max((displayedSamples.map { $0.powerMw / 1000 }.max() ?? 60) * 1.2, 20)
                            Chart(Array(displayedSamples.enumerated()), id: \.offset) { item in
                                AreaMark(x: .value("Sample", item.offset), y: .value("Watts", item.element.powerMw / 1000))
                                    .interpolationMethod(.monotone)
                                    .foregroundStyle(
                                        LinearGradient(
                                            colors: [KCStyle.accent.opacity(0.20), KCStyle.accent.opacity(0.0)],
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
                                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5)).foregroundStyle(Color.primary.opacity(0.07))
                                    AxisValueLabel {
                                        if let w = value.as(Double.self), w > 0 {
                                            Text("\(Int(w)) W").font(.caption2).foregroundStyle(.tertiary).monospacedDigit()
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .frame(height: 165)

                    if !displayedSamples.isEmpty {
                        let powers = displayedSamples.map { $0.powerMw / 1000 }
                        HStack(spacing: 24) {
                            EditorialStat(label: String(localized: "Samples"), value: "\(displayedSamples.count)")
                            EditorialStat(label: String(localized: "Average"), value: String(format: "%.1f W", powers.reduce(0, +) / Double(powers.count)))
                            EditorialStat(label: String(localized: "Peak"), value: String(format: "%.1f W", powers.max() ?? 0))
                            EditorialStat(
                                label: String(localized: "Voltage Range"),
                                value: String(format: "%.1f–%.1f V", (displayedSamples.map(\.voltageMv).min() ?? 0) / 1000, (displayedSamples.map(\.voltageMv).max() ?? 0) / 1000)
                            )
                            Spacer()
                        }
                    }
                }

                Divider().opacity(0.6)

                // Clean two-column specifications (USB PD + Cable E-Marker)
                HStack(alignment: .top, spacing: 36) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(String(localized: "USB PD Negotiation"))
                            .font(.headline)
                        if let pd {
                            SpecLine(String(localized: "Revision"), pd.pdRevision)
                            SpecLine(String(localized: "Requested"), pd.requestedVoltage.map { v in String(format: "%.2f V / %.2f A", v, pd.requestedCurrent ?? 0) })
                            SpecLine("PPS", pd.ppsChargingSupported.map { $0 ? String(localized: "Supported") : String(localized: "No") })
                            SpecLine("EPR", pd.requestEprModeCapable.map { $0 ? String(localized: "Supported") : String(localized: "No") })
                            SpecLine(String(localized: "Status Temp"), PortTemperature.localizedLabel(pd.statusTemperature))
                        } else {
                            Text(port?.enabled == true ? String(localized: "No PD negotiation data available.") : String(localized: "Port is off."))
                                .font(.callout)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    VStack(alignment: .leading, spacing: 10) {
                        Text(String(localized: "Cable & E-Marker"))
                            .font(.headline)
                        if let pd {
                            SpecLine(String(localized: "Cable"), pd.cableName ?? (pd.hasEmarker == true ? String(localized: "E-Marker present") : String(localized: "Standard")))
                            SpecLine("E-Marker", pd.hasEmarker.map { $0 ? String(localized: "Yes") : String(localized: "No") })
                            SpecLine(String(localized: "Max Voltage"), pd.cableMaxVbusVoltage)
                            SpecLine(String(localized: "Max Current"), pd.cableMaxVbusCurrent)
                            SpecLine(String(localized: "Data Speed"), pd.cableUsbHighestSpeed)
                            SpecLine(String(localized: "EPR Rated"), pd.cableEprModeCapable.map { $0 ? String(localized: "Yes") : String(localized: "No") })
                        } else {
                            Text(String(localized: "No cable telemetry available."))
                                .font(.callout)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(.horizontal, 32)
            .padding(.top, 24)
            .padding(.bottom, 86)
            .frame(maxWidth: 1280, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .task(id: portIndex) { await loadStats() }
        .confirmationDialog(
            String(localized: "Turn off \(port.map(KCFormat.portDisplayName) ?? "port")?"),
            isPresented: $confirmOff
        ) {
            Button(String(localized: "Turn Off"), role: .destructive) { store.setPort(portIndex, on: false) }
            Button(String(localized: "Cancel"), role: .cancel) {}
        }
    }

    private func loadStats() async {
        loadingStats = true
        statsError = nil
        defer { loadingStats = false }
        do {
            let result = try await store.loadStats(port: portIndex)
            withAnimation { samples = result }
        } catch {
            statsError = error.localizedDescription
        }
    }
}

private struct PortBigMetric: View {
    let title: String
    let value: String
    var highlight = false
    var color: Color? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 22, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(color ?? (highlight ? KCStyle.accent : .primary))
        }
    }
}

private struct SpecLine: View {
    let title: String
    let value: String?

    init(_ title: String, _ value: String?) {
        self.title = title
        self.value = value
    }

    var body: some View {
        HStack {
            Text(title).foregroundStyle(.secondary)
            Spacer()
            Text(value?.isEmpty == false ? value! : "—")
                .fontWeight(.medium)
                .textSelection(.enabled)
        }
        .font(.callout)
        .padding(.vertical, 2)
    }
}
