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
                        Text("\(port.map(KCFormat.portDisplayName) ?? "") · \(port?.protocolName ?? L("No fast-charge protocol", "未协商快充协议"))")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    if let port {
                        HStack(spacing: 8) {
                            Text(port.enabled ? L("On", "开启") : L("Off", "关闭"))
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
                    PortBigMetric(title: L("Power", "功率"), value: "\(KCFormat.watts(port?.power ?? 0)) W", highlight: true)
                    PortBigMetric(title: L("Voltage", "电压"), value: KCFormat.volts(port?.voltage ?? 0))
                    PortBigMetric(title: L("Current", "电流"), value: KCFormat.amps(port?.current ?? 0))
                    PortBigMetric(title: L("Session", "本次充入"), value: detail?.sessionChargeMwh.map { KCFormat.energy(mWh: $0) } ?? "—")
                    PortBigMetric(
                        title: L("Temp", "温度"),
                        value: PortTemperature.localizedLabel(port?.temperature) ?? "—",
                        color: KCStyle.temperatureColor(port?.temperature)
                    )
                    Spacer()
                }

                Divider().opacity(0.6)

                // Charger memory log chart
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text(L("Charger Memory Log", "设备内存功率记录"))
                            .font(.title3.weight(.semibold))
                        Spacer()
                        if loadingStats {
                            ProgressView().controlSize(.small)
                        } else {
                            Button {
                                Task { await loadStats() }
                            } label: {
                                Label(L("Reload", "刷新记录"), systemImage: "arrow.clockwise")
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
                            Text(loadingStats ? "" : L("No samples recorded", "暂无记录"))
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
                            EditorialStat(label: L("Samples", "样本"), value: "\(displayedSamples.count)")
                            EditorialStat(label: L("Average", "平均"), value: String(format: "%.1f W", powers.reduce(0, +) / Double(powers.count)))
                            EditorialStat(label: L("Peak", "峰值"), value: String(format: "%.1f W", powers.max() ?? 0))
                            EditorialStat(
                                label: L("Voltage Range", "电压范围"),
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
                        Text(L("USB PD Negotiation", "USB PD 协商"))
                            .font(.headline)
                        if let pd {
                            SpecLine(L("Revision", "PD 版本"), pd.pdRevision)
                            SpecLine(L("Requested", "请求档位"), pd.requestedVoltage.map { v in String(format: "%.2f V / %.2f A", v, pd.requestedCurrent ?? 0) })
                            SpecLine("PPS", pd.ppsChargingSupported.map { $0 ? L("Supported", "支持") : L("No", "不支持") })
                            SpecLine("EPR", pd.requestEprModeCapable.map { $0 ? L("Supported", "支持") : L("No", "不支持") })
                            SpecLine(L("Status Temp", "状态温度"), PortTemperature.localizedLabel(pd.statusTemperature))
                        } else {
                            Text(port?.enabled == true ? L("No PD negotiation data available.", "暂无 PD 协商信息") : L("Port is off.", "端口已关闭"))
                                .font(.callout)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    VStack(alignment: .leading, spacing: 10) {
                        Text(L("Cable & E-Marker", "线材与 E-Marker"))
                            .font(.headline)
                        if let pd {
                            SpecLine(L("Cable", "识别"), pd.cableName ?? (pd.hasEmarker == true ? L("E-Marker present", "带 E-Marker") : L("Standard", "普通线材")))
                            SpecLine("E-Marker", pd.hasEmarker.map { $0 ? L("Yes", "有") : L("No", "无") })
                            SpecLine(L("Max Voltage", "最高电压"), pd.cableMaxVbusVoltage)
                            SpecLine(L("Max Current", "最大电流"), pd.cableMaxVbusCurrent)
                            SpecLine(L("Data Speed", "数据速率"), pd.cableUsbHighestSpeed)
                            SpecLine(L("EPR Rated", "EPR 线材"), pd.cableEprModeCapable.map { $0 ? L("Yes", "是") : L("No", "否") })
                        } else {
                            Text(L("No cable telemetry available.", "暂无线材数据"))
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
            L("Turn off \(port.map(KCFormat.portDisplayName) ?? "port")?", "关闭端口？"),
            isPresented: $confirmOff
        ) {
            Button(L("Turn Off", "关闭端口"), role: .destructive) { store.setPort(portIndex, on: false) }
            Button(L("Cancel", "取消"), role: .cancel) {}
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
