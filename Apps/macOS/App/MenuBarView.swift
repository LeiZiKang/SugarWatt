import SwiftUI
import KangChargeCore
import KangChargeUI

struct MenuBarPanel: View {
    @EnvironmentObject private var store: ChargerStore
    @Environment(\.openWindow) private var openWindow
    var onOpenMainWindow: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 0) {
            MacPowerCard(compact: true)
                .padding([.top, .horizontal], 14)
            if store.isConfigured {
                Text(store.isDemo ? String(localized: "Desk Charger · Sample") : String(localized: "Desk Charger"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 14)
                    .padding(.top, 12)
                connectedPanel
            } else {
                setupPrompt
            }
        }
        .frame(width: 320)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var setupPrompt: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "bolt.circle.fill")
                    .font(.title2)
                    .foregroundStyle(KCStyle.accent)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Desk Charger")
                        .font(.headline)
                    Text(String(localized: "Not connected yet"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Text(String(localized: "Open the main window and paste your CANDYSIGN MCP address to get started."))
                .font(.caption)
                .foregroundStyle(.secondary)
            HStack {
                Button(String(localized: "Open SugarWatt")) {
                    openMainWindow()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                Spacer()
                Button(String(localized: "Quit")) { NSApp.terminate(nil) }
                    .controlSize(.small)
            }
        }
        .padding(16)
        .frame(width: 320)
    }

    private var connectedPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        StatusDot(connection: store.connection)
                        Text(store.deviceName)
                            .font(.headline)
                            .lineLimit(1)
                    }
                    Text(String(localized: "\(store.snapshot?.chargingCount ?? 0) charging · Today \(KCFormat.energy(wattHours: store.energySummary.todayWattHours))"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                }
                Spacer()
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text(KCFormat.watts(store.totalPower))
                        .font(.system(size: 28, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText(value: store.totalPower))
                    Text("W")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                }
            }

            KCLoadBar(
                fraction: store.maxPower > 0 ? store.totalPower / store.maxPower : 0,
                color: KCStyle.accent,
                height: 5
            )

            Divider()

            // Ports
            VStack(spacing: 6) {
                ForEach(store.ports) { port in
                    HStack(spacing: 8) {
                        KCPortBadge(port: port, size: 22)
                        Text(port.deviceName ?? (port.isCharging ? (KCFormat.protocolTag(port.protocolName) ?? KCFormat.portDisplayName(port)) : KCFormat.portDisplayName(port)))
                            .font(.callout)
                            .foregroundStyle(port.isCharging ? .primary : .secondary)
                            .lineLimit(1)
                        Spacer(minLength: 4)
                        Text(port.isCharging ? "\(KCFormat.watts(port.power)) W" : "—")
                            .font(.callout.weight(.medium))
                            .monospacedDigit()
                            .foregroundStyle(port.isCharging ? .primary : .secondary)
                        if port.isCharging {
                            PortSwitch(isOn: Binding(
                                get: { true },
                                set: { if !$0 { store.setPort(port.index, on: false) } }
                            ), style: .control(scale: 0.88))
                            .disabled(store.busy.contains("port-\(port.index)"))
                        } else {
                            Button(String(localized: "Idle")) {
                                store.setPort(port.index, on: true)
                            }
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(.tertiary)
                            .buttonStyle(.plain)
                            .frame(width: 30, alignment: .trailing)
                            .disabled(store.busy.contains("port-\(port.index)"))
                        }
                    }
                }
            }

            Divider()

            // Quick modes
            HStack(spacing: 6) {
                ForEach([ChargingStrategy.fast, .slow, .highPerformance]) { strategy in
                    let selected = store.lastStrategy == strategy
                    Button {
                        store.setStrategy(strategy)
                    } label: {
                        Text(strategy.localizedName)
                            .font(.caption.weight(.medium))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 5)
                            .background(
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .fill(selected ? KCStyle.accent.opacity(0.16) : Color.primary.opacity(0.05))
                            )
                            .foregroundStyle(selected ? KCStyle.accent : .primary)
                    }
                    .buttonStyle(.plain)
                    .disabled(store.busy.contains("strategy"))
                }
            }

            Divider()

            // Footer actions
            HStack(spacing: 8) {
                Button(String(localized: "Open SugarWatt")) {
                    openMainWindow()
                }
                .buttonStyle(.borderedProminent)
                .tint(KCStyle.accent)
                .controlSize(.small)

                Spacer()

                Button {
                    Task { await store.refreshAll() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .frame(width: 24, height: 24)
                }
                .buttonStyle(.plain)
                .help(String(localized: "Refresh"))

                Button {
                    NSApp.terminate(nil)
                } label: {
                    Image(systemName: "power")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .frame(width: 24, height: 24)
                }
                .buttonStyle(.plain)
                .help(String(localized: "Quit SugarWatt"))
            }

            if let toast = store.toast {
                Text(toast.message)
                    .font(.caption)
                    .foregroundStyle(toast.isError ? KCStyle.hot : .secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(14)
        .frame(width: 320)
    }

    private func openMainWindow() {
        if let onOpenMainWindow {
            onOpenMainWindow()
        } else {
            NSApp.activate(ignoringOtherApps: true)
            openWindow(id: "main")
        }
    }
}
